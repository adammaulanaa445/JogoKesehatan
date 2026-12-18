import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vibration/vibration.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/visit_widgets.dart';

/// Detail antrian satu kunjungan (web: /app/antrian/[id]), polling tiap 3 detik.
class AntrianDetailView extends StatefulWidget {
  final int visitId;
  const AntrianDetailView({super.key, required this.visitId});

  @override
  State<AntrianDetailView> createState() => _AntrianDetailViewState();
}

class _AntrianDetailViewState extends State<AntrianDetailView> {
  Map<String, dynamic>? _visit;
  bool _loading = true;
  bool _busy = false;
  bool _callAlert = false;
  String? _error;
  String? _prev;
  Timer? _timer;

  static const _steps = ['menunggu', 'dipanggil', 'selesai'];

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _stepIndex(String s) {
    if (s == 'diproses' || s == 'diperiksa') return 1;
    final i = _steps.indexOf(s);
    return i == -1 ? 0 : i;
  }

  Future<void> _vibrate() async {
    try {
      if (await Vibration.hasVibrator() == true) {
        Vibration.vibrate(pattern: [0, 220, 100, 220, 100, 300]);
      }
    } catch (_) {}
  }

  Future<void> _poll() async {
    if (_busy) return;
    _busy = true;
    try {
      final res = await ApiClient.get('/visits/${widget.visitId}/queue');
      final data = res is Map ? res['data'] : null;
      if (!mounted) return;
      if (data is! Map) {
        setState(() {
          _loading = false;
          _error = 'Data antrian tidak ditemukan.';
        });
        return;
      }
      final v = Map<String, dynamic>.from(data);
      final st = visitStatus(v);
      if (_prev != null && _prev != 'dipanggil' && st == 'dipanggil') _vibrate();
      setState(() {
        _visit = v;
        _callAlert = st == 'dipanggil';
        _prev = st;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (_visit == null) {
        setState(() {
          _loading = false;
          _error = e is ApiException ? e.message : 'Gagal memuat antrian.';
        });
      }
    } finally {
      _busy = false;
    }
  }

  String _time(dynamic raw) {
    final d = DateTime.tryParse(raw?.toString() ?? '');
    return d == null ? '' : DateFormat('HH:mm').format(d.toLocal());
  }

  String _dateTime(dynamic raw) {
    final d = DateTime.tryParse(raw?.toString() ?? '');
    return d == null ? '' : DateFormat('d MMMM yyyy HH:mm', 'id_ID').format(d.toLocal());
  }

  Widget _kv(String k, String v, {String? extra}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Text.rich(TextSpan(
          style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
          children: [
            TextSpan(text: '$k: ', style: const TextStyle(color: AppColors.muted)),
            TextSpan(text: v, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink)),
            if (extra != null) TextSpan(text: extra, style: const TextStyle(color: AppColors.faint)),
          ],
        )),
      );

  Widget _stepper(int idx) {
    final children = <Widget>[];
    for (var i = 0; i < _steps.length; i++) {
      final done = i < idx;
      final active = i == idx;
      children.add(Column(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (done || active) ? AppColors.teal : Colors.white,
              border: Border.all(color: (done || active) ? AppColors.teal : AppColors.line),
            ),
            child: Text(done ? '✓' : '${i + 1}',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: (done || active) ? Colors.white : AppColors.faint)),
          ),
          const SizedBox(height: 6),
          Text(statusStyle(_steps[i]).label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: i <= idx ? AppColors.ink : AppColors.faint)),
        ],
      ));
      if (i < _steps.length - 1) {
        children.add(Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 22, left: 4, right: 4),
            child: Container(height: 2, color: i < idx ? AppColors.teal : AppColors.line),
          ),
        ));
      }
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  String _paymentText(Map payment) {
    final code = payment['payment_code'] ?? '';
    if (payment['coverage'] == 'bpjs') return 'Ditanggung BPJS — $code';
    final status = payment['status'] == 'lunas' ? 'Lunas' : 'Belum bayar';
    return '$status — $code';
  }

  Widget _content(Map<String, dynamic> v) {
    final st = visitStatus(v);
    final idx = _stepIndex(st);
    final no = visitQueueNo(v);
    final doctor = v['doctor'] is Map ? v['doctor'] as Map : {};
    final queue = v['queue'] is Map ? v['queue'] as Map : {};
    final payment = v['payment'] is Map ? v['payment'] as Map : null;
    final serving = st == 'dipanggil' ? no : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Antrian Saya',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Pantau status kunjungan Anda secara otomatis.',
            style: TextStyle(fontSize: 13, color: AppColors.muted)),
        const SizedBox(height: 16),
        if (_callAlert)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF93C5FD)),
            ),
            child: const Text(
              'Nomor antrian Anda sedang dipanggil! Silakan menuju ruang periksa.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              Text(visitPoli(v),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.muted)),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.tealSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFCCFBF1)),
                        ),
                        child: Column(
                          children: [
                            const Text('Nomor Antrian',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.tealDark)),
                            const SizedBox(height: 4),
                            FittedBox(
                              child: Text(no,
                                  style: const TextStyle(
                                      fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.teal)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Column(
                          children: [
                            const Text('Sedang Dilayani',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.muted)),
                            const SizedBox(height: 4),
                            FittedBox(
                              child: Text(serving ?? '—',
                                  style: const TextStyle(
                                      fontSize: 24, fontWeight: FontWeight.w700, color: Color(0xFF334155))),
                            ),
                            Text(serving != null ? 'Estimasi sesuai urutan' : 'Menunggu petugas',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11, color: AppColors.faint)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              StatusChip(st),
              const SizedBox(height: 22),
              _stepper(idx),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Dokter', visitDoctor(v), extra: ' · ${doctor['specialization'] ?? ''}'),
                    _kv('Tanggal', fmtDate(v['visit_date']),
                        extra: _time(queue['created_at']).isEmpty ? null : ' · ${_time(queue['created_at'])}'),
                    _kv('Keluhan', (v['complaint'] ?? '-').toString()),
                    if (payment != null) _kv('Pembayaran', _paymentText(payment)),
                    const SizedBox(height: 6),
                    Text('Tanggal pendaftaran ${_dateTime(v['created_at'])}',
                        style: const TextStyle(fontSize: 11, color: AppColors.faint)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('← Kembali ke Dashboard',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.tealDark)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null && _visit == null) {
      body = ErrorRetry(
        message: _error!,
        onRetry: () {
          setState(() => _loading = true);
          _poll();
        },
      );
    } else {
      body = _content(_visit!);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Antrian',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.white,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.line),
        ),
      ),
      body: body,
    );
  }
}