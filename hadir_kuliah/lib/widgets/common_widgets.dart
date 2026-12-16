import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../models/course.dart';
import '../models/task_item.dart';

/// Menampilkan SnackBar singkat (error memakai warna error tema).
void tampilkanPesan(BuildContext context, String pesan, {bool error = false}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(pesan),
      backgroundColor: error ? scheme.error : null,
      duration: Duration(seconds: error ? 5 : 3),
    ));
}

/// Dialog konfirmasi sederhana. Mengembalikan true bila pengguna setuju.
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required String pesan,
  String labelYa = 'Ya',
  String labelTidak = 'Batal',
  bool bahaya = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: Text(pesan),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(labelTidak),
        ),
        FilledButton(
          style: bahaya
              ? FilledButton.styleFrom(backgroundColor: scheme.error)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(labelYa),
        ),
      ],
    ),
  );
  return hasil ?? false;
}

/// Judul bagian dengan aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Tampilan saat daftar kosong.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: scheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kotak informasi berwarna (catatan, peringatan, error).
class InfoBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? warna;
  final Widget? aksi;

  const InfoBox({
    super.key,
    required this.icon,
    required this.text,
    this.warna,
    this.aksi,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = warna ?? scheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: scheme.onSurface, height: 1.4),
                ),
                if (aksi != null) ...[const SizedBox(height: 8), aksi!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lencana kecil berwarna untuk status/mode/prioritas.
class Lencana extends StatelessWidget {
  final String label;
  final Color warna;
  final IconData? icon;

  const Lencana(this.label, {super.key, required this.warna, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: warna),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Helper warna & ikon ----------

Color warnaMode(CourseMode mode) {
  switch (mode) {
    case CourseMode.tatapMuka:
      return const Color(0xFF2563EB);
    case CourseMode.online:
      return const Color(0xFF7C3AED);
    case CourseMode.hybrid:
      return const Color(0xFF0D9488);
  }
}

IconData ikonMode(CourseMode mode) {
  switch (mode) {
    case CourseMode.tatapMuka:
      return Icons.meeting_room_outlined;
    case CourseMode.online:
      return Icons.videocam_outlined;
    case CourseMode.hybrid:
      return Icons.devices_outlined;
  }
}

class LencanaMode extends StatelessWidget {
  final CourseMode mode;
  const LencanaMode(this.mode, {super.key});

  @override
  Widget build(BuildContext context) =>
      Lencana(mode.label, warna: warnaMode(mode), icon: ikonMode(mode));
}

Color warnaStatusKehadiran(AttendanceStatus s) {
  switch (s) {
    case AttendanceStatus.hadirOffline:
      return const Color(0xFF15803D);
    case AttendanceStatus.hadirOnline:
      return const Color(0xFF0369A1);
    case AttendanceStatus.izin:
      return const Color(0xFFB45309);
    case AttendanceStatus.sakit:
      return const Color(0xFFC2410C);
    case AttendanceStatus.alpha:
      return const Color(0xFFB91C1C);
  }
}

IconData ikonStatusKehadiran(AttendanceStatus s) {
  switch (s) {
    case AttendanceStatus.hadirOffline:
      return Icons.school_outlined;
    case AttendanceStatus.hadirOnline:
      return Icons.videocam_outlined;
    case AttendanceStatus.izin:
      return Icons.assignment_outlined;
    case AttendanceStatus.sakit:
      return Icons.local_hospital_outlined;
    case AttendanceStatus.alpha:
      return Icons.person_off_outlined;
  }
}

class LencanaKehadiran extends StatelessWidget {
  final AttendanceStatus status;
  const LencanaKehadiran(this.status, {super.key});

  @override
  Widget build(BuildContext context) => Lencana(
        status.label,
        warna: warnaStatusKehadiran(status),
        icon: ikonStatusKehadiran(status),
      );
}

Color warnaPrioritas(TaskPriority p) {
  switch (p) {
    case TaskPriority.high:
      return const Color(0xFFB91C1C);
    case TaskPriority.medium:
      return const Color(0xFFB45309);
    case TaskPriority.low:
      return const Color(0xFF15803D);
  }
}

class LencanaPrioritas extends StatelessWidget {
  final TaskPriority priority;
  const LencanaPrioritas(this.priority, {super.key});

  @override
  Widget build(BuildContext context) => Lencana(
        'Prioritas ${priority.label}',
        warna: warnaPrioritas(priority),
      );
}
