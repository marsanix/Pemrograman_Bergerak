import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/status_sinkron.dart';
import '../services/koneksi_service.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';

/// Tab Pengaturan: simulasi offline, status koneksi AI (konfigurasi statis),
/// sinkronisasi Supabase, dan informasi aplikasi.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _periksaKoneksi(BuildContext context) async {
    final state = context.read<AppState>();
    final ok = await state.periksaKoneksiAi();
    if (!context.mounted) return;
    final penyedia = state.namaPenyediaAiAktif;
    if (!ok) {
      tampilkanPesan(
        context,
        'Tidak ada koneksi internet. Asisten AI tidak dapat digunakan.',
        error: true,
      );
      return;
    }
    tampilkanPesan(
      context,
      state.aiTerkonfigurasi
          ? 'Koneksi jaringan tersedia. Kunci API $penyedia sudah dikonfigurasi, tetapi validitasnya belum diuji ke layanan AI.'
          : 'Koneksi jaringan tersedia, tetapi kunci API $penyedia belum dikonfigurasi.',
    );
  }

  String _teksStatusKoneksi(AppState state) {
    final penyedia = state.namaPenyediaAiAktif;
    switch (state.statusKoneksi) {
      case StatusKoneksi.memeriksa:
        return 'Memeriksa koneksi jaringan ke host penyedia AI ($penyedia)...';
      case StatusKoneksi.offline:
        if (state.modeOfflineSimulasi) {
          return 'Status offline: mode simulasi offline aktif. Asisten AI tidak dapat digunakan.';
        }
        return 'Status offline: tidak ada koneksi internet. Asisten AI tidak dapat digunakan sampai koneksi kembali.';
      case StatusKoneksi.online:
        if (!state.aiTerkonfigurasi) {
          return 'Koneksi internet tersedia, tetapi kunci API $penyedia belum dikonfigurasi di '
              'lib/core/app_config.dart, sehingga Asisten AI belum dapat digunakan.';
        }
        return 'Koneksi internet tersedia. Kunci API $penyedia sudah dikonfigurasi di '
            'lib/core/app_config.dart (model ${state.aiModel}). Pemeriksaan ini tidak menguji '
            'validitas kunci ke layanan AI.';
    }
  }

  String _teksStatusCloud(AppState state) {
    final url = state.supabaseUrl.isEmpty ? 'belum diisi' : state.supabaseUrl;
    switch (state.statusSinkronCloud) {
      case StatusSinkronCloud.belumSiap:
        return 'Supabase belum dikonfigurasi. Isi SUPABASE_PUBLISHABLE_KEY di '
            'lib/core/app_config.dart lalu build ulang aplikasi. '
            'Status cloud: tidak siap dipakai.\nProject URL: $url';
      case StatusSinkronCloud.memeriksa:
        return 'Memeriksa koneksi internet untuk sinkronisasi cloud...\n'
            'Project URL: $url';
      case StatusSinkronCloud.offline:
        if (state.modeOfflineSimulasi) {
          return 'Sinkronisasi cloud tidak siap dipakai: mode simulasi offline aktif. '
              'Data tetap tersimpan di perangkat dan akan diunggah otomatis saat mode dimatikan dan internet tersedia.\n'
              'Project URL: $url';
        }
        return 'Sinkronisasi cloud offline: tidak ada koneksi internet. '
            'Data tetap tersimpan di perangkat dan akan diunggah otomatis saat koneksi kembali.\n'
            'Project URL: $url';
      case StatusSinkronCloud.menyinkronkan:
        return 'Menyinkronkan perubahan terbaru ke Supabase...\n'
            'Project URL: $url';
      case StatusSinkronCloud.gagal:
        return 'Sinkronisasi cloud gagal. Status cloud: tidak siap dipakai sampai '
            'sinkronisasi berhasil. Data tetap tersimpan di perangkat dan akan dicoba lagi '
            'saat ada perubahan baru atau Anda menekan Sinkronkan Sekarang.\n'
            'Project URL: $url';
      case StatusSinkronCloud.siap:
        return 'Supabase siap dipakai. Perubahan data akan disimpan lokal '
            'lalu diunggah otomatis ke cloud saat internet tersedia.\n'
            'Project URL: $url';
    }
  }

  IconData _ikonStatusCloud(StatusSinkronCloud status) {
    switch (status) {
      case StatusSinkronCloud.belumSiap:
      case StatusSinkronCloud.offline:
        return Icons.cloud_off_outlined;
      case StatusSinkronCloud.memeriksa:
      case StatusSinkronCloud.menyinkronkan:
        return Icons.sync_outlined;
      case StatusSinkronCloud.gagal:
        return Icons.error_outline;
      case StatusSinkronCloud.siap:
        return Icons.cloud_done_outlined;
    }
  }

  Color _warnaStatusCloud(StatusSinkronCloud status, ColorScheme scheme) {
    switch (status) {
      case StatusSinkronCloud.belumSiap:
      case StatusSinkronCloud.memeriksa:
        return scheme.onSurfaceVariant;
      case StatusSinkronCloud.offline:
        return const Color(0xFFB45309);
      case StatusSinkronCloud.menyinkronkan:
        return scheme.primary;
      case StatusSinkronCloud.gagal:
        return scheme.error;
      case StatusSinkronCloud.siap:
        return const Color(0xFF15803D);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final online = state.statusKoneksi == StatusKoneksi.online;
    final offline = state.statusKoneksi == StatusKoneksi.offline;
    final memeriksa = state.statusKoneksi == StatusKoneksi.memeriksa;
    final statusCloud = state.statusSinkronCloud;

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
                  'Paksa kondisi offline untuk menguji perilaku aplikasi. '
                  'Asisten AI dan sinkronisasi dinonaktifkan, data lokal tetap berjalan normal.',
                  style: TextStyle(fontSize: 12, height: 1.35),
                ),
                value: state.modeOfflineSimulasi,
                onChanged: (v) => state.aturModeOfflineSimulasi(v),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- Status koneksi & konfigurasi AI ----------
          _Bagian(
            judul: 'Status Koneksi & Konfigurasi AI',
            icon: Icons.auto_awesome_outlined,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: InfoBox(
                  icon: memeriksa
                      ? Icons.sync_outlined
                      : online
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                  text: _teksStatusKoneksi(state),
                  warna: online
                      ? const Color(0xFF15803D)
                      : offline
                          ? const Color(0xFFB45309)
                          : scheme.onSurfaceVariant,
                ),
              ),
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              //   child: Text(
              //     'Status koneksi diperiksa otomatis saat aplikasi dibuka, berkala setiap 30 detik, '
              //     'saat membuka tab ini, dan sebelum memanggil layanan AI atau mengunggah data. '
              //     'Tombol Periksa Koneksi Jaringan hanya untuk memeriksa ulang saat itu juga; '
              //     'tombol ini menilai jaringan (navigator.onLine di browser atau soket TCP ke host '
              //     'penyedia di Android), bukan memanggil API atau memvalidasi kunci. Konfigurasi '
              //     'provider, kunci API, Base URL, dan model AI dibaca dari lib/core/app_config.dart '
              //     'saat build. Ubah nilai di berkas itu atau lewat --dart-define lalu build ulang aplikasi.',
              //     style: TextStyle(
              //         fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
              //   ),
              // ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: memeriksa
                          ? null
                          : () => _periksaKoneksi(context),
                      icon: memeriksa
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_outlined, size: 18),
                      label: Text(memeriksa
                          ? 'Memeriksa...'
                          : 'Periksa Koneksi Jaringan'),
                    ),
                  ],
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
                child: InfoBox(
                  icon: _ikonStatusCloud(statusCloud),
                  text: _teksStatusCloud(state),
                  warna: _warnaStatusCloud(statusCloud, scheme),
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
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
              //   child: Text(
              //     'ID ini acak dan bukan data pribadi; dipakai untuk memisahkan data antar perangkat di Supabase (kebijakan RLS).\n'
              //     'Terakhir sinkron: ${state.lastSyncTime == null ? "belum pernah" : tanggalJam(state.lastSyncTime!)}\n'
              //     'Catatan lokal belum tersinkron: ${state.jumlahBelumSinkron}',
              //     style: TextStyle(
              //         fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
              //   ),
              // ),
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
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              //   child: Text(
              //     'Persiapan: buat proyek gratis di supabase.com, jalankan skrip '
              //     'docs/supabase-schema.sql di SQL Editor, lalu isi Project URL dan '
              //     'Publishable Key di lib/core/app_config.dart sebelum build aplikasi.',
              //     style: TextStyle(
              //         fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
              //   ),
              // ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- Tentang aplikasi ----------
          _Bagian(
            judul: 'Tentang Aplikasi',
            icon: Icons.info_outline,
            children: const [
              ListTile(
                dense: true,
                leading: Icon(Icons.school_outlined),
                title: Text('HadirKuliah',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  'Aplikasi pencatatan kehadiran dan tugas untuk kuliah hybrid. '
                  'Data tersimpan secara lokal di perangkat (offline-first) dan dapat '
                  'dicadangkan ke cloud secara opsional.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Text(
                  'Versi 1.0.0. Proyek UTS Pemrograman Bergerak, Universitas Siber Asia.',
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
