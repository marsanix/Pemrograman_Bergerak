import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/validators.dart';
import '../models/ai_provider.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';

/// Pilihan cepat Base URL dan model untuk penyedia OpenAI-compatible populer.
class _PresetAi {
  final String nama;
  final String baseUrl;
  final String model;
  const _PresetAi(this.nama, this.baseUrl, this.model);
}

const List<_PresetAi> _presetOpenAi = [
  _PresetAi('DeepSeek', 'https://api.deepseek.com', 'deepseek-chat'),
  _PresetAi('OpenAI', 'https://api.openai.com/v1', 'gpt-4o-mini'),
];

/// Tab Pengaturan: simulasi offline, AI, Supabase, data & privasi, sumber data.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _keyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _aiBaseUrlCtrl = TextEditingController();
  final _supaUrlCtrl = TextEditingController();
  final _supaAnonCtrl = TextEditingController();
  bool _tampilKey = false;
  bool _tampilAnon = false;
  bool _diisiAwal = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_diisiAwal) {
      final state = context.read<AppState>();
      _modelCtrl.text = state.aiModel;
      _aiBaseUrlCtrl.text = state.openaiBaseUrl;
      _supaUrlCtrl.text = state.supabaseUrl;
      _supaAnonCtrl.text = state.supabaseAnonKey;
      _diisiAwal = true;
    }
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _modelCtrl.dispose();
    _aiBaseUrlCtrl.dispose();
    _supaUrlCtrl.dispose();
    _supaAnonCtrl.dispose();
    super.dispose();
  }

  /// Mengisi ulang kolom sesuai provider yang sedang aktif.
  void _muatKolomAi(AppState state) {
    _modelCtrl.text = state.aiModel;
    _aiBaseUrlCtrl.text = state.openaiBaseUrl;
    _keyCtrl.clear();
  }

  Future<void> _pilihProvider(AiProvider provider) async {
    final state = context.read<AppState>();
    if (state.aiProvider == provider) return;
    await state.aturAiProvider(provider);
    if (!mounted) return;
    setState(() => _muatKolomAi(state));
  }

  void _pakaiPreset(_PresetAi preset) {
    setState(() {
      _aiBaseUrlCtrl.text = preset.baseUrl;
      _modelCtrl.text = preset.model;
    });
  }

  Future<void> _simpanAi() async {
    final state = context.read<AppState>();
    final model = _modelCtrl.text.trim();
    final provider = state.aiProvider;

    if (model.isEmpty) {
      tampilkanPesan(
        context,
        provider.isGemini
            ? 'Nama model tidak boleh kosong. Contoh: gemini-2.5-flash'
            : 'Nama model tidak boleh kosong. Contoh: deepseek-chat atau gpt-4o-mini',
        error: true,
      );
      return;
    }

    final key = _keyCtrl.text.trim();
    if (provider.isGemini) {
      await state.aturGeminiModel(model);
      if (key.isNotEmpty) {
        await state.aturGeminiKey(key);
        _keyCtrl.clear();
      }
    } else {
      final base = _aiBaseUrlCtrl.text.trim();
      final errUrl = Validators.baseUrlAi(base);
      if (errUrl != null) {
        tampilkanPesan(context, errUrl, error: true);
        return;
      }
      await state.aturOpenaiBaseUrl(base);
      await state.aturOpenaiModel(model);
      if (key.isNotEmpty) {
        await state.aturOpenaiKey(key);
        _keyCtrl.clear();
      }
    }
    if (!mounted) return;
    setState(() {});
    tampilkanPesan(
      context,
      key.isNotEmpty
          ? 'Pengaturan AI disimpan. Kunci API tersimpan lokal di perangkat.'
          : 'Pengaturan AI disimpan.',
    );
  }

  Future<void> _hapusKunci() async {
    final state = context.read<AppState>();
    final nama = state.namaPenyediaAiAktif;
    if (state.aiProvider.isGemini) {
      await state.aturGeminiKey('');
    } else {
      await state.aturOpenaiKey('');
    }
    _keyCtrl.clear();
    if (!mounted) return;
    setState(() {});
    tampilkanPesan(context, 'Kunci API $nama dihapus dari perangkat.');
  }

  Future<void> _simpanSupabase() async {
    final inputUrl = _supaUrlCtrl.text.trim();
    // Tautan dashboard (supabase.com/dashboard/project/<id>) diubah otomatis
    // menjadi Project URL API (https://<id>.supabase.co).
    final url = normalkanSupabaseUrl(inputUrl);
    final anon = _supaAnonCtrl.text.trim();
    final errUrl = Validators.urlSupabase(inputUrl);
    if (errUrl != null) {
      tampilkanPesan(context, errUrl, error: true);
      return;
    }
    if (url.isNotEmpty && anon.isEmpty) {
      tampilkanPesan(
          context, 'Kunci anon Supabase wajib diisi bila URL diisi.', error: true);
      return;
    }
    final state = context.read<AppState>();
    await state.aturSupabaseConfig(url, anon);
    if (!mounted) return;
    _supaUrlCtrl.text = state.supabaseUrl;
    setState(() {});
    final diubah =
        inputUrl.isNotEmpty && url != inputUrl.replaceAll(RegExp(r'/+$'), '');
    tampilkanPesan(
      context,
      diubah
          ? 'Tautan dashboard diubah otomatis menjadi Project URL: $url. Konfigurasi Supabase disimpan.'
          : 'Konfigurasi Supabase disimpan.',
    );
  }

  Future<void> _hapusSemuaData() async {
    final yakin = await konfirmasi(
      context,
      judul: 'Hapus semua data?',
      pesan:
          'Seluruh mata kuliah, catatan kehadiran, tugas, riwayat AI, cache cuaca, '
          'serta pengaturan (termasuk kunci API) akan dihapus permanen dari perangkat ini. '
          'Tindakan ini tidak dapat dibatalkan.',
      labelYa: 'Hapus Semua',
      bahaya: true,
    );
    if (!yakin || !mounted) return;
    final state = context.read<AppState>();
    final err = await state.hapusSemuaData();
    if (!mounted) return;
    _supaUrlCtrl.clear();
    _supaAnonCtrl.clear();
    _muatKolomAi(state);
    setState(() {});
    tampilkanPesan(context, err ?? 'Semua data lokal telah dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // ---------- Preferensi ----------
          _Bagian(
            judul: 'Preferensi & Pengujian Offline',
            icon: Icons.tune_outlined,
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.cloud_off_outlined),
                title: const Text('Mode simulasi offline',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text(
                  'Paksa fitur jaringan (cuaca, AI, sinkronisasi) gagal dengan aman '
                  'untuk menguji perilaku offline-first. Data lokal tetap berjalan normal.',
                  style: TextStyle(fontSize: 12, height: 1.35),
                ),
                value: state.modeOfflineSimulasi,
                onChanged: (v) => state.aturModeOfflineSimulasi(v),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- AI ----------
          _Bagian(
            judul: 'Asisten AI (Gemini / OpenAI-compatible)',
            icon: Icons.auto_awesome_outlined,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Provider AI',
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
                        for (final p in AiProvider.values)
                          ChoiceChip(
                            label: Text(p.label),
                            avatar: Icon(
                              p.isGemini ? Icons.auto_awesome : Icons.hub_outlined,
                              size: 18,
                            ),
                            selected: state.aiProvider == p,
                            onSelected: (_) => _pilihProvider(p),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.aiProvider.isGemini
                          ? 'Google Gemini memakai kunci API dari Google AI Studio.'
                          : 'Gaya OpenAI Chat Completions. Cocok untuk DeepSeek resmi, OpenAI, OpenRouter, Groq, atau model lokal (Ollama/LM Studio). Pilih preset lalu isi kunci API, atau isi Base URL sendiri.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (!state.aiProvider.isGemini) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Preset:',
                          style: TextStyle(
                              fontSize: 12, color: scheme.onSurfaceVariant)),
                      for (final preset in _presetOpenAi)
                        ActionChip(
                          label: Text(preset.nama),
                          onPressed: () => _pakaiPreset(preset),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: TextField(
                    controller: _aiBaseUrlCtrl,
                    autocorrect: false,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Base URL API',
                      hintText: 'https://api.deepseek.com',
                      prefixIcon: Icon(Icons.link_outlined),
                      helperText:
                          'DeepSeek: https://api.deepseek.com, OpenAI: https://api.openai.com/v1',
                    ),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                child: TextField(
                  controller: _keyCtrl,
                  obscureText: !_tampilKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: state.aiProvider.isGemini
                        ? 'Kunci API Gemini'
                        : 'Kunci API (${state.namaPenyediaAiAktif})',
                    hintText: state.aiTerkonfigurasi
                        ? 'Kunci sudah tersimpan. Isi hanya bila ingin mengganti.'
                        : (state.aiProvider.isGemini
                            ? 'Contoh: AIza...'
                            : 'Contoh: sk-... (kunci DeepSeek/OpenAI)'),
                    prefixIcon: const Icon(Icons.key_outlined),
                    suffixIcon: IconButton(
                      tooltip: _tampilKey ? 'Sembunyikan' : 'Tampilkan',
                      onPressed: () => setState(() => _tampilKey = !_tampilKey),
                      icon: Icon(_tampilKey
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                child: TextField(
                  controller: _modelCtrl,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText:
                        state.aiProvider.isGemini ? 'Model AI' : 'Nama model',
                    hintText:
                        state.aiProvider.isGemini ? 'gemini-2.5-flash' : 'deepseek-chat',
                    prefixIcon: const Icon(Icons.smart_toy_outlined),
                    helperText: state.aiProvider.isGemini
                        ? 'Contoh: gemini-2.5-flash'
                        : 'Contoh: deepseek-chat, deepseek-reasoner, gpt-4o-mini',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _simpanAi,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Simpan Pengaturan AI'),
                    ),
                    if (state.aiTerkonfigurasi && !state.aiKeyFromEnv)
                      OutlinedButton.icon(
                        onPressed: _hapusKunci,
                        icon: const Icon(Icons.key_off_outlined, size: 18),
                        label: const Text('Hapus Kunci'),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Persetujuan pengiriman data anonim ke AI',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  'Hanya data tugas yang sudah disamarkan yang dikirim ke penyedia yang dipilih '
                  '(${state.aiProvider.label}). Tanpa persetujuan ini, Asisten AI memakai mode simulasi lokal.',
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
                value: state.aiConsent,
                onChanged: (v) => state.aturAiConsent(v),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: InfoBox(
                  icon: Icons.info_outline,
                  text: 'Status: provider ${state.aiProvider.label} dengan model ${state.aiModel}'
                      '${state.aiProvider.isGemini ? '' : ' (Base URL ${state.openaiBaseUrl})'}. '
                      '${state.aiTerkonfigurasi ? (state.aiKeyFromEnv ? "Kunci berasal dari konfigurasi build (--dart-define)." : "Kunci tersimpan lokal di perangkat ini.") : "Kunci belum diatur, sehingga fitur AI berjalan dalam mode simulasi."}\n'
                      'Untuk produksi, simpan kunci di server perantara (mis. Supabase Edge Function) agar tidak terekspos di aplikasi. '
                      'Di browser, sebagian penyedia dapat menolak permintaan lintas domain (CORS); bila itu terjadi, gunakan build Android atau server perantara.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- Supabase ----------
          _Bagian(
            judul: 'Sinkronisasi Cloud (Supabase, opsional)',
            icon: Icons.cloud_upload_outlined,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: TextField(
                  controller: _supaUrlCtrl,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Project URL',
                    hintText: 'https://xxxx.supabase.co',
                    prefixIcon: Icon(Icons.link_outlined),
                    helperText:
                        'Salin dari tombol Connect di dashboard Supabase, bukan tautan supabase.com/dashboard/...',
                    helperMaxLines: 2,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: TextField(
                  controller: _supaAnonCtrl,
                  obscureText: !_tampilAnon,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Anon / publishable key',
                    prefixIcon: const Icon(Icons.vpn_key_outlined),
                    suffixIcon: IconButton(
                      tooltip: _tampilAnon ? 'Sembunyikan' : 'Tampilkan',
                      onPressed: () =>
                          setState(() => _tampilAnon = !_tampilAnon),
                      icon: Icon(_tampilAnon
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Text(
                  state.deviceId.isEmpty
                      ? 'ID perangkat anonim: memuat...'
                      : 'ID perangkat anonim: ${state.deviceId}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                child: Text(
                  'ID ini acak dan bukan data pribadi; dipakai untuk memisahkan data antar perangkat di Supabase (kebijakan RLS).\n'
                  'Terakhir sinkron: ${state.lastSyncTime == null ? "belum pernah" : tanggalJam(state.lastSyncTime!)}\n'
                  'Catatan lokal belum tersinkron: ${state.jumlahBelumSinkron}',
                  style: TextStyle(
                      fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
                ),
              ),
              if (state.syncError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: InfoBox(
                    icon: Icons.error_outline,
                    text: state.syncError!,
                    warna: scheme.error,
                  ),
                ),
              if (state.syncMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: InfoBox(
                    icon: Icons.check_circle_outline,
                    text: state.syncMessage!,
                    warna: const Color(0xFF15803D),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _simpanSupabase,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Simpan Konfigurasi'),
                    ),
                    FilledButton.icon(
                      onPressed: (state.syncing || !state.supabaseTerkonfigurasi)
                          ? null
                          : () async {
                              final err =
                                  await context.read<AppState>().sinkronkanSekarang();
                              if (err == null && context.mounted) {
                                tampilkanPesan(context, 'Sinkronisasi berhasil.');
                              }
                            },
                      icon: state.syncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined, size: 18),
                      label: Text(state.syncing
                          ? 'Menyinkronkan...'
                          : 'Sinkronkan Sekarang'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Text(
                  'Persiapan: buat proyek gratis di supabase.com, jalankan skrip '
                  'docs/supabase-schema.sql di SQL Editor, lalu salin Project URL dari tombol Connect '
                  '(bentuknya https://<id-proyek>.supabase.co, bukan tautan dashboard) dan anon key ke sini.',
                  style: TextStyle(
                      fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- Data & privasi ----------
          _Bagian(
            judul: 'Data & Privasi',
            icon: Icons.shield_outlined,
            children: [
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Ekspor data (JSON)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text(
                  'Salin seluruh data lokal ke papan klip (tanpa kunci API & pengaturan).',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  final json = context.read<AppState>().buatEksporJson();
                  await Clipboard.setData(ClipboardData(text: json));
                  if (!context.mounted) return;
                  tampilkanPesan(
                    context,
                    'Data JSON (${json.length} karakter) disalin ke papan klip.',
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restart_alt_outlined),
                title: const Text('Muat ulang data contoh (dummy)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text(
                  'Ganti seluruh data dengan data contoh fiktif untuk demo.',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  final yakin = await konfirmasi(
                    context,
                    judul: 'Muat ulang data contoh?',
                    pesan:
                        'Data mata kuliah, kehadiran, dan tugas saat ini akan diganti dengan data contoh (dummy).',
                    labelYa: 'Muat Ulang',
                  );
                  if (!yakin || !context.mounted) return;
                  final err =
                      await context.read<AppState>().muatUlangDataContoh();
                  if (!context.mounted) return;
                  tampilkanPesan(context, err ?? 'Data contoh berhasil dimuat.');
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: scheme.error),
                title: Text('Hapus semua data',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.error)),
                subtitle: const Text(
                  'Hapus data lokal dan seluruh pengaturan dari perangkat ini.',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: _hapusSemuaData,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: InfoBox(
                  icon: Icons.lock_outline,
                  text: 'Semua data kehadiran dan tugas tersimpan di perangkat Anda '
                      '(SQLite lokal). Tidak ada akun, login, iklan, atau pelacakan. '
                      'Koneksi internet hanya dipakai untuk cuaca, Asisten AI (dengan izin Anda), dan sinkronisasi opsional.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- Tentang ----------
          _Bagian(
            judul: 'Tentang & Sumber Data',
            icon: Icons.info_outline,
            children: const [
              ListTile(
                dense: true,
                leading: Icon(Icons.wb_cloudy_outlined),
                title: Text('Cuaca: Open-Meteo',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  'https://open-meteo.com (API cuaca terbuka tanpa kunci, data berlisensi CC BY 4.0).',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              ListTile(
                dense: true,
                leading: Icon(Icons.auto_awesome_outlined),
                title: Text('AI Generatif: Gemini atau OpenAI-compatible',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  'Google Gemini (https://ai.google.dev), DeepSeek (https://api-docs.deepseek.com), dan penyedia OpenAI-compatible lain (OpenAI, OpenRouter, model lokal). Dipakai opsional untuk Asisten Rencana Belajar.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              ListTile(
                dense: true,
                leading: Icon(Icons.cloud_outlined),
                title: Text('Sinkronisasi: Supabase',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  'https://supabase.com (backend opsional: PostgreSQL + REST API).',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Text(
                  'HadirKuliah v1.0.0. Proyek UTS Pemrograman Bergerak, Universitas Siber Asia.',
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bagian extends StatelessWidget {
  final String judul;
  final IconData icon;
  final List<Widget> children;

  const _Bagian({
    required this.judul,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    judul,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }
}
