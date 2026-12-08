import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme.dart';

/// Dialog untuk mengganti alamat server + tombol "Tes" koneksi.
Future<void> showServerSettings(BuildContext context) async {
  final c = TextEditingController(text: AppConfig.baseUrl);
  String? status;
  bool ok = false;
  bool testing = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Alamat Server'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '• 127.0.0.1:8000 → Chrome di laptop, atau HP via USB (adb reverse)\n'
                '• 192.168.x.x:8000 → HP lewat WiFi (IP laptop dari ipconfig)',
                style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: appInput(hint: '127.0.0.1:8000'),
              ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(status!,
                      style: TextStyle(
                          fontSize: 12,
                          color: ok ? const Color(0xFF047857) : const Color(0xFFDC2626))),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await AppConfig.reset();
              c.text = AppConfig.baseUrl;
              setS(() {
                ok = true;
                status = 'Dikembalikan ke default.';
              });
            },
            child: const Text('Default'),
          ),
          TextButton(
            onPressed: testing
                ? null
                : () async {
                    final prev = AppConfig.baseUrl;
                    setS(() {
                      testing = true;
                      status = null;
                    });
                    try {
                      AppConfig.baseUrl = AppConfig.normalize(c.text);
                      await ApiClient.get('/polyclinics', auth: false);
                      ok = true;
                      status = 'Terhubung ✓ (${AppConfig.baseUrl})';
                    } catch (e) {
                      ok = false;
                      status = e is ApiException ? e.message : '$e';
                    } finally {
                      AppConfig.baseUrl = prev;
                    }
                    if (ctx.mounted) setS(() => testing = false);
                  },
            child: Text(testing ? 'Menguji...' : 'Tes'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await AppConfig.save(c.text);
                if (ctx.mounted) Navigator.of(ctx).pop();
              } catch (_) {
                setS(() {
                  ok = false;
                  status = 'Alamat tidak valid.';
                });
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  c.dispose();
}