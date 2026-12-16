import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/attendance_calculator.dart';
import '../core/formatters.dart';
import '../models/course.dart';
import '../models/task_item.dart';
import '../state/app_state.dart';
import '../widgets/attendance_sheet.dart';
import '../widgets/common_widgets.dart';
import 'course_detail_screen.dart';
import 'task_form_screen.dart';

/// Layar Beranda: ringkasan hari ini (cuaca, jadwal, kehadiran, tugas, AI).
class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onPindahTab;
  const DashboardScreen({super.key, required this.onPindahTab});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('HadirKuliah'),
            Text(
              tanggalPanjang(now),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang cuaca',
            onPressed: state.cuacaLoading ? null : () => state.muatCuaca(),
            icon: state.cuacaLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.muatCuaca(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _KartuCuaca(state: state),
            const SizedBox(height: 12),
            _KartuPeringatan(state: state),
            _StatistikRingkas(state: state),
            const SectionHeader('Jadwal Hari Ini'),
            ..._jadwalHariIni(context, state, now),
            SectionHeader(
              'Tugas Terdekat',
              actionLabel: 'Semua tugas',
              onAction: () => onPindahTab(2),
            ),
            ..._tugasTerdekat(context, state),
            const SizedBox(height: 8),
            _KartuAi(onTap: () => onPindahTab(3)),
          ],
        ),
      ),
    );
  }

  List<Widget> _jadwalHariIni(
      BuildContext context, AppState state, DateTime now) {
    final daftar = state.mataKuliahHariIni(now);
    if (daftar.isEmpty) {
      return [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.event_busy_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Tidak ada jadwal kuliah hari ini. Waktu yang ada bisa dipakai untuk mengerjakan tugas.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
      ];
    }
    return [
      for (final c in daftar)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _KartuJadwalHariIni(course: c),
        ),
    ];
  }

  List<Widget> _tugasTerdekat(BuildContext context, AppState state) {
    final daftar = state.tugasTerdekat(limit: 3);
    if (daftar.isEmpty) {
      return [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'Belum ada tugas aktif. Tambahkan lewat tab Tugas.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
      ];
    }
    return [
      for (final t in daftar)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _TileTugasRingkas(task: t),
        ),
    ];
  }
}

IconData _ikonCuaca(int code) {
  if (code == 0) return Icons.wb_sunny_outlined;
  if (code == 1 || code == 2) return Icons.wb_cloudy_outlined;
  if (code == 3) return Icons.cloud_outlined;
  if (code == 45 || code == 48) return Icons.blur_on_outlined;
  if (code >= 51 && code <= 67) return Icons.grain_outlined;
  if (code >= 71 && code <= 77) return Icons.ac_unit_outlined;
  if (code >= 80 && code <= 82) return Icons.water_drop_outlined;
  if (code >= 95) return Icons.thunderstorm_outlined;
  return Icons.cloud_outlined;
}

class _KartuCuaca extends StatelessWidget {
  final AppState state;
  const _KartuCuaca({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = state.cuaca;

    if (info == null) {
      if (state.cuacaLoading) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 12),
                Text('Memuat informasi cuaca kampus...'),
              ],
            ),
          ),
        );
      }
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_off_outlined, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Informasi cuaca belum tersedia.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                state.cuacaError ??
                    'Data cuaca membutuhkan koneksi internet. Fitur lain tetap berjalan normal.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: state.muatCuaca,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final warnaIkon = info.isRainy
        ? const Color(0xFF0369A1)
        : const Color(0xFFD97706);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: warnaIkon.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_ikonCuaca(info.weatherCode),
                      color: warnaIkon, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cuaca Kampus • ${info.locationLabel}',
                        style: theme.textTheme.labelMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      Text(
                        '${info.temperatureC.round()}°C · ${info.description}',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                if (state.cuacaStale)
                  const Lencana('Data cache',
                      warna: Color(0xFFB45309), icon: Icons.history),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.water_drop_outlined, size: 16),
                const SizedBox(width: 6),
                Text('Peluang hujan hari ini: ${info.precipitationProbability}%',
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                info.recommendation,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sumber: Open-Meteo (open-meteo.com) • diperbarui ${waktuLalu(info.fetchedAt)}',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
            if (state.cuacaError != null) ...[
              const SizedBox(height: 4),
              Text(
                state.cuacaError!,
                style: TextStyle(fontSize: 11, color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KartuPeringatan extends StatelessWidget {
  final AppState state;
  const _KartuPeringatan({required this.state});

  @override
  Widget build(BuildContext context) {
    final berisiko = state.mataKuliahBerisiko;
    if (berisiko.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: const Color(0xFFFFF7ED),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFFDBA74)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Color(0xFFC2410C), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Perhatian Kehadiran',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF9A3412),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (final c in berisiko)
                Builder(builder: (context) {
                  final st = state.statistik(c);
                  final melebihi = st.risk == AttendanceRisk.melebihiBatas;
                  return InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CourseDetailScreen(courseId: c.id),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            melebihi
                                ? Icons.error_outline
                                : Icons.timer_outlined,
                            size: 16,
                            color: melebihi
                                ? scheme.error
                                : const Color(0xFFC2410C),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${c.code} • ${st.riskLabel}: tidak hadir '
                              '${st.notPresent} dari batas ${st.maxAllowedAbsent} pertemuan.',
                              style: const TextStyle(fontSize: 12.5, height: 1.3),
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatistikRingkas extends StatelessWidget {
  final AppState state;
  const _StatistikRingkas({required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final persen = state.totalKehadiranTercatat == 0
        ? '-'
        : persen_(state.persenKehadiranKeseluruhan);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: _KotakStat(
              nilai: persen,
              label: 'Kehadiran',
              icon: Icons.fact_check_outlined,
              warna: const Color(0xFF15803D),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _KotakStat(
              nilai: '${state.jumlahTugasAktif}',
              label: 'Tugas aktif',
              icon: Icons.assignment_outlined,
              warna: scheme.primary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _KotakStat(
              nilai: '${state.jumlahTugasTerlambat}',
              label: 'Terlambat',
              icon: Icons.schedule_outlined,
              warna: state.jumlahTugasTerlambat > 0
                  ? scheme.error
                  : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  String persen_(double v) => '${v.toStringAsFixed(0)}%';
}

class _KotakStat extends StatelessWidget {
  final String nilai;
  final String label;
  final IconData icon;
  final Color warna;

  const _KotakStat({
    required this.nilai,
    required this.label,
    required this.icon,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: warna),
            const SizedBox(height: 8),
            Text(
              nilai,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: warna,
              ),
            ),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuJadwalHariIni extends StatelessWidget {
  final Course course;
  const _KartuJadwalHariIni({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.watch<AppState>();
    final stats = state.statistik(course);
    final tercatat = state.kehadiranPada(course.id, DateTime.now());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 4,
                  height: 52,
                  decoration: BoxDecoration(
                    color: warnaMode(course.mode),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${course.startTime}-${course.endTime}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        course.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LencanaMode(course.mode),
                          if (course.location.isNotEmpty)
                            Text(
                              course.location,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kehadiran ${persen(stats.percent)} • ${stats.totalRecorded} pertemuan tercatat',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (tercatat != null)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => tampilkanLembarKehadiran(
                      context,
                      course,
                      tanggalAwal: DateTime.now(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Lencana(
                          tercatat.status.isPresent
                              ? 'Sudah dicatat'
                              : tercatat.status.label,
                          warna: tercatat.status.isPresent
                              ? const Color(0xFF15803D)
                              : warnaStatusKehadiran(tercatat.status),
                          icon: Icons.check_circle_outline,
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.edit_outlined,
                            size: 15, color: scheme.onSurfaceVariant),
                      ],
                    ),
                  )
                else
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => tampilkanLembarKehadiran(context, course),
                    icon: const Icon(Icons.how_to_reg_outlined, size: 18),
                    label: const Text('Catat'),
                  ),
              ],
            ),
            if (tercatat != null) ...[
              const SizedBox(height: 6),
              Text(
                'Status hari ini: ${tercatat.status.label}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: warnaStatusKehadiran(tercatat.status),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TileTugasRingkas extends StatelessWidget {
  final TaskItem task;
  const _TileTugasRingkas({required this.task});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.read<AppState>();
    final kode = state.courseById(task.courseId)?.code ?? 'Umum';
    final terlambat = task.terlambat();

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 6, right: 8, top: 2, bottom: 2),
        leading: Checkbox(
          value: task.isDone,
          onChanged: (_) async {
            final messenger = ScaffoldMessenger.of(context);
            final err = await state.ubahStatusTugas(task, TaskStatus.done);
            if (err != null) {
              messenger.showSnackBar(SnackBar(content: Text(err)));
            }
          },
        ),
        title: Text(
          task.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '$kode • ${hitungMundur(task.deadline)}',
          style: TextStyle(
            fontSize: 12.5,
            color: terlambat ? scheme.error : scheme.onSurfaceVariant,
            fontWeight: terlambat ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)),
        ),
      ),
    );
  }
}

class _KartuAi extends StatelessWidget {
  final VoidCallback onTap;
  const _KartuAi({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Asisten Rencana Belajar',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Bingung mulai belajar dari tugas yang mana? Minta AI menyusun prioritas belajar dari tugas Anda. Data dianonimkan lebih dulu.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1E40AF),
            ),
            onPressed: onTap,
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Buka Asisten AI'),
          ),
        ],
      ),
    );
  }
}
