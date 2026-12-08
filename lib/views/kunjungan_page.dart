import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/visit_widgets.dart';

class _PoliMeta {
  final String emoji;
  final Color color;
  const _PoliMeta(this.emoji, this.color);
}

_PoliMeta _metaFor(String name) {
  switch (name) {
    case 'Poli Umum':
      return const _PoliMeta('🩺', Color(0xFF0EA5E9));
    case 'Poli Gigi':
      return const _PoliMeta('🦷', Color(0xFF10B981));
    case 'Poli Anak':
      return const _PoliMeta('👶', Color(0xFF14B8A6));
    case 'Poli Kandungan':
      return const _PoliMeta('🤰', Color(0xFFEC4899));
    case 'Poli Penyakit Dalam':
      return const _PoliMeta('❤️', Color(0xFF3B82F6));
    case 'Poli Mata':
      return const _PoliMeta('👁️', Color(0xFF06B6D4));
    case 'Poli THT':
      return const _PoliMeta('👂', Color(0xFF818CF8));
    case 'Poli Kulit & Kelamin':
      return const _PoliMeta('✨', Color(0xFFF59E0B));
    default:
      return const _PoliMeta('🏥', Color(0xFF14B8A6));
  }
}

String _hhmm(dynamic v) {
  final s = (v ?? '').toString();
  return s.length >= 5 ? s.substring(0, 5) : s;
}

/// Wizard pendaftaran kunjungan 3 langkah (web: /app/kunjungan).
class KunjunganPage extends StatefulWidget {
  final void Function(int visitId) onRegistered;
  final VoidCallback onOpenProfil;
  const KunjunganPage(
      {super.key, required this.onRegistered, required this.onOpenProfil});

  @override
  State<KunjunganPage> createState() => _KunjunganPageState();
}

class _KunjunganPageState extends State<KunjunganPage> {
  static const _hariKeys = ['minggu', 'senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu'];
  static const _hariLabel = {
    'senin': 'Senin', 'selasa': 'Selasa', 'rabu': 'Rabu', 'kamis': 'Kamis',
    'jumat': 'Jumat', 'sabtu': 'Sabtu', 'minggu': 'Minggu',
  };

  List<Map<String, dynamic>> _polis = [];
  List<Map<String, dynamic>> _doctors = [];
  List<Map<String, dynamic>> _schedules = [];
  Map<String, dynamic>? _poli;
  Map<String, dynamic>? _doctor;
  Map<String, dynamic>? _schedule;
  Map<String, dynamic>? _patient;
  dynamic _verifiedId;
  bool _needsProfile = false;
  bool _loading = true;
  bool _loadingDoctors = false;
  bool _loadingSchedules = false;
  bool _submitting = false;
  String? _loadError;
  String _error = '';
  Map<String, dynamic> _errors = {};

  final _complaint = TextEditingController();
  final _nik = TextEditingController();
  final _address = TextEditingController();
  DateTime? _birth;
  String _gender = 'L';

  String get _todayKey => _hariKeys[DateTime.now().weekday % 7];
  List<Map<String, dynamic>> get _todaySchedules => _schedules
      .where((j) => (j['day'] ?? '').toString().toLowerCase() == _todayKey)
      .toList();
  bool get _hasAnySchedule => _schedules.isNotEmpty;
  bool get _canRegister => !_hasAnySchedule || _todaySchedules.isNotEmpty;

  int get _step {
    if (_poli == null) return 1;
    if (_doctor == null || _verifiedId != _doctor!['id']) return 2;
    return 3;
  }

  bool _blank(dynamic v) => v == null || v.toString().trim().isEmpty;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _complaint.dispose();
    _nik.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final r = await Future.wait([ApiClient.get('/polyclinics'), ApiClient.get('/me')]);
      final me = r[1];
      final pp = me is Map ? me['patient'] : null;
      if (!mounted) return;
      setState(() {
        _polis = asMapList(r[0]);
        _patient = pp is Map ? Map<String, dynamic>.from(pp) : null;
        _needsProfile = _patient == null ||
            _blank(_patient!['nik']) ||
            _blank(_patient!['gender']) ||
            _blank(_patient!['birth_date']) ||
            _blank(_patient!['address']);
        _loading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e is ApiException ? e.message : 'Gagal memuat data.';
      });
    }
  }

  Future<void> _pilihPoli(Map<String, dynamic> poli) async {
    setState(() {
      _poli = poli;
      _doctor = null;
      _schedule = null;
      _schedules = [];
      _doctors = [];
      _verifiedId = null;
      _error = '';
      _loadingDoctors = true;
    });
    try {
      final res = await ApiClient.get('/doctors', query: {'polyclinic_id': '${poli['id']}'});
      if (!mounted) return;
      setState(() {
        _doctors = asMapList(res);
        _loadingDoctors = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingDoctors = false;
        _error = e is ApiException ? e.message : 'Gagal memuat dokter.';
      });
    }
  }

  Future<void> _pilihDokter(Map<String, dynamic> doc) async {
    setState(() {
      _doctor = doc;
      _schedule = null;
      _schedules = [];
      _error = '';
      _loadingSchedules = true;
    });
    try {
      final res = await ApiClient.get('/doctors/${doc['id']}');
      if (!mounted || _doctor?['id'] != doc['id']) return;
      final data = res is Map ? res['data'] : null;
      final list = data is Map ? asMapList(data['schedules']) : <Map<String, dynamic>>[];
      final today = list
          .where((j) => (j['day'] ?? '').toString().toLowerCase() == _todayKey)
          .toList();
      setState(() {
        _schedules = list;
        _schedule = today.isNotEmpty ? today.first : null;
        _loadingSchedules = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _schedules = [];
        _loadingSchedules = false;
      });
    }
  }

  void _lanjut() {
    if (_doctor == null || !_canRegister) return;
    setState(() {
      _error = '';
      if (_hasAnySchedule && _schedule == null && _todaySchedules.isNotEmpty) {
        _schedule = _todaySchedules.first;
      }
      _verifiedId = _doctor!['id'];
    });
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: now.subtract(const Duration(days: 1)),
    );
    if (d != null) setState(() => _birth = d);
  }

  Future<void> _submit() async {
    final complaint = _complaint.text.trim();
    final local = <String, dynamic>{};
    if (complaint.isEmpty) local['complaint'] = ['Keluhan wajib diisi.'];
    if (_needsProfile) {
      if (_nik.text.trim().length != 16) local['nik'] = ['NIK harus 16 digit.'];
      if (_birth == null) local['birth_date'] = ['Tanggal lahir wajib diisi.'];
      if (_address.text.trim().isEmpty) local['address'] = ['Alamat wajib diisi.'];
    }
    if (local.isNotEmpty) {
      setState(() {
        _errors = local;
        _error = '';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = '';
      _errors = {};
    });

    final payload = <String, dynamic>{'doctor_id': _doctor!['id'], 'complaint': complaint};
    if (_schedule != null) payload['doctor_schedule_id'] = _schedule!['id'];
    if (_needsProfile) {
      payload['nik'] = _nik.text.trim();
      payload['gender'] = _gender;
      payload['birth_date'] = DateFormat('yyyy-MM-dd').format(_birth!);
      payload['address'] = _address.text.trim();
    }

    try {
      final res = await ApiClient.post('/visits', payload);
      final id = res['data']['visit']['id'];
      widget.onRegistered((id as num).toInt());
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors = e.errors;
        _error = e.errors.isEmpty ? e.message : '';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal mendaftar kunjungan');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ---------- UI ----------
  String? _err(String f) {
    final v = _errors[f];
    return (v is List && v.isNotEmpty) ? v.first.toString() : null;
  }

  Widget _errText(String f) {
    final e = _err(f);
    if (e == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(e, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
    );
  }

  Widget _stepper() {
    const labels = ['Pilih Poli', 'Pilih Dokter', 'Konfirmasi'];
    final cur = _step;
    final children = <Widget>[];
    for (var i = 0; i < 3; i++) {
      final n = i + 1;
      final done = cur > n;
      final active = cur == n;
      children.add(Column(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? AppColors.teal : (done ? AppColors.tealSoft : Colors.white),
              border: Border.all(
                  color: active ? AppColors.teal : (done ? const Color(0xFF99F6E4) : AppColors.line)),
            ),
            child: Text(done ? '✓' : '$n',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : (done ? AppColors.tealDark : AppColors.faint))),
          ),
          const SizedBox(height: 4),
          Text(labels[i],
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: cur >= n ? AppColors.ink : AppColors.faint)),
        ],
      ));
      if (i < 2) {
        children.add(Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18, left: 6, right: 6),
            child: Container(height: 1, color: AppColors.line),
          ),
        ));
      }
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  Widget _selectCard({required bool selected, required VoidCallback onTap, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppColors.tealSoft : Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? const Color(0xFF2DD4BF) : AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
  }

  Widget _step1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('1 — Pilih Poli',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
        const SizedBox(height: 12),
        if (_polis.isEmpty)
          const Text('Belum ada poli.', style: TextStyle(color: AppColors.muted)),
        ..._polis.map((poli) {
          final m = _metaFor((poli['name'] ?? '').toString());
          return _selectCard(
            selected: _poli?['id'] == poli['id'],
            onTap: () => _pilihPoli(poli),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: m.color, shape: BoxShape.circle),
                  child: Text(m.emoji, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((poli['name'] ?? '').toString(),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                          '${poli['description'] ?? 'Pelayanan spesialis'} · ${poli['doctors_count'] ?? 0} dokter',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                const Text('›', style: TextStyle(fontSize: 20, color: AppColors.faint)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _schedulePanel() {
    final doc = _doctor!;
    final docName = (doc['user'] is Map ? doc['user']['name'] : '').toString();
    return Container(
      margin: const EdgeInsets.only(top: 6),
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
              Expanded(
                child: Text('Jadwal praktik $docName',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              Text('Hari ini: ${_hariLabel[_todayKey]}',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 10),
          if (_loadingSchedules)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))))
          else if (!_hasAnySchedule) ...[
            const Text('Jadwal belum diatur admin — tetap bisa mendaftar untuk hari ini.',
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 12),
            _lanjutButton(),
          ] else if (_todaySchedules.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                'Dokter tidak memiliki jadwal praktik pada hari ${_hariLabel[_todayKey]}. Anda tidak dapat mendaftar atau berkonsultasi pada dokter ini hari ini.',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF78350F)),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _schedules
                  .map((j) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Text.rich(TextSpan(
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          children: [
                            TextSpan(
                                text: _hariLabel[j['day']] ?? '${j['day']}',
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                            TextSpan(text: ' · ${_hhmm(j['start_time'])} – ${_hhmm(j['end_time'])}'),
                          ],
                        )),
                      ))
                  .toList(),
            ),
          ] else ...[
            ..._todaySchedules.map((j) {
              final sel = _schedule?['id'] == j['id'];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: sel ? AppColors.tealSoft : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _schedule = j),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sel ? const Color(0xFF2DD4BF) : AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${_hariLabel[j['day']] ?? j['day']} (Hari Ini)',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(
                              '${_hhmm(j['start_time'])} — ${_hhmm(j['end_time'])} · kuota ${j['quota'] ?? '-'}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 4),
            _lanjutButton(),
          ],
        ],
      ),
    );
  }

  Widget _lanjutButton() => SizedBox(
        width: double.infinity,
        height: 46,
        child: ElevatedButton(onPressed: _lanjut, child: const Text('Lanjut ke Konfirmasi')),
      );

  Widget _step2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: () => setState(() {
            _poli = null;
            _doctor = null;
            _verifiedId = null;
          }),
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30)),
          child: const Text('← Ganti poli',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.tealDark)),
        ),
        const SizedBox(height: 6),
        Text('2 — Pilih Dokter — ${_poli!['name']}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
        const SizedBox(height: 12),
        if (_loadingDoctors)
          const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
        else if (_doctors.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line)),
            child: const Text('Belum ada dokter di poli ini. Pilih poli lain.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          )
        else ...[
          ..._doctors.map((d) {
            final name = (d['user'] is Map ? d['user']['name'] : '').toString();
            final sel = _doctor?['id'] == d['id'];
            return _selectCard(
              selected: sel,
              onTap: () => _pilihDokter(d),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFFCCFBF1),
                    child: Text(name.isEmpty ? '?' : name.characters.first,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.tealDark)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        Text(
                            '${d['specialization'] ?? 'Dokter Umum'} · ${d['polyclinic'] is Map ? d['polyclinic']['name'] : _poli!['name']}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  Text(sel ? '✓ Dipilih' : 'Pilih',
                      style: TextStyle(
                          fontSize: sel ? 13 : 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                          color: sel ? AppColors.teal : AppColors.faint)),
                ],
              ),
            );
          }),
          if (_doctor != null) _schedulePanel(),
        ],
        if (_error.isNotEmpty) ...[const SizedBox(height: 12), errorBox(_error)],
      ],
    );
  }

  Widget _kv(String k, String v, {String? extra}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Text.rich(TextSpan(
          style: const TextStyle(fontSize: 13),
          children: [
            TextSpan(text: '$k: ', style: const TextStyle(color: AppColors.muted)),
            TextSpan(text: v, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink)),
            if (extra != null) TextSpan(text: extra, style: const TextStyle(color: AppColors.muted)),
          ],
        )),
      );

  Widget _step3() {
    final docName = (_doctor!['user'] is Map ? _doctor!['user']['name'] : '').toString();
    final p = _patient;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: () => setState(() => _verifiedId = null),
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30)),
          child: const Text('← Ganti dokter',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.tealDark)),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('3 — Konfirmasi',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Poli', (_poli!['name'] ?? '').toString(),
                        extra: _poli!['queue_code'] != null ? '  [${_poli!['queue_code']}]' : null),
                    _kv('Dokter', docName, extra: ' · ${_doctor!['specialization'] ?? ''}'),
                    if (_schedule != null)
                      _kv('Jadwal',
                          '${_hariLabel[_schedule!['day']] ?? _schedule!['day']} ${_hhmm(_schedule!['start_time'])}–${_hhmm(_schedule!['end_time'])}')
                    else
                      const Text('Tanpa jadwal spesifik — kunjungan hari ini',
                          style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              if (!_needsProfile && p != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tealSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF99F6E4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('✓ Data Anda sudah tersimpan',
                          style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF115E59))),
                      const SizedBox(height: 4),
                      const Text(
                          'NIK, jenis kelamin, tanggal lahir, dan alamat sudah terisi dari kunjungan pertama. Tidak perlu input ulang — cukup isi keluhan.',
                          style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.tealDark)),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: Colors.white, borderRadius: BorderRadius.circular(10)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv('NIK', '${p['nik']}'),
                            _kv('Jenis Kelamin', p['gender'] == 'L' ? 'Laki-laki' : 'Perempuan',
                                extra: ' · Lahir ${fmtDate(p['birth_date'])}'),
                            _kv('Alamat', '${p['address']}', extra: ' · HP ${p['phone'] ?? '-'}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Perlu ubah? Edit di ',
                              style: TextStyle(fontSize: 12, color: AppColors.muted)),
                          GestureDetector(
                            onTap: widget.onOpenProfil,
                            child: const Text('Profil Saya',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.tealDark)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (_needsProfile) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Text('Lengkapi data diri. Cukup sekali.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF92400E))),
                ),
                const SizedBox(height: 14),
                fieldLabel('NIK (16 digit)'),
                TextField(
                  controller: _nik,
                  maxLength: 16,
                  keyboardType: TextInputType.number,
                  decoration: appInput(hint: '3578xxxxxxxxxxxx').copyWith(counterText: ''),
                ),
                _errText('nik'),
                const SizedBox(height: 14),
                fieldLabel('Jenis Kelamin'),
                DropdownButtonFormField<String>(
                  value: _gender,
                  isExpanded: true,
                  decoration: appInput(),
                  items: const [
                    DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                    DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                  ],
                  onChanged: (v) => setState(() => _gender = v ?? 'L'),
                ),
                const SizedBox(height: 14),
                fieldLabel('Tanggal Lahir'),
                InkWell(
                  onTap: _pickBirth,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: appInput(icon: Icons.calendar_today_outlined),
                    child: Text(
                      _birth == null ? 'Pilih tanggal' : DateFormat('dd/MM/yyyy').format(_birth!),
                      style: TextStyle(
                          fontSize: 14, color: _birth == null ? AppColors.faint : AppColors.ink),
                    ),
                  ),
                ),
                _errText('birth_date'),
                const SizedBox(height: 14),
                fieldLabel('Alamat'),
                TextField(
                  controller: _address,
                  maxLines: 2,
                  decoration: appInput(hint: 'Jl. ...'),
                ),
                _errText('address'),
                const SizedBox(height: 14),
              ],
              fieldLabel('Keluhan — jelas dan singkat'),
              TextField(
                controller: _complaint,
                maxLines: 3,
                decoration: appInput(hint: 'Contoh: Demam 2 hari, batuk pilek...'),
              ),
              _errText('complaint'),
              if (_error.isNotEmpty) ...[const SizedBox(height: 14), errorBox(_error)],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(_submitting ? 'Mendaftarkan...' : 'Daftar Kunjungan'),
                ),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text('Nomor antrian terbit otomatis (A-001, reset harian per poli)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.faint)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Padding(
          padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
    } else if (_loadError != null) {
      body = ErrorRetry(
        message: _loadError!,
        onRetry: () {
          setState(() {
            _loading = true;
            _loadError = null;
          });
          _init();
        },
      );
    } else {
      switch (_step) {
        case 1:
          body = _step1();
          break;
        case 2:
          body = _step2();
          break;
        default:
          body = _step3();
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pendaftaran Kunjungan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Ikuti 3 langkah sesuai alur klinik.',
            style: TextStyle(fontSize: 13, color: AppColors.muted)),
        const SizedBox(height: 18),
        _stepper(),
        const SizedBox(height: 20),
        body,
      ],
    );
  }
}