import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../data/repositories/ai_history_repository.dart';
import '../models/ai_provider.dart';
import '../models/study_plan.dart';
import '../models/task_item.dart';
import '../state/app_state.dart';
import '../services/ai_guardrails.dart';
import '../widgets/common_widgets.dart';

/// Tab Asisten AI: membuat rencana belajar dari tugas terpilih.
///
/// Alur UX:
/// 1. Pengguna memberi persetujuan (consent) sebelum data anonim dikirim.
/// 2. Pengguna memilih tugas & waktu belajar yang tersedia.
/// 3. Pengguna dapat melihat pratinjau data yang akan dikirim + prompt sistem.
/// 4. Rencana ditampilkan lengkap dengan sumber, tips, dan peringatan.
/// 5. Bila jaringan/API gagal, tersedia fallback "Rencana Simulasi".
class AiPlannerScreen extends StatefulWidget {
  final VoidCallback onBukaPengaturan;
  const AiPlannerScreen({super.key, required this.onBukaPengaturan});

  @override
  State<AiPlannerScreen> createState() => _AiPlannerScreenState();
}

class _AiPlannerScreenState extends State<AiPlannerScreen> {
  final Set<String> _dipilih = {};
  double _menit = 120;

  Future<void> _buat({bool paksaSimulasi = false}) async {
    final state = context.read<AppState>();
    final tugas = state.tugasBelumSelesai
        .where((t) => _dipilih.contains(t.id))
        .toList();
    if (tugas.isEmpty) {
      tampilkanPesan(context, 'Pilih minimal satu tugas terlebih dahulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    await state.buatRencanaBelajar(
      tugasPilihan: tugas,
      menitTersedia: _menit.round(),
      paksaSimulasi: paksaSimulasi,
    );
  }

  Future<void> _salinRencana(StudyPlan plan) async {
    final sb = StringBuffer()
      ..writeln('Rencana Belajar - HadirKuliah '
          '(${labelSumberLengkap(plan.source, plan.providerName, plan.modelName)})')
      ..writeln(plan.summary)
      ..writeln();
    for (var i = 0; i < plan.items.length; i++) {
      final it = plan.items[i];
      sb.writeln('${i + 1}. ${it.title} - ${formatMenit(it.minutes)} '
          '(${it.reason})');
    }
    if (plan.tips.isNotEmpty) {
      sb.writeln();
      sb.writeln('Tips:');
      for (final t in plan.tips) {
        sb.writeln('- $t');
      }
    }
    sb.writeln();
    sb.writeln('Catatan: ${plan.warning}');
    await Clipboard.setData(ClipboardData(text: sb.toString()));
    if (!mounted) return;
    tampilkanPesan(context, 'Rencana disalin ke papan klip.');
  }

  void _tampilkanDetailRiwayat(AiHistoryEntry h) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Rencana Tersimpan',
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '${tanggalJam(h.createdAt)} • '
                '${labelSumberLengkap(h.source, h.plan.providerName, h.plan.modelName)}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              _IsiRencana(plan: h.plan),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final tugasAktif = state.tugasBelumSelesai;
    final idAktif = tugasAktif.map((t) => t.id).toSet();
    _dipilih.removeWhere((id) => !idAktif.contains(id));
    final tugasTerpilih =
        tugasAktif.where((t) => _dipilih.contains(t.id)).toList();

    final pakaiAi = state.aiConsent &&
        state.aiTerkonfigurasi &&
        !state.modeOfflineSimulasi;
    // Nama penyedia untuk teks: "Gemini", "DeepSeek", "OpenAI", atau
    // "layanan AI" bila Base URL kustom tidak dikenali.
    final penyedia = state.namaPenyediaAiAktif;
    final penyediaTampil = penyedia == 'AI' ? state.aiProvider.label : penyedia;
    final tujuanAi = penyedia == 'AI' ? 'layanan AI' : penyedia;
    final labelTombolAi = penyedia == 'AI' ? 'AI' : penyedia;

    // Pratinjau payload yang benar-benar akan dikirim (hasil anonimisasi).
    String? pratinjau;
    String? pratinjauError;
    var redaksi = 0;
    List<String> kategori = const [];
    if (tugasTerpilih.isNotEmpty) {
      try {
        final prep = siapkanPermintaanAi(
          tasks: tugasTerpilih,
          courses: state.courses,
          availableMinutes: _menit.round(),
        );
        pratinjau = prep.payloadPretty;
        redaksi = prep.redactions;
        kategori = prep.redactionCategories;
      } on GuardrailBlockedException catch (e) {
        pratinjauError = e.message;
      } catch (e) {
        pratinjauError = 'Gagal menyiapkan pratinjau: $e';
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Asisten AI')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // ---------- Kartu pengantar ----------
          Container(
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
                  'Susun prioritas dan alokasi waktu belajar dari tugas-tugas Anda. '
                  'AI hanya menerima data tugas yang sudah dianonimkan, tanpa nama, NIM, email, atau data pribadi lain.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------- Persetujuan & status kunci ----------
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.privacy_tip_outlined,
                      color: scheme.primary),
                  title: Text(
                    'Izinkan pengiriman data tugas anonim ke $tujuanAi',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Data yang dikirim hanya: judul tugas yang sudah disamarkan, kode mata kuliah, sisa hari, estimasi menit, dan prioritas. '
                    'Tanpa persetujuan ini, aplikasi memakai mode simulasi lokal.',
                    style: TextStyle(fontSize: 12, height: 1.35),
                  ),
                  value: state.aiConsent,
                  onChanged: (v) => state.aturAiConsent(v),
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: Icon(
                    state.aiTerkonfigurasi
                        ? Icons.key_outlined
                        : Icons.key_off_outlined,
                    color: state.aiTerkonfigurasi
                        ? const Color(0xFF15803D)
                        : scheme.onSurfaceVariant,
                  ),
                  title: Text(
                    state.aiTerkonfigurasi
                        ? 'Kunci API ${penyedia == 'AI' ? state.aiProvider.label : penyedia} '
                            '${state.aiKeyFromEnv ? "dari konfigurasi build" : "tersimpan di perangkat"}'
                        : 'Kunci API ${penyedia == 'AI' ? state.aiProvider.label : penyedia} belum diatur',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    pakaiAi
                        ? 'Mode aktif: ${state.aiProvider.label} (${state.aiModel})'
                        : 'Mode aktif: Simulasi lokal (tidak mengirim data ke internet)',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: pakaiAi
                          ? const Color(0xFF15803D)
                          : const Color(0xFFB45309),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: widget.onBukaPengaturan,
                    child: const Text('Atur'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------- Langkah 1: pilih tugas ----------
          _KartuLangkah(
            nomor: '1',
            judul: 'Pilih tugas (${_dipilih.length} dipilih)',
            aksi: tugasAktif.isEmpty
                ? null
                : Wrap(
                    spacing: 4,
                    children: [
                      TextButton(
                        onPressed: () => setState(() {
                          _dipilih
                            ..clear()
                            ..addAll(idAktif);
                        }),
                        child: const Text('Pilih semua',
                            style: TextStyle(fontSize: 12.5)),
                      ),
                      TextButton(
                        onPressed: () => setState(_dipilih.clear),
                        child: const Text('Kosongkan',
                            style: TextStyle(fontSize: 12.5)),
                      ),
                    ],
                  ),
            child: tugasAktif.isEmpty
                ? const Text(
                    'Belum ada tugas aktif. Tambahkan tugas terlebih dahulu di tab Tugas.',
                    style: TextStyle(fontSize: 13),
                  )
                : Column(
                    children: [
                      for (final t in tugasAktif)
                        _PilihanTugas(
                          task: t,
                          kodeMk: state.courseById(t.courseId)?.code ?? 'Umum',
                          terpilih: _dipilih.contains(t.id),
                          onChanged: (v) => setState(() {
                            if (v) {
                              _dipilih.add(t.id);
                            } else {
                              _dipilih.remove(t.id);
                            }
                          }),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),

          // ---------- Langkah 2: waktu tersedia ----------
          _KartuLangkah(
            nomor: '2',
            judul: 'Waktu belajar tersedia',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMenit(_menit.round()),
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          'untuk sesi belajar ini',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _menit,
                  min: 30,
                  max: 300,
                  divisions: 18,
                  label: formatMenit(_menit.round()),
                  onChanged: (v) => setState(() => _menit = v),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('30 menit',
                        style: TextStyle(
                            fontSize: 11, color: scheme.onSurfaceVariant)),
                    Text('5 jam',
                        style: TextStyle(
                            fontSize: 11, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------- Transparansi: pratinjau payload & prompt ----------
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: const Icon(Icons.data_object),
                    title: const Text(
                      'Lihat data yang dikirim ke AI',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      tugasTerpilih.isEmpty
                          ? 'Pilih tugas untuk melihat pratinjau'
                          : pratinjauError != null
                              ? 'Input diblokir guardrail, lihat detail'
                              : '${tugasTerpilih.length} tugas • $redaksi data disamarkan'
                                  '${kategori.isEmpty ? '' : ' (${kategori.map(AiSanitizer.labelKategori).join(', ')})'}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    children: [
                      if (pratinjauError != null)
                        InfoBox(
                          icon: Icons.block_outlined,
                          text: pratinjauError,
                          warna: scheme.error,
                        )
                      else if (pratinjau != null) ...[
                        _KotakKode(pratinjau, maxHeight: 240),
                        const SizedBox(height: 8),
                        const Text(
                          '• ID tugas asli diganti T1, T2, ...\n'
                          '• Email, nomor telepon, NIM/NIK, dan tautan disamarkan otomatis.\n'
                          '• Nama, kredensial, dan pengaturan pribadi tidak pernah disertakan.',
                          style: TextStyle(fontSize: 11.5, height: 1.4),
                        ),
                      ] else
                        const Text(
                          'Pilih minimal satu tugas untuk melihat pratinjau data.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: const Icon(Icons.policy_outlined),
                    title: const Text(
                      'Lihat prompt sistem & aturan guardrail',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Instruksi tetap yang membatasi perilaku AI',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    children: [
                      _KotakKode(kAiSystemPrompt, maxHeight: 280),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---------- Tombol aksi ----------
          FilledButton.icon(
            onPressed: (_dipilih.isEmpty || state.aiLoading)
                ? null
                : () => _buat(),
            icon: state.aiLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(
              state.aiLoading
                  ? 'Menyusun rencana...'
                  : pakaiAi
                      ? 'Buat Rencana dengan $labelTombolAi'
                      : 'Buat Rencana (Mode Simulasi)',
            ),
          ),
          if (pakaiAi) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: (_dipilih.isEmpty || state.aiLoading)
                  ? null
                  : () => _buat(paksaSimulasi: true),
              icon: const Icon(Icons.offline_bolt_outlined),
              label: const Text('Buat Rencana Tanpa Internet (Simulasi)'),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            pakaiAi
                ? 'Dengan menekan tombol di atas, data tugas anonim pada pratinjau akan dikirim ke layanan $penyediaTampil (${state.aiModel}).'
                : 'Mode simulasi berjalan sepenuhnya di perangkat Anda tanpa koneksi internet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),

          // ---------- Area hasil ----------
          if (state.aiLoading)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(),
                    SizedBox(height: 10),
                    Text('Asisten AI sedang menyusun rencana belajar...',
                        style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ),
          if (state.aiError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _KartuErrorAi(
                pesan: state.aiError!,
                bisaSimulasi: state.aiBisaSimulasi,
                onSimulasi: () => _buat(paksaSimulasi: true),
                onCobaLagi: () => _buat(),
              ),
            ),
          if (state.aiPlan != null)
            _KartuRencana(
              plan: state.aiPlan!,
              notice: state.aiNotice,
              onSalin: () => _salinRencana(state.aiPlan!),
              onBersihkan: () {
                context.read<AppState>().bersihkanHasilAi();
              },
            ),
          const SizedBox(height: 16),

          // ---------- Riwayat ----------
          SectionHeader(
            'Riwayat Rencana',
            actionLabel: state.aiHistory.isEmpty ? null : 'Hapus',
            onAction: () async {
              final yakin = await konfirmasi(
                context,
                judul: 'Hapus riwayat rencana AI?',
                pesan:
                    'Semua rencana yang tersimpan di perangkat akan dihapus.',
                labelYa: 'Hapus',
                bahaya: true,
              );
              if (!yakin || !context.mounted) return;
              await context.read<AppState>().hapusRiwayatAi();
            },
          ),
          if (state.aiHistory.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Belum ada riwayat. Rencana yang Anda buat akan tersimpan di perangkat (maksimal 5 terakhir).',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
            )
          else
            for (final h in state.aiHistory)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(
                      h.source != PlanSource.simulation
                          ? Icons.auto_awesome
                          : Icons.memory,
                      color: h.source != PlanSource.simulation
                          ? const Color(0xFF7C3AED)
                          : const Color(0xFF0F766E),
                    ),
                    title: Text(
                      h.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${tanggalJam(h.createdAt)} • '
                      '${labelSumberLengkap(h.source, h.plan.providerName, h.plan.modelName)}\n'
                      '${h.taskCount} tugas • ${h.redactionCount} data disamarkan',
                      style: const TextStyle(fontSize: 11.5, height: 1.35),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _tampilkanDetailRiwayat(h),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _KartuLangkah extends StatelessWidget {
  final String nomor;
  final String judul;
  final Widget? aksi;
  final Widget child;

  const _KartuLangkah({
    required this.nomor,
    required this.judul,
    this.aksi,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: scheme.primary,
                  child: Text(
                    nomor,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                ?aksi,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _PilihanTugas extends StatelessWidget {
  final TaskItem task;
  final String kodeMk;
  final bool terpilih;
  final ValueChanged<bool> onChanged;

  const _PilihanTugas({
    required this.task,
    required this.kodeMk,
    required this.terpilih,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final terlambat = task.terlambat();
    return CheckboxListTile(
      value: terpilih,
      onChanged: (v) => onChanged(v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: VisualDensity.compact,
      title: Text(
        task.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '$kodeMk • ${hitungMundur(task.deadline)} • ~${formatMenit(task.estimatedMinutes)} • ${task.priority.label}',
        style: TextStyle(
          fontSize: 11.5,
          color: terlambat ? scheme.error : scheme.onSurfaceVariant,
          fontWeight: terlambat ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _KotakKode extends StatelessWidget {
  final String teks;
  final double maxHeight;
  const _KotakKode(this.teks, {this.maxHeight = 240});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectableText(
            teks,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              height: 1.45,
              color: Color(0xFFE2E8F0),
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuErrorAi extends StatelessWidget {
  final String pesan;
  final bool bisaSimulasi;
  final VoidCallback onSimulasi;
  final VoidCallback onCobaLagi;

  const _KartuErrorAi({
    required this.pesan,
    required this.bisaSimulasi,
    required this.onSimulasi,
    required this.onCobaLagi,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.error.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: scheme.error, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gagal membuat rencana dengan AI',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(pesan, style: const TextStyle(fontSize: 13, height: 1.4)),
            if (bisaSimulasi) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: onSimulasi,
                    icon: const Icon(Icons.offline_bolt_outlined, size: 18),
                    label: const Text('Pakai Rencana Simulasi'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onCobaLagi,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KartuRencana extends StatelessWidget {
  final StudyPlan plan;
  final String? notice;
  final VoidCallback onSalin;
  final VoidCallback onBersihkan;

  const _KartuRencana({
    required this.plan,
    required this.notice,
    required this.onSalin,
    required this.onBersihkan,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InfoBox(icon: Icons.info_outline, text: notice!),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeaderSumber(plan: plan),
                const SizedBox(height: 12),
                _IsiRencana(plan: plan),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: onSalin,
                      icon: const Icon(Icons.copy_outlined, size: 16),
                      label: const Text('Salin rencana'),
                    ),
                    TextButton(
                      onPressed: onBersihkan,
                      child: const Text('Bersihkan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderSumber extends StatelessWidget {
  final StudyPlan plan;
  const _HeaderSumber({required this.plan});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pakaiAi = plan.source != PlanSource.simulation;
    final warna = pakaiAi ? const Color(0xFF7C3AED) : const Color(0xFF0F766E);
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(pakaiAi ? Icons.auto_awesome : Icons.memory,
                    size: 15, color: warna),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    labelSumberAi(plan.source, plan.providerName),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: warna,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Dibuat ${jam(plan.createdAt)}',
          style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Isi rencana: ringkasan, alokasi, penyesuaian guardrail, tips, peringatan.
class _IsiRencana extends StatelessWidget {
  final StudyPlan plan;
  const _IsiRencana({required this.plan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final persenWaktu = plan.availableMinutes == 0
        ? 0.0
        : (plan.totalMinutes / plan.availableMinutes).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          plan.summary,
          style: const TextStyle(
              fontSize: 14, height: 1.4, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Alokasi Waktu',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${plan.totalMinutes} / ${plan.availableMinutes} menit',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: persenWaktu,
            minHeight: 6,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 6),
        for (final item in plan.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    item.taskId,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.reason,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatMenit(item.minutes),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        if (plan.adjustments.isNotEmpty)
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: Text(
                'Penyesuaian guardrail (${plan.adjustments.length})',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              children: [
                for (final a in plan.adjustments)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.tune, size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text(a, style: const TextStyle(fontSize: 12))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (plan.tips.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Tips',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          for (final tip in plan.tips)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline,
                      size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 8),
                  Expanded(
                    child:
                        Text(tip, style: const TextStyle(fontSize: 12.5, height: 1.3)),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFDBA74)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 18, color: Color(0xFFC2410C)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.warning,
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'HadirKuliah tidak mengirim nama, NIM, email, nomor telepon, atau kredensial ke layanan AI.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        color: Color(0xFF9A3412),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
