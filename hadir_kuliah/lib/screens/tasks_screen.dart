import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/task_item.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';
import '../widgets/status_internet_bar.dart';
import 'task_form_screen.dart';

enum _FilterTugas { semua, aktif, terlambat, selesai }

extension on _FilterTugas {
  String get label {
    switch (this) {
      case _FilterTugas.semua:
        return 'Semua';
      case _FilterTugas.aktif:
        return 'Belum selesai';
      case _FilterTugas.terlambat:
        return 'Terlambat';
      case _FilterTugas.selesai:
        return 'Selesai';
    }
  }
}

/// Tab Tugas: daftar tugas dengan filter, tandai selesai, dan tambah/ubah.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _FilterTugas _filter = _FilterTugas.semua;

  List<TaskItem> _terapkan(List<TaskItem> semua, DateTime now) {
    switch (_filter) {
      case _FilterTugas.semua:
        return [...semua]..sort((a, b) => a.deadline.compareTo(b.deadline));
      case _FilterTugas.aktif:
        return semua.where((t) => !t.isDone).toList()
          ..sort((a, b) => a.deadline.compareTo(b.deadline));
      case _FilterTugas.terlambat:
        return semua.where((t) => t.terlambat(now)).toList()
          ..sort((a, b) => a.deadline.compareTo(b.deadline));
      case _FilterTugas.selesai:
        return semua.where((t) => t.isDone).toList()
          ..sort((a, b) => b.deadline.compareTo(a.deadline));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final daftar = _terapkan(state.tasks, now);

    return Scaffold(
      appBar: AppBar(title: const Text('Tugas')),
      body: Column(
        children: [
          const StatusInternetBar(),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in _FilterTugas.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: daftar.isEmpty
                ? EmptyState(
                    icon: _filter == _FilterTugas.selesai
                        ? Icons.task_alt_outlined
                        : Icons.assignment_outlined,
                    title: _judulKosong(),
                    message: _pesanKosong(),
                    actionLabel: _filter == _FilterTugas.semua
                        ? 'Tambah Tugas'
                        : null,
                    onAction: _filter == _FilterTugas.semua
                        ? () => _bukaForm(context)
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: daftar.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (_, i) =>
                        _KartuTugas(task: daftar[i], now: now),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_tugas',
        onPressed: () => _bukaForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tugas'),
      ),
    );
  }

  String _judulKosong() {
    switch (_filter) {
      case _FilterTugas.semua:
        return 'Belum ada tugas';
      case _FilterTugas.aktif:
        return 'Tidak ada tugas yang belum selesai';
      case _FilterTugas.terlambat:
        return 'Tidak ada tugas terlambat';
      case _FilterTugas.selesai:
        return 'Belum ada tugas selesai';
    }
  }

  String _pesanKosong() {
    switch (_filter) {
      case _FilterTugas.semua:
        return 'Catat tugas kuliah beserta tenggat dan estimasi waktunya agar tidak terlewat.';
      case _FilterTugas.aktif:
        return 'Semua tugas sudah selesai. Kerja bagus!';
      case _FilterTugas.terlambat:
        return 'Semua tugas masih dalam tenggat waktu.';
      case _FilterTugas.selesai:
        return 'Tandai tugas sebagai selesai untuk melihatnya di sini.';
    }
  }

  void _bukaForm(BuildContext context, {TaskItem? task}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)),
    );
  }
}

class _KartuTugas extends StatelessWidget {
  final TaskItem task;
  final DateTime now;
  const _KartuTugas({required this.task, required this.now});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.read<AppState>();
    final kode = state.courseById(task.courseId)?.code ?? 'Umum';
    final terlambat = task.terlambat(now);
    final selesai = task.isDone;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 10, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: selesai,
                onChanged: (_) async {
                  final messenger = ScaffoldMessenger.of(context);
                  final err = await state.ubahStatusTugas(
                    task,
                    selesai ? TaskStatus.todo : TaskStatus.done,
                  );
                  if (err != null) {
                    messenger.showSnackBar(SnackBar(content: Text(err)));
                  }
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration:
                              selesai ? TextDecoration.lineThrough : null,
                          color: selesai ? scheme.onSurfaceVariant : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$kode • ${tanggalPendek(task.deadline)}, ${jam(task.deadline)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selesai ? 'Selesai' : hitungMundur(task.deadline, now: now),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selesai
                            ? const Color(0xFF15803D)
                            : terlambat
                                ? scheme.error
                                : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        LencanaPrioritas(task.priority),
                        Lencana(
                          'Estimasi ${formatMenit(task.estimatedMinutes)}',
                          warna: const Color(0xFF475569),
                          icon: Icons.timer_outlined,
                        ),
                        if (task.status == TaskStatus.doing)
                          const Lencana(
                            'Sedang dikerjakan',
                            warna: Color(0xFF1D4ED8),
                            icon: Icons.autorenew,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
