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
- Beranda dan Cuaca Kampus: ringkasan hari ini, data cuaca dari Open-Meteo
  (https://open-meteo.com, tanpa kunci, CC BY 4.0) beserta saran luring atau
  daring, dan cache saat offline.
- Asisten Rencana Belajar (Generative AI): dua jenis provider, yaitu Google
  Gemini API dan endpoint OpenAI-compatible (DeepSeek resmi, OpenAI, OpenRouter,
  atau model lokal lewat Base URL sendiri). Dipakai sebagai opsi dengan
  persetujuan, guardrail berlapis (blokir kredensial, prompt injection, dan
  konten berbahaya; samarkan email, telepon, NIM, dan URL; payload minimal tujuh
  field; validator output; peringatan), serta Mode Simulasi lokal sebagai
  cadangan.
- Sinkronisasi Cloud opsional: unggah cadangan ke Supabase lewat REST. Skema dan
  RLS ada di `../docs/lampiran/supabase-schema.sql`.
- Privasi: tanpa akun atau login, izin Android hanya `INTERNET`, ekspor JSON,
  hapus semua data, dan mode simulasi offline untuk pengujian.

## Menjalankan

```powershell
flutter pub get
flutter run -d chrome          # web
flutter run -d <android-id>    # Android
flutter analyze                # 0 issue
flutter test                   # 111 pengujian
flutter build web --release
flutter build apk --release    # butuh Android SDK dan lisensi
```

## Struktur singkat

```
lib/
  main.dart
  core/      formatters, validators, attendance_calculator, theme, app_exception
  models/    ai_provider, course, attendance_record, task_item, study_plan
  data/      database_schema, db_opener(+_io/_web), app_database, settings_repository,
             seed_data, repositories/{course,attendance,task,ai_history}_repository
  services/  weather_service (Open-Meteo), ai_guardrails, ai_service (Gemini dan OpenAI-compatible),
             supabase_service (PostgREST)
  state/     app_state.dart (ChangeNotifier)
  screens/   home_shell, dashboard, courses, course_form, course_detail, tasks,
             task_form, ai_planner, settings
  widgets/   common_widgets, offline_banner, attendance_sheet
tool/ai_eval.dart          # alat evaluasi 14 kasus AI (--simulasi atau --key=...)
assets/ai_test_cases.json  # 14 kasus uji AI (data dummy)
web/                       # sqflite_sw.js dan sqlite3.wasm untuk SQLite di browser
test/                      # 111 pengujian (unit, integrasi, widget)
```

## Kunci API (opsional)

Jangan menulis kunci ke dalam kode. Isi lewat Pengaturan di aplikasi, atau:

```powershell
flutter run -d chrome --dart-define=GEMINI_API_KEY=... --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
# atau DeepSeek/OpenAI:
flutter run -d chrome --dart-define=AI_PROVIDER=openai --dart-define=OPENAI_API_KEY=... --dart-define=OPENAI_BASE_URL=https://api.deepseek.com --dart-define=OPENAI_MODEL=deepseek-chat
```
