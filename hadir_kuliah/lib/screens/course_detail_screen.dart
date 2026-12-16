import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/attendance_calculator.dart';
import '../core/formatters.dart';
import '../models/attendance_record.dart';
import '../models/course.dart';
import '../state/app_state.dart';
import '../widgets/attendance_sheet.dart';
import '../widgets/common_widgets.dart';
import 'course_form_screen.dart';

/// Detail satu mata kuliah: info, statistik kehadiran, dan riwayat pertemuan.
class CourseDetailScreen extends StatelessWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final course = state.courseById(courseId);

    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Mata Kuliah')),
        body: const EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Mata kuliah tidak ditemukan',
          message: 'Data mata kuliah ini mungkin sudah dihapus.',
        ),
      );
    }

    final stats = state.statistik(course);
    final riwayat = state.kehadiranUntuk(course.id)
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: Text(course.name, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opsi mata kuliah',
            onSelected: (aksi) async {
              if (aksi == 'ubah') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CourseFormScreen(course: course),
                  ),
                );
              } else if (aksi == 'hapus') {
                await _hapusMataKuliah(context, state, course);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'ubah',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Ubah Mata Kuliah'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'hapus',
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Hapus Mata Kuliah'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          _KartuInfo(course: course),
          const SizedBox(height: 12),
          _KartuStatistik(course: course, stats: stats),
          const SizedBox(height: 12),
          SectionHeader('Riwayat Kehadiran (${riwayat.length})'),
          if (riwayat.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Belum ada catatan kehadiran. Tekan tombol "Catat Kehadiran" untuk menambah.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            )
          else
            for (final r in riwayat)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TileRiwayat(record: r, course: course),
              ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_catat_kehadiran',
        onPressed: () => tampilkanLembarKehadiran(context, course),
        icon: const Icon(Icons.how_to_reg_outlined),
        label: const Text('Catat Kehadiran'),
      ),
    );
  }

  Future<void> _hapusMataKuliah(
      BuildContext context, AppState state, Course course) async {
    final yakin = await konfirmasi(
      context,
      judul: 'Hapus mata kuliah?',
      pesan:
          '"${course.name}" beserta seluruh catatan kehadirannya akan dihapus dari perangkat. '
          'Tugas yang terkait tidak dihapus, tetapi tidak lagi terhubung ke mata kuliah ini.',
      labelYa: 'Hapus',
      bahaya: true,
    );
    if (!yakin || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final err = await state.hapusMataKuliah(course.id);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(err ?? 'Mata kuliah "${course.name}" dihapus.'),
      ));
  }
}

class _KartuInfo extends StatelessWidget {
  final Course course;
  const _KartuInfo({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    course.name,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                LencanaMode(course.mode),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${course.code} • ${course.credits} SKS',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            _BarisInfo(
              icon: Icons.person_outline,
              label: 'Dosen',
              nilai: course.lecturer.isEmpty ? '-' : course.lecturer,
            ),
            _BarisInfo(
              icon: Icons.schedule_outlined,
              label: 'Jadwal',
              nilai:
                  '${namaHari(course.day)}, ${course.startTime}-${course.endTime}',
            ),
            _BarisInfo(
              icon: Icons.place_outlined,
              label: 'Ruang / tautan',
              nilai: course.location.isEmpty ? '-' : course.location,
            ),
            _BarisInfo(
              icon: Icons.event_repeat_outlined,
              label: 'Rencana pertemuan',
              nilai: '${course.totalMeetings} pertemuan • target ${course.minAttendancePercent}%',
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String nilai;
  const _BarisInfo({required this.icon, required this.label, required this.nilai});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          SizedBox(
            width: 116,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(nilai, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _KartuStatistik extends StatelessWidget {
  final Course course;
  final AttendanceStats stats;
  const _KartuStatistik({required this.course, required this.stats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final Color warna;
    final IconData ikon;
    switch (stats.risk) {
      case AttendanceRisk.aman:
        warna = const Color(0xFF15803D);
        ikon = Icons.verified_outlined;
      case AttendanceRisk.ambangBatas:
        warna = const Color(0xFFB45309);
        ikon = Icons.timer_outlined;
      case AttendanceRisk.melebihiBatas:
        warna = scheme.error;
        ikon = Icons.error_outline;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  stats.totalRecorded == 0 ? '-' : persen(stats.percent),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: warna,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Kehadiran dari ${stats.totalRecorded} pertemuan tercatat '
                      '(target ${course.minAttendancePercent}%)',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: stats.totalRecorded == 0
                    ? 0
                    : (stats.percent / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                color: warna,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _KotakAngka(
                    angka: '${stats.present}',
                    label: 'Hadir',
                    warna: const Color(0xFF15803D),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KotakAngka(
                    angka: '${stats.excused}',
                    label: 'Izin/Sakit',
                    warna: const Color(0xFFB45309),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KotakAngka(
                    angka: '${stats.absent}',
                    label: 'Alpha',
                    warna: scheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(ikon, size: 18, color: warna),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status: ${stats.riskLabel}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: warna,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Batas tidak hadir untuk ${course.totalMeetings} pertemuan '
                          'dengan target ${course.minAttendancePercent}% adalah '
                          '${stats.maxAllowedAbsent} kali. Tidak hadir tercatat: '
                          '${stats.notPresent} kali. Sisa toleransi: '
                          '${stats.remainingAbsentQuota < 0 ? '0 (melewati batas ${-stats.remainingAbsentQuota})' : stats.remainingAbsentQuota} kali.',
                          style: const TextStyle(fontSize: 12, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KotakAngka extends StatelessWidget {
  final String angka;
  final String label;
  final Color warna;
  const _KotakAngka({required this.angka, required this.label, required this.warna});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            angka,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: warna,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _TileRiwayat extends StatelessWidget {
  final AttendanceRecord record;
  final Course course;
  const _TileRiwayat({required this.record, required this.course});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final tanggal = record.dateTime;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 14, right: 4, top: 2, bottom: 2),
        title: Text(
          tanggalPanjang(tanggal),
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LencanaKehadiran(record.status),
              if (record.note.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  record.note,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Opsi catatan',
          onSelected: (aksi) async {
            if (aksi == 'ubah') {
              tampilkanLembarKehadiran(context, course, tanggalAwal: tanggal);
            } else if (aksi == 'hapus') {
              final yakin = await konfirmasi(
                context,
                judul: 'Hapus catatan kehadiran?',
                pesan: 'Catatan tanggal ${tanggalPendek(tanggal)} akan dihapus.',
                labelYa: 'Hapus',
                bahaya: true,
              );
              if (!yakin || !context.mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              final err = await state.hapusKehadiran(record.id);
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(SnackBar(
                content: Text(err ?? 'Catatan kehadiran dihapus.'),
              ));
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'ubah', child: Text('Ubah')),
            PopupMenuItem(value: 'hapus', child: Text('Hapus')),
          ],
        ),
        onTap: () => tampilkanLembarKehadiran(
          context,
          course,
          tanggalAwal: tanggal,
        ),
      ),
    );
  }
}
