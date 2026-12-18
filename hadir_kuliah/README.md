# hadir_kuliah: HadirKuliah

Aplikasi Flutter untuk Android dan Chrome web yang mencatat kehadiran dan tugas
kuliah hybrid secara offline-first. Proyek UTS Pemrograman Bergerak, Universitas
Siber Asia. Dokumentasi lengkap ada di `../README.md`, `../CLAUDE.md`, dan
`../docs/laporan-uts.md`.

## Fitur

- Jadwal dan Presensi Hybrid: tambah, ubah, dan hapus mata kuliah; catat
  kehadiran per pertemuan (hadir tatap muka, hadir online, izin, sakit, alpha);
  persentase, batas tidak hadir, sisa toleransi, dan peringatan risiko.
- Manajemen Tugas: tenggat, estimasi menit, prioritas, status, filter, hitung
  mundur, dan tandai selesai.
- Asisten Rencana Belajar (Generative AI): dua jenis provider, yaitu Google
  Gemini API dan endpoint OpenAI-compatible (DeepSeek resmi, OpenAI, OpenRouter,
  atau model lokal lewat Base URL sendiri). Provider, kunci API, Base URL, dan
  model disimpan statis di `lib/core/app_config.dart` (bisa ditimpa lewat
  `--dart-define`). Layar Pengaturan hanya menampilkan status koneksi ke
  penyedia AI. Saat perangkat offline, Asisten AI tidak dapat digunakan dan
  status offline ditampilkan. Fitur ini memakai persetujuan dan guardrail
  berlapis (blokir kredensial, prompt injection, dan konten berbahaya; samarkan
  email, telepon, NIM, dan URL; payload minimal tujuh field; validator output;
  peringatan). Asisten AI hanya dapat digunakan bila online, sudah memberi
  persetujuan, kunci API tersedia, dan provider AI berhasil menjawab; tidak ada
  mode simulasi di alur pengguna.
- Pendukung (bukan fitur inti): sinkronisasi cloud Supabase opsional lewat REST
  (skema dan RLS ada di `../docs/lampiran/supabase-schema.sql`; Project URL dan
  Publishable Key disimpan statis di `lib/core/app_config.dart`) serta privasi
  dan mode simulasi offline di Pengaturan; fungsi kendali data tetap tersedia di
`AppState` tanpa card khusus di UI.
- Privasi: tanpa akun atau login, izin Android hanya `INTERNET`, ekspor JSON,
  hapus semua data, dan mode simulasi offline untuk pengujian.

## Menjalankan

```powershell
flutter pub get
flutter run -d chrome          # web
flutter run -d <android-id>    # Android
flutter analyze                # 0 issue
flutter test                   # 116 pengujian
flutter build web --release
flutter build apk --release    # butuh Android SDK dan lisensi
```

## Struktur singkat

```
lib/
  main.dart
  core/      app_config, formatters, validators, attendance_calculator, theme, app_exception
  models/    ai_provider, course, attendance_record, task_item, study_plan
  data/      database_schema, db_opener(+_io/_web), app_database, settings_repository,
             seed_data, repositories/{course,attendance,task,ai_history}_repository
  services/  ai_guardrails, ai_service (Gemini dan OpenAI-compatible), koneksi_service, supabase_service (PostgREST)
  state/     app_state.dart (ChangeNotifier)
  screens/   home_shell, courses, course_form, course_detail, tasks,
             task_form, ai_planner, settings
  widgets/   common_widgets, offline_banner, attendance_sheet
tool/ai_eval.dart          # alat evaluasi 14 kasus AI (--simulasi atau --key=...)
assets/ai_test_cases.json  # 14 kasus uji AI (data dummy)
web/                       # sqflite_sw.js dan sqlite3.wasm untuk SQLite di browser
test/                      # 116 pengujian (unit, integrasi, widget)
```

## Kunci API dan konfigurasi Supabase (opsional)

Konfigurasi AI dan Supabase bersifat statis di `lib/core/app_config.dart` dan
tidak diisi lewat layar Pengaturan. Kunci API AI jangan ditulis ke repositori;
kosongkan nilai bawaan dan isi lewat `--dart-define` saat build, atau isi
langsung di berkas itu hanya untuk demo lokal:

```powershell
flutter run -d chrome --dart-define=GEMINI_API_KEY=...
# atau DeepSeek/OpenAI:
flutter run -d chrome --dart-define=AI_PROVIDER=openai --dart-define=OPENAI_API_KEY=... --dart-define=OPENAI_BASE_URL=https://api.deepseek.com --dart-define=OPENAI_MODEL=deepseek-chat
```

Layar Pengaturan hanya menampilkan status koneksi ke penyedia AI (online atau
offline). Bila perangkat tidak memiliki koneksi internet, Asisten AI
dinonaktifkan dan aplikasi menampilkan keterangan status offline.

Sinkronisasi Supabase memakai konfigurasi statis di `lib/core/app_config.dart`
(`supabaseUrl` dan `supabasePublishableKey`) sehingga tidak perlu diisi di layar
Pengaturan. Isi `supabasePublishableKey` di berkas itu sebelum build, atau timpa
lewat `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
Jangan pernah menaruh service_role key atau secret key (`sb_secret_...`) di
aplikasi; Publishable Key aman ada di klien selama RLS aktif.

Saat perangkat online dan konfigurasi lengkap, setiap perubahan mata kuliah,
kehadiran, dan tugas disimpan ke SQLite lokal lalu diunggah otomatis ke
Supabase. Bila gagal atau offline, perubahan tertunda dan kartu Sinkronisasi
Cloud di Pengaturan menampilkan status offline, gagal, atau belum siap dipakai.
Tombol Sinkronkan Sekarang tetap tersedia untuk mengunggah manual.
