import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/visit_widgets.dart';

/// Booking kunjungan (web: /app/booking).
class BookingPage extends StatefulWidget {
  const BookingPage({super.key});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  static const _dayKeys = ['minggu', 'senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu'];
  static const _hariLabel = {
    'senin': 'Senin', 'selasa': 'Selasa', 'rabu': 'Rabu', 'kamis': 'Kamis',
    'jumat': 'Jumat', 'sabtu': 'Sabtu', 'minggu': 'Minggu',
  };

  List<Map<String, dynamic>> _doctors = [];
  List<Map<String, dynamic>> _mine = [];
  int? _doctorId;
  late DateTime _date;
  Map<String, dynamic>? _avail;
  String _error = '';
  String? _loadError;
  bool _loading = true;
  bool _loadingAvail = false;
  bool _booking = false;
  int _seq = 0;
  final _complaint = TextEditingController();

  String get _dateStr => DateFormat('yyyy-MM-dd').format(_date);
  String get _dayKey => _dayKeys[_date.weekday % 7];

  bool get _scheduleMatches {
    final s = _avail?['schedule'];
    if (s is! Map || s['day'] == null) return false;
    return s['day'].toString().toLowerCase() == _dayKey;
  }

  num get _remaining => num.tryParse('${_avail?['remaining'] ?? 0}') ?? 0;

  bool get _canBook =>
      _doctorId != null &&
      _complaint.text.trim().isNotEmpty &&
      _avail != null &&
      _scheduleMatches &&
      _remaining > 0;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _date = DateTime(n.year, n.month, n.day);
    _init();
  }

  @override
  void dispose() {
    _complaint.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final res = await ApiClient.get('/doctors');
      if (!mounted) return;
      setState(() {
        _doctors = asMapList(res);
        _loading = false;
        _loadError = null;
      });
      _loadMine();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e is ApiException ? e.message : 'Gagal memuat data.';
      });
    }
  }

  Future<void> _loadMine() async {
    try {
      final res = await ApiClient.get('/appointments/my');
      if (!mounted) return;
      setState(() => _mine = asMapList(res));
    } catch (_) {}
  }

  Future<void> _loadAvailability() async {
    if (_doctorId == null) return;
    final seq = ++_seq;
    setState(() {
      _error = '';
      _avail = null;
      _loadingAvail = true;
    });
    try {
      final res = await ApiClient.get('/appointments/availability',
          query: {'doctor_id': '$_doctorId', 'date': _dateStr});
      if (!mounted || seq != _seq) return;
      final d = res is Map ? res['data'] : null;
      setState(() {
        _avail = d is Map ? Map<String, dynamic>.from(d) : null;
        _loadingAvail = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e is ApiException ? e.detail : 'Gagal memuat ketersediaan';
        _loadingAvail = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: today.add(const Duration(days: 365)),
    );
    if (d != null) {
      setState(() => _date = d);
      _loadAvailability();
    }
  }

  Future<void> _book() async {
    if (!_canBook) {
      setState(() => _error = _avail != null && !_scheduleMatches
          ? 'Dokter tidak memiliki jadwal praktik pada hari ${_hariLabel[_dayKey]}.'
          : 'Lengkapi data booking');
      return;
    }
    setState(() {
      _booking = true;
      _error = '';
    });
    try {
      await ApiClient.post('/appointments', {
        'doctor_id': _doctorId,
        'appointment_date': _dateStr,
        'complaint': _complaint.text.trim(),
      });
      await _loadMine();
      _complaint.clear();
      await _loadAvailability();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Booking berhasil dibuat')));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.errors.containsKey('nik')
            ? 'Lengkapi data diri dulu: daftar kunjungan pertama lewat menu Kunjungan.'
            : e.detail;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal booking');
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: child,
      );

  Widget _formCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldLabel('Tanggal'),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: appInput().copyWith(
                  suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.muted)),
              child: Text(DateFormat('dd/MM/yyyy').format(_date),
                  style: const TextStyle(fontSize: 14)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text.rich(TextSpan(
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
              children: [
                const TextSpan(text: 'Hari: '),
                TextSpan(
                    text: _hariLabel[_dayKey],
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF334155))),
              ],
            )),
          ),
          const SizedBox(height: 14),
          fieldLabel('Dokter'),
          DropdownButtonFormField<int>(
            value: _doctorId,
            isExpanded: true,
            decoration: appInput(),
            hint: const Text('Pilih dokter'),
            items: _doctors.map((d) {
              final name = d['user'] is Map ? d['user']['name'] : '';
              final poli = d['polyclinic'] is Map ? d['polyclinic']['name'] : '';
              return DropdownMenuItem<int>(
                value: (d['id'] as num).toInt(),
                child: Text('$name - $poli', overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: (v) {
              setState(() => _doctorId = v);
              _loadAvailability();
            },
          ),
          const SizedBox(height: 14),
          fieldLabel('Keluhan'),
          TextField(
            controller: _complaint,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: appInput(hint: 'Tuliskan keluhan Anda'),
          ),
          if (_doctorId != null && _avail != null && !_scheduleMatches) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                'Dokter tidak memiliki jadwal praktik pada hari ${_hariLabel[_dayKey]}. Silakan pilih tanggal yang sesuai jadwal dokter.',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF78350F)),
              ),
            ),
          ],
          if (_error.isNotEmpty) ...[const SizedBox(height: 12), errorBox(_error)],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: (_booking || !_canBook) ? null : _book,
              child: Text(_booking ? 'Memproses...' : 'Booking'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _availCard() {
    Widget body;
    if (_loadingAvail) {
      body = const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)));
    } else if (_avail == null) {
      body = const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Pilih dokter dan tanggal.', style: TextStyle(color: AppColors.muted)));
    } else {
      final a = _avail!;
      final s = a['schedule'] is Map ? a['schedule'] as Map : {};
      String hm(dynamic v) {
        final t = (v ?? '').toString();
        return t.length >= 5 ? t.substring(0, 5) : t;
      }

      final est = (a['estimates'] is List) ? a['estimates'] as List : [];
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
              'Jadwal: ${_hariLabel[s['day']] ?? s['day']} (${hm(s['start_time'])} - ${hm(s['end_time'])})',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF115E59))),
          const SizedBox(height: 4),
          Text('Kuota: ${a['booked']} / ${s['quota'] ?? '-'} terisi',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
          Text('Sisa: ${a['remaining']}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
          Text('Durasi per pasien: ${a['duration_per_patient']} menit',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(maxHeight: 240),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: const Color(0xFFF8FAFC),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: const Row(children: [
                    Expanded(child: Text('Antrian', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                    Expanded(child: Text('Estimasi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                    Expanded(child: Text('Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                  ]),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: est.length,
                    itemBuilder: (_, i) {
                      final e = est[i] as Map;
                      final free = e['available'] == true;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: const BoxDecoration(
                            border: Border(top: BorderSide(color: AppColors.line))),
                        child: Row(children: [
                          Expanded(
                              child: Text('${e['queue_number']}',
                                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'))),
                          Expanded(child: Text('${e['estimated_time']}', style: const TextStyle(fontSize: 12))),
                          Expanded(
                              child: Text(free ? 'Tersedia' : 'Terisi',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: free ? const Color(0xFF047857) : AppColors.faint))),
                        ]),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ketersediaan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          body,
        ],
      ),
    );
  }

  Widget _mineCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Booking Saya', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (_mine.isEmpty)
            const Text('Belum ada booking.', style: TextStyle(color: AppColors.muted))
          else
            ..._mine.map((a) {
              final q = a['queue'] is Map ? a['queue'] as Map : {};
              final d = a['doctor'] is Map && a['doctor']['user'] is Map
                  ? a['doctor']['user']['name']
                  : '';
              final est = (a['estimated_start_time'] ?? '').toString();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${q['queue_number'] ?? ''} - $d',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                        '${fmtDate(a['appointment_date'])} | Estimasi ${est.length >= 5 ? est.substring(0, 5) : est} | Status ${a['appointment_status'] ?? ''}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    Text('${a['complaint'] ?? ''}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_loadError != null) {
      return ErrorRetry(
        message: _loadError!,
        onRetry: () {
          setState(() {
            _loading = true;
            _loadError = null;
          });
          _init();
        },
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        await _loadMine();
        await _loadAvailability();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Booking Kunjungan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
              'Pilih tanggal dan dokter sesuai jadwal praktik. Jam dilayani ditentukan dari antrian.',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 16),
          _formCard(),
          const SizedBox(height: 14),
          _availCard(),
          const SizedBox(height: 14),
          _mineCard(),
        ],
      ),
    );
  }
}