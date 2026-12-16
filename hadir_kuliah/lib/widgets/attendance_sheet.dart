import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/attendance_record.dart';
import '../models/course.dart';
import '../state/app_state.dart';
import 'common_widgets.dart';

/// Menampilkan lembar bawah untuk mencatat atau mengubah kehadiran.
Future<void> tampilkanLembarKehadiran(
  BuildContext context,
  Course course, {
  DateTime? tanggalAwal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LembarKehadiran(course: course, tanggalAwal: tanggalAwal),
  );
}

class _LembarKehadiran extends StatefulWidget {
  final Course course;
  final DateTime? tanggalAwal;

  const _LembarKehadiran({required this.course, this.tanggalAwal});

  @override
  State<_LembarKehadiran> createState() => _LembarKehadiranState();
}

class _LembarKehadiranState extends State<_LembarKehadiran> {
  late DateTime _tanggal;
  late AttendanceStatus _status;
  late TextEditingController _catatan;
  bool _sudahAda = false;
  bool _menyimpan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tanggal = widget.tanggalAwal ?? DateTime.now();
    _catatan = TextEditingController();
    _muatCatatanLama();
  }

  void _muatCatatanLama() {
    final lama = context
        .read<AppState>()
        .kehadiranPada(widget.course.id, _tanggal);
    _sudahAda = lama != null;
    if (lama != null) {
      _status = lama.status;
      _catatan.text = lama.note;
    } else {
      // Default: hadir sesuai mode kuliah (online -> hadir online).
      _status = widget.course.mode == CourseMode.online
          ? AttendanceStatus.hadirOnline
          : AttendanceStatus.hadirOffline;
      _catatan.clear();
    }
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal pertemuan',
    );
    if (dipilih == null) return;
    setState(() {
      _tanggal = dipilih;
      _error = null;
      _muatCatatanLama();
    });
  }

  Future<void> _simpan() async {
    final catatan = _catatan.text.trim();
    if (catatan.length > 160) {
      setState(() => _error = 'Catatan maksimal 160 karakter.');
      return;
    }
    setState(() {
      _menyimpan = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final err = await state.catatKehadiran(
      courseId: widget.course.id,
      tanggal: _tanggal,
      status: _status,
      note: catatan,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _menyimpan = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(_sudahAda
            ? 'Catatan kehadiran diperbarui.'
            : 'Kehadiran tersimpan di perangkat.'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final course = widget.course;

    return Padding(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _sudahAda ? 'Ubah Kehadiran' : 'Catat Kehadiran',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              '${course.code} • ${course.name}',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),

            // Tanggal pertemuan
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pilihTanggal,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal pertemuan',
                  prefixIcon: Icon(Icons.event_outlined),
                  suffixIcon: Icon(Icons.edit_calendar_outlined),
                ),
                child: Text(tanggalPanjang(_tanggal)),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Status kehadiran',
              style: theme.textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AttendanceStatus.values.map((s) {
                final aktif = s == _status;
                final warna = warnaStatusKehadiran(s);
                return ChoiceChip(
                  avatar: Icon(
                    ikonStatusKehadiran(s),
                    size: 18,
                    color: aktif ? Colors.white : warna,
                  ),
                  label: Text(s.label),
                  selected: aktif,
                  showCheckmark: false,
                  selectedColor: warna,
                  labelStyle: TextStyle(
                    color: aktif ? Colors.white : scheme.onSurface,
                    fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (_) => setState(() => _status = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _catatan,
              maxLines: 2,
              maxLength: 160,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Contoh: kelas hybrid via Zoom',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),

            if (_sudahAda)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InfoBox(
                  icon: Icons.info_outline,
                  text:
                      'Catatan untuk tanggal ini sudah ada. Menyimpan akan memperbarui catatan tersebut (tidak membuat duplikat).',
                ),
              ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InfoBox(
                  icon: Icons.error_outline,
                  text: _error!,
                  warna: scheme.error,
                ),
              ),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _menyimpan ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _menyimpan ? null : _simpan,
                    icon: _menyimpan
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_menyimpan
                        ? 'Menyimpan...'
                        : (_sudahAda ? 'Perbarui' : 'Simpan')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
