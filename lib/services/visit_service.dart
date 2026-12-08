import 'api_client.dart';

class VisitService {
  /// GET /visits/my  -> {data: [...]}
  static Future<List<Map<String, dynamic>>> myVisits() async {
    final res = await ApiClient.get('/visits/my');
    final list = res is Map ? res['data'] : res;
    if (list is! List) return [];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}