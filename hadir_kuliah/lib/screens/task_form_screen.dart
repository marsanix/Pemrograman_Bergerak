import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/validators.dart';
import '../models/task_item.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';

/// Form tambah / ubah tugas dengan validasi input.
class TaskFormScreen extends StatefulWidget {
  final TaskItem? task;
  const TaskFormScreen({super.key, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judul;
  late final TextEditingController _catatan;
  late final TextEditingController _estimasi;
  late String _courseId; // '' berarti tanpa mata kuliah
  late DateTime _deadline;
  late TaskPriority _prioritas;
  late TaskStatus _status;
  String? _errorDeadline;
  bool _menyimpan = false;

  bool get _modeUbah => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _judul = TextEditingController(text: t?.title ?? '');
    _catatan = TextEditingController(text: t?.notes ?? '');
    _estimasi = TextEditingController(text: '${t?.estimatedMinutes ?? 60}');
    _courseId = t?.courseId ?? '';
    _prioritas = t?.priority ?? TaskPriority.medium;
    _status = t?.status ?? TaskStatus.todo;
    if (t != null) {
      _deadline = t.deadline;
    } else {
      final besok = DateTime.now().add(const Duration(days: 1));
      _deadline = DateTime(besok.year, besok.month, besok.day, 23, 59);
    }
  }

  @override
  void dispose() {
    _judul.dispose();
    _catatan.dispose();
    _estimasi.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal tenggat',
    );
    if (dipilih == null) return;
    setState(() {
      _deadline = DateTime(
        dipilih.year,
        dipilih.month,
        dipilih.day,
        _deadline.hour,
        _deadline.minute,
      );
      _errorDeadline = null;
    });
  }

  Future<void> _pilihJam() async {
    final dipilih = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
      helpText: 'Pilih jam tenggat',
    );
    if (dipilih == null) return;
    setState(() {
      _deadline = DateTime(
        _deadline.year,
        _deadline.month,
        _deadline.day,
        dipilih.hour,
        dipilih.minute,
      );
      _errorDeadline = null;
    });
  }

  Future<void> _simpan() async {
    final validForm = _formKey.currentState?.validate() ?? false;
    final deadlineValid =
        _modeUbah || _deadline.isAfter(DateTime.now());
    setState(() {
      _errorDeadline = deadlineValid
          ? null
          : 'Tenggat tidak boleh di masa lalu untuk tugas baru.';
    });
    if (!validForm || !deadlineValid) return;

    setState(() => _menyimpan = true);
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final lama = widget.task;
    final sekarang = DateTime.now().toIso8601String();

    final task = TaskItem(
      id: lama?.id ?? 'task-${DateTime.now().microsecondsSinceEpoch}',
      courseId: _courseId.isEmpty ? null : _courseId,
      title: _judul.text.trim(),
      notes: _catatan.text.trim(),
      deadline: _deadline,
      estimatedMinutes: int.parse(_estimasi.text.trim()),
      priority: _prioritas,
      status: _status,
      createdAt: lama?.createdAt ?? sekarang,
      updatedAt: sekarang,
      synced: false,
    );

    final err = await state.simpanTugas(task, baru: lama == null);
    if (!mounted) return;
    if (err != null) {
      setState(() => _menyimpan = false);
      tampilkanPesan(context, err, error: true);
      return;
    }
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(lama == null ? 'Tugas ditambahkan.' : 'Tugas diperbarui.'),
      ));
  }

  Future<void> _hapus() async {
    final task = widget.task;
    if (task == null) return;
    final yakin = await konfirmasi(
      context,
      judul: 'Hapus tugas?',
      pesan: '"${task.title}" akan dihapus dari perangkat.',
      labelYa: 'Hapus',
      bahaya: true,
    );
    if (!yakin || !mounted) return;
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final err = await state.hapusTugas(task.id);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(err ?? 'Tugas dihapus.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final courses = state.courses;
    // Pastikan nilai dropdown selalu valid (mis. mata kuliah sudah dihapus).
    final nilaiDropdown = courses.any((c) => c.id == _courseId) ? _courseId : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_modeUbah ? 'Ubah Tugas' : 'Tambah Tugas'),
        actions: [
          if (_modeUbah)
            IconButton(
              tooltip: 'Hapus tugas',
              onPressed: _hapus,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _judul,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Judul tugas *',
                hintText: 'Contoh: Laporan praktikum modul 3',
                prefixIcon: Icon(Icons.assignment_outlined),
              ),
              validator: Validators.judulTugas,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: nilaiDropdown,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Mata kuliah (opsional)',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Umum (tanpa mata kuliah)'),
                ),
                for (final c in courses)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      '${c.code} • ${c.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _courseId = v ?? ''),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pilihTanggal,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Tanggal tenggat *',
                        prefixIcon: Icon(Icons.event_outlined),
                      ),
                      child: Text(tanggalPendek(_deadline)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 124,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pilihJam,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Jam *',
                        prefixIcon: Icon(Icons.schedule_outlined),
                      ),
                      child: Text(jam(_deadline)),
                    ),
                  ),
                ),
              ],
            ),
            if (_errorDeadline != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(
                  _errorDeadline!,
                  style: TextStyle(fontSize: 12, color: scheme.error),
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _estimasi,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Estimasi waktu pengerjaan *',
                suffixText: 'menit',
                prefixIcon: Icon(Icons.timer_outlined),
                helperText: 'Antara 15 sampai 600 menit.',
              ),
              validator: (v) => Validators.angkaRentang(
                v,
                label: 'Estimasi',
                min: 15,
                max: 600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Prioritas',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in TaskPriority.values)
                  ChoiceChip(
                    label: Text(p.label),
                    selected: _prioritas == p,
                    selectedColor: warnaPrioritas(p).withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _prioritas = p),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Status',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in TaskStatus.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _catatan,
              maxLines: 3,
              maxLength: 240,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Detail singkat, bab, atau tautan referensi',
                alignLabelWithHint: true,
              ),
              validator: (v) => Validators.catatan(v, max: 240),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan Tugas'),
            ),
          ],
        ),
      ),
    );
  }
}
