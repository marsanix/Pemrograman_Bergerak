import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/validators.dart';
import '../models/course.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';

/// Form tambah / ubah mata kuliah dengan validasi input lengkap.
class CourseFormScreen extends StatefulWidget {
  final Course? course;
  const CourseFormScreen({super.key, this.course});

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _kode;
  late final TextEditingController _dosen;
  late final TextEditingController _sks;
  late final TextEditingController _ruang;
  late final TextEditingController _totalPertemuan;
  late final TextEditingController _minHadir;

  late int _hari;
  late CourseMode _mode;
  late TimeOfDay _jamMulai;
  late TimeOfDay _jamSelesai;
  String? _errorJam;
  bool _menyimpan = false;

  bool get _modeUbah => widget.course != null;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    _nama = TextEditingController(text: c?.name ?? '');
    _kode = TextEditingController(text: c?.code ?? '');
    _dosen = TextEditingController(text: c?.lecturer ?? '');
    _sks = TextEditingController(text: '${c?.credits ?? 2}');
    _ruang = TextEditingController(text: c?.location ?? '');
    _totalPertemuan = TextEditingController(text: '${c?.totalMeetings ?? 14}');
    _minHadir = TextEditingController(text: '${c?.minAttendancePercent ?? 75}');
    _hari = c?.day ?? DateTime.now().weekday;
    _mode = c?.mode ?? CourseMode.hybrid;
    _jamMulai = _parseJam(c?.startTime ?? '08:00');
    _jamSelesai = _parseJam(c?.endTime ?? '10:00');
  }

  TimeOfDay _parseJam(String hhmm) {
    final bagian = hhmm.split(':');
    return TimeOfDay(
      hour: int.tryParse(bagian.first) ?? 8,
      minute: bagian.length > 1 ? int.tryParse(bagian[1]) ?? 0 : 0,
    );
  }

  String _formatJam(TimeOfDay t) => '${duaDigit(t.hour)}:${duaDigit(t.minute)}';

  @override
  void dispose() {
    _nama.dispose();
    _kode.dispose();
    _dosen.dispose();
    _sks.dispose();
    _ruang.dispose();
    _totalPertemuan.dispose();
    _minHadir.dispose();
    super.dispose();
  }

  Future<void> _pilihJam({required bool mulai}) async {
    final dipilih = await showTimePicker(
      context: context,
      initialTime: mulai ? _jamMulai : _jamSelesai,
      helpText: mulai ? 'Pilih jam mulai' : 'Pilih jam selesai',
    );
    if (dipilih == null) return;
    setState(() {
      if (mulai) {
        _jamMulai = dipilih;
      } else {
        _jamSelesai = dipilih;
      }
      _errorJam = null;
    });
  }

  Future<void> _simpan() async {
    final validForm = _formKey.currentState?.validate() ?? false;
    final menitMulai = _jamMulai.hour * 60 + _jamMulai.minute;
    final menitSelesai = _jamSelesai.hour * 60 + _jamSelesai.minute;
    final jamValid = menitSelesai > menitMulai;
    setState(() {
      _errorJam = jamValid
          ? null
          : 'Jam selesai harus lebih akhir dari jam mulai.';
    });
    if (!validForm || !jamValid) return;

    setState(() => _menyimpan = true);
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final lama = widget.course;

    final course = Course(
      id: lama?.id ?? 'mk-${DateTime.now().microsecondsSinceEpoch}',
      name: _nama.text.trim(),
      code: _kode.text.trim().toUpperCase(),
      lecturer: _dosen.text.trim(),
      credits: int.parse(_sks.text.trim()),
      day: _hari,
      startTime: _formatJam(_jamMulai),
      endTime: _formatJam(_jamSelesai),
      mode: _mode,
      location: _ruang.text.trim(),
      totalMeetings: int.parse(_totalPertemuan.text.trim()),
      minAttendancePercent: int.parse(_minHadir.text.trim()),
      createdAt: lama?.createdAt ?? DateTime.now().toIso8601String(),
    );

    final err = await state.simpanMataKuliah(course, baru: lama == null);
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
        content: Text(lama == null
            ? 'Mata kuliah "${course.name}" ditambahkan.'
            : 'Mata kuliah "${course.name}" diperbarui.'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeUbah ? 'Ubah Mata Kuliah' : 'Tambah Mata Kuliah'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama mata kuliah *',
                hintText: 'Contoh: Pemrograman Bergerak',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              validator: Validators.namaMataKuliah,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _kode,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Kode MK *',
                      hintText: 'IF201',
                    ),
                    validator: Validators.kodeMataKuliah,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 96,
                  child: TextFormField(
                    controller: _sks,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'SKS *',
                    ),
                    validator: (v) => Validators.angkaRentang(
                      v,
                      label: 'SKS',
                      min: 1,
                      max: 6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _dosen,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama dosen (opsional)',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: Validators.namaDosen,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _hari,
              decoration: const InputDecoration(
                labelText: 'Hari kuliah *',
                prefixIcon: Icon(Icons.today_outlined),
              ),
              items: [
                for (var i = 1; i <= 7; i++)
                  DropdownMenuItem(value: i, child: Text(namaHari(i))),
              ],
              onChanged: (v) => setState(() => _hari = v ?? _hari),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _JamField(
                    label: 'Jam mulai *',
                    nilai: _formatJam(_jamMulai),
                    onTap: () => _pilihJam(mulai: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _JamField(
                    label: 'Jam selesai *',
                    nilai: _formatJam(_jamSelesai),
                    onTap: () => _pilihJam(mulai: false),
                  ),
                ),
              ],
            ),
            if (_errorJam != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(
                  _errorJam!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Mode penyelenggaraan',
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
                for (final m in CourseMode.values)
                  ChoiceChip(
                    label: Text(m.label),
                    avatar: Icon(
                      m == CourseMode.tatapMuka
                          ? Icons.meeting_room_outlined
                          : m == CourseMode.online
                              ? Icons.videocam_outlined
                              : Icons.devices_outlined,
                      size: 18,
                    ),
                    selected: _mode == m,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ruang,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Ruang / tautan kelas (opsional)',
                hintText: 'Contoh: Ruang 3.4 / Google Meet',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (v) => (v ?? '').trim().length > 80
                  ? 'Maksimal 80 karakter.'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _totalPertemuan,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Total pertemuan *',
                    ),
                    validator: (v) => Validators.angkaRentang(
                      v,
                      label: 'Total pertemuan',
                      min: 1,
                      max: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _minHadir,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Target hadir (%) *',
                    ),
                    validator: (v) => Validators.angkaRentang(
                      v,
                      label: 'Target kehadiran',
                      min: 50,
                      max: 100,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Target kehadiran digunakan untuk menghitung sisa toleransi tidak hadir. '
              'Contoh: 14 pertemuan dengan target 75% berarti maksimal 3 pertemuan tidak hadir.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan Mata Kuliah'),
            ),
          ],
        ),
      ),
    );
  }
}

class _JamField extends StatelessWidget {
  final String label;
  final String nilai;
  final VoidCallback onTap;

  const _JamField({
    required this.label,
    required this.nilai,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.schedule_outlined),
        ),
        child: Text(nilai),
      ),
    );
  }
}
