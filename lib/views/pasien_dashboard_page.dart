import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/visit_service.dart';
import '../theme.dart';
import '../widgets/visit_widgets.dart';
import 'antrian_detail_view.dart';

class PasienDashboardPage extends StatefulWidget {
  final VoidCallback onDaftar;
  final VoidCallback onLihatAntrian;
  final VoidCallback onLihatRiwayat;
  const PasienDashboardPage({
    super.key,
    required this.onDaftar,
    required this.onLihatAntrian,
    required this.onLihatRiwayat,
  });

  @override
  State<PasienDashboardPage> createState() => _PasienDashboardPageState();
}

class _PasienDashboardPageState extends State<PasienDashboardPage> {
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
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat data.';
      });
    }
  }

  Future<void> _open(Map<String, dynamic> v) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AntrianDetailView(visitId: (v['id'] as num).toInt())));
    if (mounted) _load();
  }

    Widget _stat({
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required String label,
    required String value,
    required Color valueColor,
    required String caption,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(color: Color(0x0F0F172A), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 17, color: iconFg),
          ),
          const SizedBox(height: 8),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: valueColor)),
          ),
          const SizedBox(height: 2),
          Text(caption,
              style: const TextStyle(fontSize: 10.5, color: AppColors.faint)),
        ],
      ),
    );
  }
  
  Widget _visitCard(Map<String, dynamic> v) {
    final no = visitQueueNo(v);
    final complaint = (v['complaint'] ?? '').toString();
    final short = complaint.length > 40 ? complaint.substring(0, 40) : complaint;
    final date = fmtDate(v['visit_date']);
    final sub = [date, short].where((s) => s.isNotEmpty).join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(visitPoli(v),
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 2),
          Text('${visitDoctor(v)} · $no',
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.faint)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              StatusChip(visitStatus(v)),
              const Spacer(),
              Text(no,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.teal)),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => _open(v),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: const Text('Lihat Detail', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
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

    final aktif = _visits.where((v) {
      final s = (v['status'] ?? '').toString();
      return s != 'selesai' && s != 'batal';
    }).toList();
    final riwayat =
        _visits.where((v) => (v['status'] ?? '').toString() == 'selesai').toList();
    final hariIni = aktif.take(3).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Selamat datang, ${Session.name} 👋',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 4),
          const Text(
              'Semoga Anda selalu sehat. Pantau kunjungan dan antrian Anda di sini.',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _stat(
                    icon: Icons.assignment_outlined,
                    iconBg: AppColors.tealSoft,
                    iconFg: AppColors.teal,
                    label: 'Kunjungan',
                    value: '${_visits.length}',
                    valueColor: AppColors.ink,
                    caption: 'Total kunjungan Anda',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stat(
                    icon: Icons.format_list_numbered,
                    iconBg: AppColors.teal,
                    iconFg: Colors.white,
                    label: 'Antrian',
                    value: aktif.isNotEmpty ? visitQueueNo(aktif.first) : '—',
                    valueColor: AppColors.teal,
                    caption: aktif.isNotEmpty
                        ? statusStyle(visitStatus(aktif.first)).label
                        : 'Tidak ada antrian aktif',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stat(
                    icon: Icons.history,
                    iconBg: const Color(0xFFFFFBEB),
                    iconFg: const Color(0xFFD97706),
                    label: 'Riwayat',
                    value: '${riwayat.length}',
                    valueColor: AppColors.ink,
                    caption: 'Kunjungan selesai',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Kunjungan Hari Ini',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ElevatedButton(
                onPressed: widget.onDaftar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: const Text('+ Daftar Kunjungan', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hariIni.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: const Column(
                children: [
                  Text('Belum ada kunjungan berjalan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  SizedBox(height: 6),
                  Text(
                    'Klik “Daftar Kunjungan” untuk berobat. Pilih poli → dokter → jadwal, isi keluhan, nomor antrian terbit otomatis.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            )
          else
            ...hariIni.map(_visitCard),
          if (aktif.length > 3)
            Center(
              child: TextButton(
                onPressed: widget.onLihatAntrian,
                child: Text('Lihat semua antrian (${aktif.length}) →',
                    style: const TextStyle(fontSize: 12, color: AppColors.tealDark)),
              ),
            ),
          if (riwayat.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Riwayat terakhir',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      GestureDetector(
                        onTap: widget.onLihatRiwayat,
                        child: const Text('Lihat riwayat →',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.tealDark)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${riwayat.length} kunjungan selesai — cek rekam medis dan pembayaran di halaman Riwayat.',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}