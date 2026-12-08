import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/visit_service.dart';
import '../theme.dart';
import '../../widgets/visit_widgets.dart';
import 'antrian_detail_view.dart';

/// Halaman "Antrian Saya" (web: /app/antrian).
class AntrianListPage extends StatefulWidget {
  const AntrianListPage({super.key});

  @override
  State<AntrianListPage> createState() => _AntrianListPageState();
}

class _AntrianListPageState extends State<AntrianListPage> {
  List<Map<String, dynamic>> _visits = [];
  bool _loading = true;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final v = await VisitService.myVisits();
      if (!mounted) return;
      setState(() {
        _visits = v;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted || silent) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat data.';
      });
    }
  }

  Future<void> _open(Map<String, dynamic> v) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AntrianDetailView(visitId: (v['id'] as num).toInt())));
    if (mounted) _load(silent: true);
  }

  Widget _card(Map<String, dynamic> v) {
    final status = visitStatus(v);
    final label = statusStyle(status).label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.ink, width: 0.8),
        ),
        child: InkWell(
          onTap: () => _open(v),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(visitPoli(v),
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.teal)),
                    StatusChip(status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(visitQueueNo(v),
                    style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: AppColors.teal)),
                const SizedBox(height: 2),
                Text.rich(TextSpan(
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  children: [
                    const TextSpan(text: 'Status '),
                    TextSpan(
                        text: label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.ink)),
                    TextSpan(text: ' · ${visitDoctor(v)}'),
                  ],
                )),
                const SizedBox(height: 10),
                const Text('Ketuk untuk detail  ›',
                    style: TextStyle(fontSize: 12, color: AppColors.faint)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ErrorRetry(
        message: _error!,
        onRetry: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }

    final aktif = _visits.where((v) {
      final s = (v['status'] ?? '').toString();
      return s != 'selesai' && s != 'batal';
    }).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Antrian Saya',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Pantau antrian Anda secara real-time.',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 16),
          if (aktif.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: const Text('Tidak ada antrian aktif.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted)),
            )
          else
            ...aktif.map(_card),
        ],
      ),
    );
  }
}