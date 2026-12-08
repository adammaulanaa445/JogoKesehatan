import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme.dart';

// ---------- helper membaca data kunjungan (sama logikanya dengan web) ----------
String visitStatus(Map v) {
  final q = v['queue'];
  final s = (q is Map ? q['status'] : null) ?? v['status'] ?? 'menunggu';
  return s.toString();
}

String visitQueueNo(Map v) {
  final q = v['queue'];
  final n = q is Map ? q['queue_number'] : null;
  return n?.toString() ?? '-';
}

String visitPoli(Map v) {
  final p = v['polyclinic'];
  return (p is Map ? p['name'] : null)?.toString() ?? 'Poli';
}

String visitDoctor(Map v) {
  final d = v['doctor'];
  final u = d is Map ? d['user'] : null;
  return (u is Map ? u['name'] : null)?.toString() ?? 'Dokter';
}

String fmtDate(dynamic raw) {
  final d = DateTime.tryParse(raw?.toString() ?? '');
  if (d == null) return '';
  return DateFormat('d MMMM yyyy', 'id_ID').format(d.toLocal());
}

// ---------- widget ----------
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final st = statusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: st.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(st.label,
          style: TextStyle(
              color: st.fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48, color: AppColors.faint),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}