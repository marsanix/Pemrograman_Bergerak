import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/attendance_calculator.dart';
import '../core/formatters.dart';
import '../models/course.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';
import '../widgets/status_internet_bar.dart';
import 'course_detail_screen.dart';
import 'course_form_screen.dart';

/// Tab Jadwal: daftar mata kuliah dikelompokkan per hari.
class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final courses = state.courses;

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Kuliah')),
      body: Column(
        children: [
          const StatusInternetBar(),
          Expanded(
            child: courses.isEmpty
                ? EmptyState(
                    icon: Icons.calendar_month_outlined,
                    title: 'Belum ada mata kuliah',
                    message:
                        'Tambahkan mata kuliah beserta jadwalnya untuk mulai mencatat kehadiran kuliah hybrid Anda.',
                    actionLabel: 'Tambah Mata Kuliah',
                    onAction: () => _bukaForm(context),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    children: [
                      for (var hari = 1; hari <= 7; hari++)
                        ..._bagianHari(context, state, hari),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Tag unik: beberapa tab tetap hidup di IndexedStack, jadi tiap FAB
        // perlu heroTag berbeda agar transisi rute tidak bentrok.
        heroTag: 'fab_mata_kuliah',
        onPressed: () => _bukaForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Mata Kuliah'),
      ),
    );
  }

  void _bukaForm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CourseFormScreen()),
    );
  }

  List<Widget> _bagianHari(BuildContext context, AppState state, int hari) {
    final daftar = state.courses.where((c) => c.day == hari).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    if (daftar.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 8),
        child: Row(
          children: [
            Text(
              namaHari(hari),
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            Text(
              '${daftar.length} mata kuliah',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      for (final c in daftar)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _KartuMataKuliah(course: c),
        ),
    ];
  }
}

class _KartuMataKuliah extends StatelessWidget {
  final Course course;
  const _KartuMataKuliah({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.watch<AppState>();
    final stats = state.statistik(course);

    final Color warnaRisiko;
    switch (stats.risk) {
      case AttendanceRisk.aman:
        warnaRisiko = const Color(0xFF15803D);
      case AttendanceRisk.ambangBatas:
        warnaRisiko = const Color(0xFFB45309);
      case AttendanceRisk.melebihiBatas:
        warnaRisiko = scheme.error;
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CourseDetailScreen(courseId: course.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 58,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.startTime,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      course.endTime,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Container(
                width: 3,
                height: 74,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: warnaMode(course.mode),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        course.code,
                        '${course.credits} SKS',
                        if (course.lecturer.isNotEmpty) course.lecturer,
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        LencanaMode(course.mode),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            stats.totalRecorded == 0
                                ? 'Belum ada catatan kehadiran'
                                : '${persen(stats.percent)} • ${stats.riskLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: stats.totalRecorded == 0
                                  ? scheme.onSurfaceVariant
                                  : warnaRisiko,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: stats.totalRecorded == 0
                            ? 0
                            : (stats.percent / 100).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: scheme.surfaceContainerHighest,
                        color: warnaRisiko,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 4, top: 24),
                child: Icon(Icons.chevron_right, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
