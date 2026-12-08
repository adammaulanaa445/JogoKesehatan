import 'package:flutter/material.dart';
import '../theme.dart';

class AuthShell extends StatelessWidget {
  final Widget child;
  final int activeDot;
  const AuthShell({super.key, required this.child, this.activeDot = 0});

  Widget _dot(bool active) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        width: active ? 22 : 6,
        height: 6,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withOpacity(0.5),
          borderRadius: BorderRadius.circular(6),
        ),
      );

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14B8A6), Color(0xFF2DD4BF), Color(0xFF06B6D4)],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.smartphone, size: 36, color: AppColors.teal),
          ),
          const SizedBox(height: 16),
          const Text('Mudah, Cepat, Aman',
              style: TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            'Layanan kesehatan dalam genggaman Anda. Daftar berobat online kapan saja, di mana saja.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white.withOpacity(0.92), fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _dot(activeDot == 0),
              _dot(activeDot == 1),
              _dot(activeDot == 2),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1A0F172A),
                        blurRadius: 24,
                        offset: Offset(0, 8)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _header(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                      child: child,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget fieldLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF334155))),
    );

Widget errorBox(String text) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Text(text,
          style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13)),
    );