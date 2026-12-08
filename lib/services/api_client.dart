import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Alamat server bisa diubah dari layar login ("Pengaturan server").
/// Default 127.0.0.1:8000 = cocok untuk Chrome di laptop DAN HP lewat USB
/// (setelah `adb reverse tcp:8000 tcp:8000`).
class AppConfig {
  static const String defaultUrl = 'http://127.0.0.1:8000/api';
  static String baseUrl = defaultUrl;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('server_url');
    if (saved != null && saved.isNotEmpty) baseUrl = saved;
  }

  /// "192.168.0.105" -> http://192.168.0.105:8000/api
  static String normalize(String input) {
    var s = input.trim();
    if (s.isEmpty) return defaultUrl;
    if (!s.startsWith('http://') && !s.startsWith('https://')) s = 'http://$s';
    final uri = Uri.parse(s);
    if (uri.host.isEmpty) throw const FormatException('Alamat tidak valid');
    var path = uri.path;
    if (path.isEmpty || path == '/') path = '/api';
    if (path.endsWith('/')) path = path.substring(0, path.length - 1);
    final port = uri.hasPort ? ':${uri.port}' : (uri.scheme == 'http' ? ':8000' : '');
    return '${uri.scheme}://${uri.host}$port$path';
  }

  static Future<void> save(String input) async {
    final url = normalize(input);
    baseUrl = url;
    final p = await SharedPreferences.getInstance();
    await p.setString('server_url', url);
  }

  static Future<void> reset() async {
    baseUrl = defaultUrl;
    final p = await SharedPreferences.getInstance();
    await p.remove('server_url');
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;
  ApiException(this.message,
      {this.statusCode, this.errors = const <String, dynamic>{}});

  /// Pesan error pertama dari Laravel (kalau ada), jika tidak pakai message.
  String get detail {
    for (final v in errors.values) {
      if (v is List && v.isNotEmpty) return v.first.toString();
    }
    return message;
  }

  @override
  String toString() => message;
}

class Session {
  static String? token;
  static Map<String, dynamic>? user;

  static Future<bool> load() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    final raw = p.getString('user');
    if (raw != null) {
      try {
        user = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } catch (_) {}
    }
    return token != null;
  }

  static Future<void> save(String t, Map<String, dynamic> u) async {
    token = t;
    user = u;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', t);
    await p.setString('user', jsonEncode(u));
  }

  static Future<void> clear() async {
    token = null;
    user = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
  }

  static String get name => (user?['name'] ?? '').toString();
}

class ApiClient {
  /// Dipanggil saat token ditolak server (401) -> kembali ke login.
  static void Function()? onUnauthorized;

  static Future<dynamic> get(String path,
          {Map<String, String>? query, bool auth = true}) =>
      _send('GET', path, query: query, auth: auth);

  static Future<dynamic> post(String path, Map<String, dynamic> body,
          {bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);

  static Future<dynamic> put(String path, Map<String, dynamic> body,
          {bool auth = true}) =>
      _send('PUT', path, body: body, auth: auth);

  static Future<dynamic> patch(String path, Map<String, dynamic> body,
          {bool auth = true}) =>
      _send('PATCH', path, body: body, auth: auth);

  static Future<dynamic> _send(String method, String path,
      {Map<String, dynamic>? body,
      Map<String, String>? query,
      bool auth = true}) async {
    var uri = Uri.parse('${AppConfig.baseUrl}$path');
    if (query != null) uri = uri.replace(queryParameters: query);

    final req = http.Request(method, uri);
    req.headers['Accept'] = 'application/json';
    req.headers['Content-Type'] = 'application/json';
    if (auth && Session.token != null) {
      req.headers['Authorization'] = 'Bearer ${Session.token}';
    }
    if (body != null) req.body = jsonEncode(body);

    http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 15));
      res = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(
          'Server tidak merespons (${AppConfig.baseUrl}). Cek alamat server di "Pengaturan server".');
    } catch (e) {
      throw ApiException(
          'Tidak dapat terhubung ke ${AppConfig.baseUrl}.\n$e');
    }

    dynamic data;
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {
        data = null;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    if (res.statusCode == 401 && auth) {
      await Session.clear();
      onUnauthorized?.call();
    }

    final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final errs = map['errors'] is Map
        ? Map<String, dynamic>.from(map['errors'] as Map)
        : <String, dynamic>{};
    throw ApiException(
      (map['message'] ?? 'Terjadi kesalahan (${res.statusCode})').toString(),
      statusCode: res.statusCode,
      errors: errs,
    );
  }
}

class AuthService {
  static Future<void> login(String email, String password) async {
    final res = await ApiClient.post(
        '/login', {'email': email, 'password': password},
        auth: false);
    if (res is! Map || res['token'] == null) {
      throw ApiException('Respons server tidak valid.');
    }
    final user = Map<String, dynamic>.from((res['user'] ?? {}) as Map);
    if (user['role'] != 'pasien') {
      throw ApiException(
          'Aplikasi ini khusus pasien. Akun staf silakan gunakan versi web.');
    }
    await Session.save(res['token'].toString(), user);
  }

  static Future<void> register(Map<String, dynamic> form) async {
    final res = await ApiClient.post('/register', form, auth: false);
    if (res is! Map || res['token'] == null) {
      throw ApiException('Respons server tidak valid.');
    }
    final user = Map<String, dynamic>.from((res['user'] ?? {}) as Map);
    await Session.save(res['token'].toString(), user);
  }

  static Future<void> logout() async {
    try {
      await ApiClient.post('/logout', {});
    } catch (_) {}
    await Session.clear();
  }
}

/// Ambil list dari response berbentuk [..] atau {"data": [..]}.
List<Map<String, dynamic>> asMapList(dynamic res) {
  final list = res is Map ? res['data'] : res;
  if (list is! List) return [];
  return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}