import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/server_settings.dart';
import 'pasien_shell.dart';
import 'register_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hide = true;
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _password.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Email dan password wajib diisi.');
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      await AuthService.login(email, pass);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PasienShell()));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.detail;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Email atau password salah';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      activeDot: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Selamat Datang',
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
          const SizedBox(height: 6),
          const Text('Masuk untuk melanjutkan ke Sistem Klinik',
              style: TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(height: 24),
          fieldLabel('Email / No. HP'),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            decoration:
                appInput(hint: 'contoh@email.com', icon: Icons.mail_outline),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              fieldLabel('Password'),
              GestureDetector(
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Reset password tersedia di versi web.'))),
                child: const Text('Lupa password?',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.teal)),
              ),
            ],
          ),
          TextField(
            controller: _password,
            obscureText: _hide,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _loading ? null : _submit(),
            decoration: appInput(
              hint: '••••••••',
              icon: Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20, color: AppColors.faint),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 16),
            errorBox(_error),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: Text(_loading ? 'Memproses...' : 'Masuk'),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Belum punya akun? ',
                  style: TextStyle(color: AppColors.muted, fontSize: 14)),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegisterView())),
                child: const Text('Daftar',
                    style: TextStyle(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: () => showServerSettings(context),
              icon: const Icon(Icons.settings_ethernet, size: 16, color: AppColors.faint),
              label: const Text('Pengaturan server',
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ),
          ),
        ],
      ),
    );
  }
}