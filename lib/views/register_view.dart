import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/auth_shell.dart';
import 'pasien_shell.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _bpjs = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _insurance = 'umum';
  bool _loading = false;
  Map<String, dynamic> _errors = {};
  String _general = '';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _bpjs.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _err(String f) {
    final v = _errors[f];
    if (v is List && v.isNotEmpty) return v.first.toString();
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _errors = {};
      _general = '';
    });
    try {
      await AuthService.register({
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'password': _password.text,
        'password_confirmation': _confirm.text,
        'insurance_type': _insurance,
        'bpjs_number': _insurance == 'bpjs' ? _bpjs.text.trim() : '',
      });
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const PasienShell()), (r) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors = e.errors;
        _general = e.errors.isEmpty ? e.message : '';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _general = 'Registrasi gagal';
        _loading = false;
      });
    }
  }

  Widget _field({
    required String label,
    required String name,
    required TextEditingController c,
    String? hint,
    IconData? icon,
    TextInputType? type,
    bool obscure = false,
  }) {
    final err = _err(name);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldLabel(label),
          TextField(
            controller: c,
            keyboardType: type,
            obscureText: obscure,
            autocorrect: false,
            decoration: appInput(hint: hint, icon: icon),
          ),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(err,
                  style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      activeDot: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Buat Akun',
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
          const SizedBox(height: 6),
          const Text('Daftar untuk mengakses layanan Sistem Klinik',
              style: TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(height: 20),
          _field(label: 'Nama Lengkap', name: 'name', c: _name, hint: 'John Doe', icon: Icons.person_outline),
          _field(label: 'Email', name: 'email', c: _email, hint: 'contoh@email.com', icon: Icons.mail_outline, type: TextInputType.emailAddress),
          _field(label: 'No. HP', name: 'phone', c: _phone, hint: '08xxxxxxxxxx', icon: Icons.phone_outlined, type: TextInputType.phone),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fieldLabel('Jenis Pembiayaan'),
                DropdownButtonFormField<String>(
                  value: _insurance,
                  isExpanded: true,
                  decoration: appInput(),
                  items: const [
                    DropdownMenuItem(value: 'umum', child: Text('Umum (Non-BPJS)')),
                    DropdownMenuItem(value: 'bpjs', child: Text('BPJS')),
                  ],
                  onChanged: (v) => setState(() => _insurance = v ?? 'umum'),
                ),
              ],
            ),
          ),
          if (_insurance == 'bpjs')
            _field(label: 'Nomor BPJS', name: 'bpjs_number', c: _bpjs, hint: 'Nomor BPJS', type: TextInputType.number),
          _field(label: 'Password', name: 'password', c: _password, hint: '••••••••', icon: Icons.lock_outline, obscure: true),
          _field(label: 'Konfirmasi Password', name: 'password_confirmation', c: _confirm, hint: '••••••••', icon: Icons.lock_outline, obscure: true),
          if (_general.isNotEmpty) ...[
            errorBox(_general),
            const SizedBox(height: 14),
          ],
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: Text(_loading ? 'Memproses...' : 'Daftar'),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Sudah punya akun? ',
                  style: TextStyle(color: AppColors.muted, fontSize: 14)),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Text('Masuk',
                    style: TextStyle(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}