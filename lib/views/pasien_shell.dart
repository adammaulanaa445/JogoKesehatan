import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'antrian_detail_view.dart';
import 'antrian_list_page.dart';
import 'booking_page.dart';
import 'kunjungan_page.dart';
import 'login_view.dart';
import 'pasien_dashboard_page.dart';
import 'profil_page.dart';
import 'riwayat_page.dart';

/// Kerangka halaman pasien: drawer = sidebar web.
class PasienShell extends StatefulWidget {
  const PasienShell({super.key});

  @override
  State<PasienShell> createState() => _PasienShellState();
}

class _PasienShellState extends State<PasienShell> {
  int _index = 0;

  static const _titles = ['Dashboard', 'Kunjungan', 'Booking', 'Antrian', 'Riwayat', 'Profil'];
  static const _icons = [
    Icons.home_rounded,
    Icons.description_outlined,
    Icons.confirmation_number_outlined,
    Icons.format_list_numbered,
    Icons.history,
    Icons.person_outline,
  ];

  void _go(int i) => setState(() => _index = i);

  void _select(int i) {
    Navigator.of(context).pop(); // tutup drawer
    _go(i);
  }

  /// Setelah daftar kunjungan: buka detail antrian (seperti web), Back -> daftar antrian.
  void _onRegistered(int visitId) {
    _go(3);
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AntrianDetailView(visitId: visitId)));
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginView()), (r) => false);
  }

  Widget _body() {
    switch (_index) {
      case 0:
        return PasienDashboardPage(
          onDaftar: () => _go(1),
          onLihatAntrian: () => _go(3),
          onLihatRiwayat: () => _go(4),
        );
      case 1:
        return KunjunganPage(onRegistered: _onRegistered, onOpenProfil: () => _go(5));
      case 2:
        return const BookingPage();
      case 3:
        return const AntrianListPage();
      case 4:
        return const RiwayatPage();
      default:
        return const ProfilPage();
    }
  }

  Widget _menuItem(int i) {
    final active = _index == i;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: active ? AppColors.teal : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _select(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(_icons[i], size: 20, color: Colors.white),
                const SizedBox(width: 14),
                Text(_titles[i],
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _drawer() {
    final name = Session.name;
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Drawer(
      backgroundColor: AppColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.favorite, color: Color(0xFF34D399), size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Text('SistemKlinik',
                      style: TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF14B8A6),
                    child: Text(initial,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        const Text('Pasien',
                            style: TextStyle(color: Color(0xFF99F6E4), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [for (var i = 0; i < _titles.length; i++) _menuItem(i)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Material(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _logout,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 13),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout, color: Colors.white, size: 20),
                        SizedBox(width: 10),
                        Text('Keluar',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index],
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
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
      drawer: _drawer(),
      body: _body(),
    );
  }
}