import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_client.dart';
import '../services/visit_service.dart';
import '../theme.dart';
import '../widgets/visit_widgets.dart';

/// Riwayat kunjungan (web: /app/riwayat). Tabel web -> kartu untuk layar HP.
class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  List<Map<String, dynamic>> _visits = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await VisitService.myVisits();
      if (!mounted) return;
      setState(() {
        _visits = v;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'Gagal memuat riwayat.';
      });
    }
  }

  String _shortDate(dynamic raw) {
    final d = DateTime.tryParse(raw?.toString() ?? '');
    return d == null ? '' : DateFormat('d MMM yyyy', 'id_ID').format(d.toLocal());
  }

  Widget _paymentChip(Map v) {
    final p = v['payment'];
    if (p is! Map) {
      return const Text('Pembayaran: —',
          style: TextStyle(fontSize: 12, color: AppColors.faint));
    }
    final bpjs = p['coverage'] == 'bpjs';
    final lunas = p['status'] == 'lunas';
    final Color bg = bpjs
        ? const Color(0xFFF0F9FF)
        : (lunas ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB));
    final Color border = bpjs
        ? const Color(0xFFBAE6FD)
        : (lunas ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A));
    final Color fg = bpjs
        ? const Color(0xFF0369A1)
        : (lunas ? const Color(0xFF047857) : const Color(0xFFB45309));
    final label = bpjs ? 'Ditanggung BPJS' : (lunas ? 'Lunas' : 'Belum bayar');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text('$label · ${p['payment_code'] ?? ''}',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: fg)),
    );
  }

  Widget _card(Map<String, dynamic> v) {
    final status = (v['status'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_shortDate(v['visit_date']),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(statusStyle(status).label,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF334155))),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(visitPoli(v),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          Text(visitDoctor(v),
              style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 10),
          _paymentChip(v),
        ],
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
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Riwayat Kunjungan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Daftar kunjungan selesai dan riwayat berobat Anda.',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 16),
          if (_visits.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: const Column(
                children: [
                  Text('Belum ada riwayat kunjungan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('Riwayat akan muncul setelah kunjungan selesai dan diperiksa dokter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            )
          else
            ..._visits.map(_card),
        ],
      ),
    );
  }
}