# HadirKuliah: Pencatatan Kehadiran dan Tugas Kuliah Hybrid

Proyek UTS mata kuliah Pemrograman Bergerak (IF701/IF704), Informatika PJJ S1,
Universitas Siber Asia, Semester Ganjil 2026/2027. Anggota kelompok:
`[Nama Anda]`, Marsani, dan Rasyid.

HadirKuliah adalah aplikasi Flutter untuk Android dan Chrome web yang bersifat
offline-first dengan tiga fitur inti: (1) Jadwal dan Presensi Hybrid, mencatat
kehadiran kuliah hybrid (hadir tatap muka, hadir online, izin, sakit, alpha)
beserta perhitungan toleransinya; (2) Manajemen Tugas; (3) Asisten Rencana
Belajar berbasis Generative AI yang mendukung Google Gemini maupun penyedia
OpenAI-compatible (DeepSeek resmi, OpenAI, OpenRouter, model lokal), dilengkapi
guardrail. Konfigurasi provider, kunci API, Base URL,
dan model AI disimpan statis di `hadir_kuliah/lib/core/app_config.dart` (bisa
ditimpa lewat `--dart-define`), sehingga layar Pengaturan hanya menampilkan
status koneksi ke penyedia AI. Halaman Jadwal dan Tugas menampilkan indikator
Status internet: Online/Offline di bagian atas beserta keterangan mode online/offline; di web berubah seketika mengikuti event online/offline/focus browser dan uji permintaan jaringan nyata, ditambah pemeriksaan berkala. Asisten AI hanya dapat digunakan bila online, sudah
memberi persetujuan, dan kunci API tersedia; bila belum, tombol rencana nonaktif
dengan keterangan yang jelas. Saat perangkat offline, Asisten AI tidak dapat
digunakan dan aplikasi menampilkan keterangan status offline. Sinkronisasi
cadangan ke Supabase bersifat opsional, dan mode simulasi offline ada di tab
Pengaturan. Fungsi ekspor, muat ulang data contoh, dan hapus semua data tetap
terdapat di `AppState` tetapi card Data & Privasi tidak ditampilkan di layar
Pengaturan. Tab aplikasi: Jadwal, Tugas, Asisten
AI, Pengaturan.

## Isi paket

| Lokasi | Isi |
|--------|-----|
| `hadir_kuliah/` | Source code Flutter: lib, test, tool, assets, web, android |
| `docs/laporan-uts.md` | Laporan UTS lengkap: Soal 1 sampai 6, pembagian peran, pernyataan penggunaan AI, UU PDP, refleksi, daftar pustaka |
| `docs/04-ai/` | Rancangan prompt dan guardrail, hasil evaluasi baseline simulasi, serta tempat hasil evaluasi Gemini atau DeepSeek/OpenAI |
| `docs/lampiran/` | Instrumen dan laporan uji usabilitas, CSV skor SUS, skema Supabase |
| `docs/bukti/` | Tangkapan layar web yang sudah ada dan checklist bukti yang perlu dilengkapi |
| `CLAUDE.md` | Panduan kerja agen AI (Claude Code) untuk melanjutkan proyek |

## Menjalankan aplikasi

Prasyaratnya Flutter 3.47 atau lebih baru (Dart 3.13 atau lebih baru). Cek dulu
dengan `flutter doctor`.

```powershell
cd hadir_kuliah
flutter pub get
flutter run -d chrome            # emulator web di Chrome
flutter run -d <device-id>       # perangkat atau emulator Android
```

Build rilis:

```powershell
flutter build web --release      # hasilnya di build\web
flutter build apk --release      # butuh Android SDK dan lisensi diterima
```

Saat pertama dibuka, aplikasi memuat data contoh dummy: 4 mata kuliah, 20
catatan kehadiran, dan 6 tugas. Semua data bisa diatur ulang atau dihapus lewat
Pengaturan, menu Data dan Privasi.

Konfigurasi berikut opsional dan tidak wajib untuk menjalankan aplikasi.

| Fitur | Cara mengaktifkan |
|-------|-------------------|
| Asisten AI dengan Gemini | Isi kunci API Gemini (gratis di https://aistudio.google.com/apikey) pada `geminiApiKey` di `hadir_kuliah/lib/core/app_config.dart` atau lewat `--dart-define=GEMINI_API_KEY=...`, lalu nyalakan sakelar persetujuan di tab Asisten AI. Tanpa kunci atau tanpa persetujuan, Asisten AI tidak dapat digunakan. Tanpa koneksi internet, Asisten AI juga tidak dapat digunakan |
| Asisten AI dengan DeepSeek atau OpenAI | Di `hadir_kuliah/lib/core/app_config.dart`, atur `aiProvider` menjadi `openai`, isi `openaiApiKey`, lalu sesuaikan `openaiBaseUrl` dan `openaiModel`. DeepSeek: `https://api.deepseek.com` dan `deepseek-chat`; OpenAI: `https://api.openai.com/v1` dan `gpt-4o-mini`. Bisa juga lewat `--dart-define` |
| Sinkronisasi Supabase | Buat proyek gratis di supabase.com, jalankan `docs/lampiran/supabase-schema.sql` di SQL Editor, lalu isi Project URL dan Publishable Key di `hadir_kuliah/lib/core/app_config.dart` sebelum build (tidak perlu diisi di Pengaturan). Bisa juga ditimpa lewat `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`. Saat online, setiap perubahan data lokal otomatis diunggah ke Supabase; bila gagal atau offline, kartu status cloud di Pengaturan menunjukkan alasannya dan data tetap tersimpan lokal |
| Konfigurasi lewat build | Gemini: `--dart-define=AI_PROVIDER=gemini --dart-define=GEMINI_API_KEY=... --dart-define=GEMINI_MODEL=gemini-2.5-flash`. DeepSeek/OpenAI: `--dart-define=AI_PROVIDER=openai --dart-define=OPENAI_API_KEY=... --dart-define=OPENAI_BASE_URL=https://api.deepseek.com --dart-define=OPENAI_MODEL=deepseek-chat`. Layar Pengaturan hanya menampilkan status jaringan dan status konfigurasi kunci AI. Tombol Periksa Koneksi Jaringan hanya memeriksa jaringan (bukan memanggil API atau memvalidasi kunci), dan `String.fromEnvironment` hanya membaca `--dart-define`, bukan variabel lingkungan sistem |

## Pengujian

```powershell
cd hadir_kuliah
flutter analyze                  # hasil bersih: No issues found
flutter test                     # 117 pengujian: unit, integrasi AppState dengan SQLite, dan widget
```

Evaluasi fitur AI memakai 14 kasus dummy di `assets/ai_test_cases.json`.

```powershell
dart run tool/ai_eval.dart --simulasi        # baseline aturan lokal ke docs/04-ai/hasil-evaluasi-mode-simulasi.md
$env:GEMINI_API_KEY="KUNCI_ANDA"
dart run tool/ai_eval.dart --provider=gemini --model=gemini-2.5-flash    # ke docs/04-ai/hasil-evaluasi-gemini.md
$env:OPENAI_API_KEY="KUNCI_DEEPSEEK"
dart run tool/ai_eval.dart --provider=openai --base-url=https://api.deepseek.com --model=deepseek-chat   # ke docs/04-ai/hasil-evaluasi-deepseek.md
```

## Yang masih perlu dikerjakan kelompok sebelum 20 Desember 2026

Checklist lengkapnya ada di `docs/bukti/README.md`, `CLAUDE.md` bagian 3, dan
`docs/laporan-uts.md`. Ringkasnya:

1. Evaluasi model AI nyata (Gemini atau DeepSeek/OpenAI). Jalankan perintah di
   atas dengan kunci API, isi penilaian manual 1 sampai 5 dan ringkasan di
   laporan bagian 5.5, lalu ambil tangkapan layar Asisten AI saat memakai
   layanan AI.
2. Android. Build APK, jalankan di perangkat atau emulator, dan ambil tangkapan
   layar sesuai checklist di laporan bagian 9.2.
3. Uji usabilitas minimal 5 responden. Gunakan
   `docs/lampiran/instrumen-uji-usabilitas.md`, isi `lembar-skoring-sus.csv` dan
   `laporan-uji-usabilitas.md`, lalu simpan buktinya di `docs/bukti/usabilitas/`.
4. Supabase opsional. Uji sinkronisasi dengan proyek sendiri dan ambil buktinya.
5. Finalisasi laporan. Isi nama dan NIM, tautan video YouTube Unlisted, tanda
   tangan, simpan log pengujian, ekspor PDF, lalu unggah ke LMS.

## Etika dan data

- Tidak ada akun atau login. Aplikasi tidak mengumpulkan nama, NIM, email, atau
  lokasi pengguna.
- Izin Android satu-satunya adalah `INTERNET`, dipakai untuk Asisten AI opsional
  dan sinkronisasi Supabase opsional.
- Jangan pernah memasukkan data pribadi asli, kata sandi, OTP, atau kunci API ke
  dalam kasus uji, dokumen, tangkapan layar, atau repositori.
