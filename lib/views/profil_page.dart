import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/visit_widgets.dart';

/// Profil pasien (web: /app/profil). Edit: telepon, alamat, pembiayaan.
class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  static const _roleLabel = {
    'admin': 'Administrator', 'petugas': 'Petugas', 'dokter': 'Dokter',
    'farmasi': 'Farmasi', 'pasien': 'Pasien',
  };

  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  String _error = '';
  String _success = '';
  String? _loadError;

  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _bpjs = TextEditingController();
  String _insurance = 'umum';

  Map<String, dynamic>? get _patient {
    final p = _profile?['patient'];
    return p is Map ? Map<String, dynamic>.from(p) : null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _phone.dispose();
    _address.dispose();
    _bpjs.dispose();
    super.dispose();
  }

  void _syncForm() {
    final p = _patient;
    if (p == null) return;
    _phone.text = (p['phone'] ?? '').toString();
    _address.text = (p['address'] ?? '').toString();
    _bpjs.text = (p['bpjs_number'] ?? '').toString();
    final ins = (p['insurance_type'] ?? 'umum').toString();
    _insurance = (ins == 'bpjs') ? 'bpjs' : 'umum';
  }

  Future<void> _load() async {
    try {
      final res = await ApiClient.get('/me');
      final data = (res is Map && res['data'] is Map) ? res['data'] : res;
      if (!mounted) return;
      setState(() {
        _profile = Map<String, dynamic>.from(data as Map);
        _syncForm();
        _loading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e is ApiException ? e.message : 'Gagal memuat profil';
      });
    }
  }

  Future<void> _save() async {
    final p = _patient;
    if (p == null) return;
    if (_phone.text.trim().isEmpty || _address.text.trim().isEmpty) {
      setState(() => _error = 'Telepon dan alamat wajib diisi.');
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
      _success = '';
    });
    try {
      await ApiClient.patch('/patients/${p['id']}', {
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'insurance_type': _insurance,
        'bpjs_number': _insurance == 'bpjs' ? _bpjs.text.trim() : null,
      });
      await _load();
      if (!mounted) return;
      setState(() {
        _success = 'Profil berhasil diperbarui';
        _editing = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final msgs = e.errors.values
          .expand((v) => v is List ? v : [v])
          .map((v) => v.toString())
          .join(', ');
      setState(() => _error = msgs.isNotEmpty ? msgs : e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal menyimpan');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _cancel() {
    _syncForm();
    setState(() {
      _editing = false;
      _error = '';
      _success = '';
    });
  }

  Widget _tile(String label, String value) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(value.isEmpty ? '-' : value,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ],
        ),
      );

  Widget _box(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: child,
      );

  Widget _accountCard(Map<String, dynamic> p) {
    final name = (p['name'] ?? '').toString();
    final role = (p['role'] ?? '').toString();
    return _box(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.teal,
              child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text((p['email'] ?? '').toString(),
                      style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF99F6E4)),
                    ),
                    child: Text(_roleLabel[role] ?? role,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.tealDark)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _tile('Nama', name),
        _tile('Email', (p['email'] ?? '').toString()),
        _tile('Role', _roleLabel[role] ?? role),
        _tile('ID Akun', '#${p['id']}'),
      ],
    ));
  }

  Widget _patientCard(Map<String, dynamic> pt) {
    final gender = pt['gender'] == 'L' ? 'Laki-laki' : (pt['gender'] == 'P' ? 'Perempuan' : '');
    final isBpjs = pt['insurance_type'] == 'bpjs';
    return _box(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Data Pasien',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            if (!_editing)
              ElevatedButton(
                onPressed: () => setState(() {
                  _editing = true;
                  _success = '';
                }),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: const Text('Edit', style: TextStyle(fontSize: 12)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_success.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
                color: AppColors.tealSoft, borderRadius: BorderRadius.circular(10)),
            child: Text(_success,
                style: const TextStyle(fontSize: 13, color: AppColors.tealDark)),
          ),
        if (_error.isNotEmpty) ...[errorBox(_error), const SizedBox(height: 12)],
        if (!_editing) ...[
          _tile('NIK', (pt['nik'] ?? '').toString()),
          _tile('Jenis Kelamin', gender),
          _tile('Tanggal Lahir', fmtDate(pt['birth_date'])),
          _tile('Telepon', (pt['phone'] ?? '').toString()),
          _tile('Alamat', (pt['address'] ?? '').toString()),
          _tile('Jenis Pembiayaan', isBpjs ? 'BPJS' : 'Umum (Non-BPJS)'),
          if (isBpjs) _tile('Nomor BPJS', (pt['bpjs_number'] ?? '').toString()),
          const Text(
              'NIK, jenis kelamin, dan tanggal lahir hanya diisi saat pendaftaran kunjungan pertama. Telepon dan alamat dapat diedit di sini.',
              style: TextStyle(fontSize: 12, color: AppColors.faint, height: 1.4)),
        ] else ...[
          _tile('NIK', (pt['nik'] ?? '').toString()),
          _tile('Jenis Kelamin / Lahir', '$gender · ${fmtDate(pt['birth_date'])}'),
          const SizedBox(height: 4),
          fieldLabel('Telepon'),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 20,
            decoration: appInput(hint: '08xxxxxxxxxx').copyWith(counterText: ''),
          ),
          const SizedBox(height: 14),
          fieldLabel('Alamat'),
          TextField(
            controller: _address,
            maxLines: 3,
            decoration: appInput(hint: 'Alamat lengkap'),
          ),
          const SizedBox(height: 14),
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
          if (_insurance == 'bpjs') ...[
            const SizedBox(height: 14),
            fieldLabel('Nomor BPJS'),
            TextField(
              controller: _bpjs,
              keyboardType: TextInputType.number,
              decoration: appInput(hint: 'Nomor BPJS'),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 46,
                child: OutlinedButton(
                  onPressed: _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    side: const BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Batal'),
                ),
              ),
            ],
          ),
        ],
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_loadError != null || _profile == null) {
      return ErrorRetry(
        message: _loadError ?? 'Gagal memuat profil',
        onRetry: () {
          setState(() {
            _loading = true;
            _loadError = null;
          });
          _load();
        },
      );
    }
    final pt = _patient;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Profil Saya',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Informasi akun dan data pasien Anda.',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.tealSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF99F6E4)),
            ),
            child: const Text.rich(TextSpan(
              style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF115E59)),
              children: [
                TextSpan(text: '💡 '),
                TextSpan(
                    text: 'Input sekali, pakai berkali-kali: ',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(
                    text:
                        'NIK, jenis kelamin, tanggal lahir, dan alamat yang Anda isi di kunjungan pertama akan tersimpan dan otomatis dipakai di kunjungan berikutnya.'),
              ],
            )),
          ),
          const SizedBox(height: 16),
          _accountCard(_profile!),
          const SizedBox(height: 14),
          if (pt != null)
            _patientCard(pt)
          else
            _box(const Text('Akun ini bukan pasien — tidak ada data pasien tambahan.',
                style: TextStyle(color: AppColors.muted))),
        ],
      ),
    );
  }
}