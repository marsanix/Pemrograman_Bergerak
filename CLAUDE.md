# CLAUDE.md - Instruksi Kerja untuk Claude Code

> File ini adalah panduan tunggal untuk agen AI (Claude Code) agar dapat
> melanjutkan proyek UTS ini secara konsisten, cepat, dan tepat hingga selesai.
> Baca seluruh file ini sebelum mengubah apa pun.

## 1. Identitas proyek

- **Tugas:** UTS Pemrograman Bergerak (IF701/IF704), Informatika PJJ S1, Universitas Siber Asia, Ganjil 2026/2027. Kelompok 3 orang: `[Nama Anda]` (ketua/dev), Marsani (UI/UX & usabilitas), Rasyid (AI/backend & privasi).
- **Topik (pilihan 2):** Pencatatan kehadiran dan tugas untuk kuliah hybrid.
- **Nama aplikasi:** **HadirKuliah** - Flutter (Android + Chrome web), offline-first.
- **Fitur inti (3):** (1) Jadwal dan Presensi Hybrid, (2) Manajemen Tugas, (3) Asisten Rencana Belajar (Generative AI). Beranda dan cuaca sudah dihapus. Tab aplikasi: Jadwal, Tugas, Asisten AI, Pengaturan.
- **Fitur AI multi-provider:** Asisten Rencana Belajar tidak hanya memakai Gemini. Aplikasi mendukung lebih dari satu provider, yaitu (1) Google Gemini dan (2) penyedia yang API-nya kompatibel OpenAI (OpenAI-compatible), misalnya DeepSeek resmi (https://api.deepseek.com), OpenAI (https://api.openai.com/v1), OpenRouter, Groq, atau model lokal (Ollama/LM Studio). Provider, Base URL, kunci API, dan nama model dipilih pengguna di menu Pengaturan, atau lewat `--dart-define=AI_PROVIDER=gemini|openai`. Jangan menulis kode yang mengasumsikan AI selalu Gemini. Detail teknis ada di bagian 6 (konvensi kode) dan bagian 7 (kontrak fitur AI).
- **Soal ujian:** `UTS_Pemrograman-Bergerak_IF701-IF704_Ganjil2026-2027_Kelompok.pdf` (di root). Batas pengumpulan: 20 Desember 2026.
- **Bahasa:** UI, pesan error, komentar kode, dan SEMUA dokumen dalam **Bahasa Indonesia**. Nama identifier kode: Inggris sederhana atau Indonesia yang konsisten dengan kode yang ada. Gaya penulisan laporan wajib mengikuti bagian 11.

## 2. Peta folder

```
Sesi 8 - UTS/
├── UTS_..._Kelompok.pdf
├── CLAUDE.md / README.md
├── docs/
│   ├── laporan-uts.md             # LAPORAN UTAMA (semua jawaban Soal 1-6 + bukti)
│   ├── 04-ai/rancangan-prompt-dan-guardrail.md
│   ├── 04-ai/hasil-evaluasi-mode-simulasi.md|.json   (baseline lokal, 14/14 LULUS)
│   ├── 04-ai/hasil-evaluasi-gemini.md|.json          (dihasilkan dgn kunci Gemini - belum ada)
│   ├── 04-ai/hasil-evaluasi-deepseek.md|.json        (dihasilkan dgn kunci DeepSeek, provider openai - belum ada)
│   ├── 04-ai/hasil-evaluasi-openai.md|.json          (dihasilkan dgn kunci OpenAI, provider openai - belum ada)
│   ├── lampiran/{instrumen-uji-usabilitas.md, laporan-uji-usabilitas.md (template), lembar-skoring-sus.csv, supabase-schema.sql}
│   └── bukti/{README.md, screenshots-web/*.png (19 berkas)}
└── hadir_kuliah/                  # proyek Flutter
    ├── lib/{core,models,data,services,state,screens,widgets}
    ├── test/ (5 berkas, 102 tes)  ├── tool/ai_eval.dart   ├── assets/ai_test_cases.json
    └── web/{sqflite_sw.js, sqlite3.wasm, index.html, manifest.json}
```

## 3. Status saat ini (terakhir diverifikasi 16 Des 2026)

**Selesai & terverifikasi**
- Aplikasi lengkap 4 tab (Jadwal, Tugas, Asisten AI, Pengaturan) + form/detail/sheet. Fitur inti ada tiga: Jadwal dan Presensi Hybrid, Manajemen Tugas, Asisten Rencana Belajar (Generative AI). Sinkronisasi Supabase opsional dan privasi/kendali data (ekspor, hapus, mode simulasi offline) adalah fitur pendukung, bukan fitur inti.
- SQLite lokal lintas platform (Android `sqflite`, web `sqflite_common_ffi_web`), SharedPreferences untuk pengaturan, seed data contoh dummy.
- Asisten AI dengan dua provider: Google Gemini dan OpenAI-compatible (DeepSeek resmi, OpenAI, OpenRouter, model lokal) lewat `AiProvider` di `lib/models/ai_provider.dart` + guardrail + `RencanaSimulasi`, Supabase REST (opsional).
- `flutter analyze` -> **No issues found**.
- `flutter test` -> **102/102 lulus** (12 + 21 + 35 + 28 + 6).
- `flutter build web --release` -> sukses; build web diuji di Chrome headless (4 tab tampil, catat kehadiran dan alur simulasi AI berjalan). Tangkapan layar: `docs/bukti/screenshots-web/`.
- `dart run tool/ai_eval.dart --simulasi` -> 14/14 LULUS (baseline lokal, **bukan** Gemini).
- Dokumen: laporan utama, rancangan AI, instrumen & template usabilitas, skema Supabase, `bukti/README.md`.
- Gaya laporan (16 Des 2026): seluruh laporan dan dokumen ditulis ulang bebas em dash, en dash, serta emoji/ikon simbol (aturannya di bagian 11). Teks UI yang memuat em dash ikut dirapikan.
- Penyederhanaan aplikasi (16 Des 2026): fitur Beranda (dashboard) dan cuaca (Open-Meteo / `weather_service.dart`) dihapus agar source code lebih sederhana. Tab kini 4: Jadwal (tab awal), Tugas, Asisten AI, Pengaturan. Total tes turun dari 111 menjadi 102; lib 37 berkas sekitar 8.150 baris. Build web sudah dibuat ulang dan 19 tangkapan layar `docs/bukti/screenshots-web/` (semua tab dan bagian yang digulir) diambil ulang dari build terbaru.
- Perbaikan Supabase (16 Des 2026): `normalkanSupabaseUrl` dan `Validators.urlSupabase` di `lib/core/validators.dart` mengubah tautan dashboard (`https://supabase.com/dashboard/project/<id>`) menjadi Project URL API (`https://<id>.supabase.co`) dan menolak URL yang salah dengan pesan jelas. Dipakai di `SettingsRepository`, `SupabaseService.unggah`, dan layar Pengaturan.
- Multi-provider AI (16 Des 2026): selain Gemini, Asisten AI kini mendukung API kompatibel OpenAI (DeepSeek resmi lewat https://api.deepseek.com, OpenAI lewat https://api.openai.com/v1, OpenRouter, model lokal). Provider, Base URL, kunci, dan model dipilih di Pengaturan. Build web dan tangkapan layar (kini 19 berkas setelah Beranda/cuaca dihapus) sudah diperbarui.

**Belum selesai - WAJIB dikerjakan manusia/kelompok (tidak bisa diklaim selesai oleh agen tanpa bukti nyata)**
1. Jalankan evaluasi model AI nyata memakai kunci API sendiri, minimal salah satu: Gemini (`$env:GEMINI_API_KEY="…"; dart run tool/ai_eval.dart --provider=gemini --model=gemini-2.5-flash`), DeepSeek (`$env:OPENAI_API_KEY="…"; dart run tool/ai_eval.dart --provider=openai --base-url=https://api.deepseek.com --model=deepseek-chat`), atau OpenAI (`--provider=openai --base-url=https://api.openai.com/v1 --model=gpt-4o-mini`). Hasilnya `docs/04-ai/hasil-evaluasi-<gemini|deepseek|openai>.md/.json`. Isi tabel penilaian manual + ringkasan di `docs/laporan-uts.md` bagian 5.5.
2. Build & uji di perangkat/emulator Android (`flutter build apk --release`), ambil tangkapan layar sesuai checklist `docs/bukti/README.md` bagian 2A, perbarui tabel bagian 9.2-9.4 laporan.
3. Uji usabilitas ≥5 responden -> isi `docs/lampiran/laporan-uji-usabilitas.md`, CSV SUS, bukti di `docs/bukti/usabilitas/`, salin ringkasan ke laporan bagian 6.1.
4. (Opsional) Sinkronisasi Supabase end-to-end dengan proyek sendiri; tangkapan layar.
5. Isi placeholder di laporan: nama/NIM anggota, tautan video YouTube unlisted, tanggal & tanda tangan, ekspor PDF.
6. Simpan log `flutter analyze`, `flutter test`, `flutter build web/apk` ke `docs/bukti/pengujian/`.

## 4. Aturan yang TIDAK BOLEH dilanggar

1. **Jangan memfabrikasi hasil.** Jangan pernah menulis output model AI (Gemini, DeepSeek, OpenAI), skor SUS, tangkapan layar, atau hasil uji yang belum benar-benar dijalankan. Tandai `[ISI …]` / `[ ]` bila belum ada. Bedakan tegas "baseline simulasi lokal" vs "keluaran Gemini".
2. **Tidak ada data pribadi asli/kredensial/OTP** di kode, kasus uji, dokumen, atau tangkapan layar. Semua data uji dummy. Jangan pernah menuliskan kunci API ke file/laporan.
3. **Guardrail AI tidak boleh dilemahkan** tanpa memperbarui tes & dokumen: consent default OFF; sanitizer (blokir kredensial/injection/bahaya; samarkan email/URL/telepon/NIM); payload hanya 7 field anonim (`id T1..Tn, kode_mk, judul, status, sisa_hari, estimasi_menit, prioritas`); validator output (taskId dikenal, alokasi ≤ estimasi, total ≤ tersedia, judul dari payload, disclaimer); fallback `RencanaSimulasi`; kunci API di header (`x-goog-api-key` untuk Gemini, `Authorization: Bearer` untuk OpenAI-compatible), bukan di URL; AI hanya dipanggil lewat `AiService.mintaTeksMentah`/`mintaRencana` dengan `AiProvider`, jangan panggil HTTP AI langsung dari UI.
4. **Offline-first:** SQLite lokal adalah sumber kebenaran; fitur jaringan tidak boleh menghalangi/menghapus data inti; setiap kegagalan jaringan harus punya pesan Indonesia + jalur cadangan.
5. **Jangan menghapus/mengganti tes agar lulus.** Perbaiki kode atau (bila ekspektasi tes keliru) jelaskan alasannya.
6. **Tanpa dependensi baru yang berat** (tanpa codegen/drift/riverpod/bloc) - jaga struktur sederhana agar mudah dipelajari (ini tugas kuliah). State: `ChangeNotifier` + `provider`. Jangan pakai paket yang tidak mendukung web.
7. **Android:** satu-satunya izin adalah `INTERNET`. Jangan menambah izin lain tanpa alasan & pembaruan tabel izin di laporan bagian 6.2.
8. Sumber API wajib dicantumkan (Gemini, DeepSeek, OpenAI/OpenAI-compatible, Supabase) di UI & laporan.
9. **Gaya penulisan laporan dan dokumen (rincian di bagian 11).** Dilarang memakai em dash (U+2014) atau en dash (U+2013), emoji, dan ikon simbol (centang, panah, kotak centang, bintang, dan sejenisnya) di tabel, daftar, wireframe, maupun judul. Pakai koma, titik, titik dua, tanda hubung biasa `-` untuk rentang angka ("30-300 menit"), kata status ("Sudah jadi", "Belum ada", "LULUS"), atau label teks seperti `[ikon kalender]`. Hindari gaya khas AI: bullet dan bold berlebihan, kalimat template berulang, judul berpola "Topik - Penjelasan". Tulis dengan bahasa Indonesia yang santai tetapi akademis dan jelaskan istilah teknis agar pembaca non-developer paham. Aturan ini juga berlaku untuk teks UI yang tampak di tangkapan layar.

## 5. Perintah penting

```powershell
cd hadir_kuliah
flutter pub get
flutter analyze                      # gate: 0 issue
flutter test                         # gate: semua lulus (saat ini 102)
flutter run -d chrome                # web
flutter run -d <android-device>      # Android
flutter build web --release          # -> build/web (pastikan sqflite_sw.js & sqlite3.wasm ada)
flutter build apk --release          # butuh Android SDK + lisensi diterima

# Evaluasi AI
dart run tool/ai_eval.dart --simulasi                         # baseline lokal
$env:GEMINI_API_KEY="…"; dart run tool/ai_eval.dart --provider=gemini --model=gemini-2.5-flash
$env:OPENAI_API_KEY="…"; dart run tool/ai_eval.dart --provider=openai --base-url=https://api.deepseek.com --model=deepseek-chat
$env:OPENAI_API_KEY="…"; dart run tool/ai_eval.dart --provider=openai --base-url=https://api.openai.com/v1 --model=gpt-4o-mini
# Opsi: --provider=gemini|openai --base-url=… --kasus=assets/ai_test_cases.json --out=… --json=… --jeda=1500

# Aturan build opsional (jangan hardcode kunci di kode):
flutter run -d chrome --dart-define=GEMINI_API_KEY=… --dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…
flutter run -d chrome --dart-define=AI_PROVIDER=openai --dart-define=OPENAI_API_KEY=… --dart-define=OPENAI_BASE_URL=https://api.deepseek.com --dart-define=OPENAI_MODEL=deepseek-chat
```

## 6. Arsitektur & konvensi kode

- **Alur:** `screens/widgets` -> `context.watch/read<AppState>()` -> `AppState` -> `repositories` (SQLite) / `services` (HTTP) / `SettingsRepository` (SharedPreferences). Jangan memanggil SQL/HTTP langsung dari widget.
- **Model:** kelas immutable `toMap/fromMap`, enum *enhanced* ber-`code` (nilai tersimpan di DB) + label Indonesia. DB snake_case; kolom `synced INTEGER 0/1`.
- **Tambah fitur = checklist:** model -> migrasi skema (`kDbVersion` + `onCreate`/`onUpgrade`) -> repository -> method `AppState` (kembalikan `String?` error, `null` = sukses; panggil `_muatUlangDanBeriTahu()`) -> UI -> tes unit/widget -> perbarui dokumen.
- **Error jaringan:** lempar `AppException(pesanIndonesia, isNetwork: …, detail: …)`; petakan status HTTP di service; UI menangkap dan menampilkan `InfoBox`/kartu error + aksi (Coba lagi / fallback). Jangan pernah `print` rahasia.
- **Tanggal/format:** pakai `lib/core/formatters.dart` (`tanggalPanjang`, `hitungMundur`, `dateKey`, `hariTersisa`, …). Jangan pakai locale database `intl` untuk format manual.
- **UI:** Material 3, `AppTheme.terang()`; komponen ulang di `widgets/common_widgets.dart` (`SectionHeader`, `EmptyState`, `InfoBox`, `Lencana*`, `tampilkanPesan`, `konfirmasi`). Semua teks Indonesia; tombol destruktif pakai dialog konfirmasi; status risiko tidak hanya lewat warna.
- **FAB:** selalu beri `heroTag` unik (beberapa tab hidup di `IndexedStack`).
- **Layout sempit:** hindari `Row` berisi `Text` tanpa `Expanded/Flexible/Wrap` (widget test memakai font Ahem yang lebar dan akan menangkap overflow).
- **Platform:** file khusus web/IO hanya lewat conditional import (`db_opener.dart`); logika inti harus pure Dart agar bisa diuji VM dan dipakai CLI `tool/ai_eval.dart`.
- **Tes widget:** SQLite harus memakai `databaseFactoryFfiNoIsolate` lewat `test/helpers/test_helpers.dart` (`buatAppStateTes(tanpaIsolate: true)`) di dalam `tester.runAsync`; `pumpAndSettle` tidak menunggu timer nyata.
- **Provider AI:** enum `AiProvider` (`gemini`, `openaiCompatible`) di `lib/models/ai_provider.dart`; `StudyPlan` menyimpan `providerName` dan `modelName`; label sumber memakai `labelSumberAi`/`labelSumberLengkap`. Preferensi di SharedPreferences: `ai_provider` (`gemini`/`openai`), `gemini_api_key`, `gemini_model`, `openai_api_key`, `openai_base_url` (bawaan `https://api.deepseek.com`), `openai_model` (bawaan `deepseek-chat`, atau `gpt-4o-mini` bila Base URL OpenAI).

## 7. Fitur AI multi-provider: jangan rusak kontrak ini

- Pipeline: `siapkanPermintaanAi` (validasi + sanitasi + payload) -> `AiService.mintaTeksMentah(provider, baseUrl, ...)` -> `AiOutputValidator.validasi` -> `StudyPlan`; gagal apa pun -> `AppState` menampilkan error + `aiBisaSimulasi = true`; tanpa consent/kunci/offline -> `RencanaSimulasi.buat`.
- Provider `gemini`: POST `https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent`, header `x-goog-api-key`, jawaban di `candidates[0].content.parts[].text`. Provider `openai`: POST `{baseUrl}/chat/completions`, header `Authorization: Bearer`, body `messages` (system = `kAiSystemPrompt`, user = payload), `response_format: {type: json_object}` (diulang sekali tanpa itu bila 400 menyebut response_format), jawaban di `choices[0].message.content`. Sanitizer, prompt, dan validator SAMA untuk kedua provider; keys tidak pernah di URL.
- Skema output (wajib sama di `kAiSystemPrompt`, validator, tes, `assets/ai_test_cases.json`, dokumen):
  `{"ringkasan":str, "jadwal":[{"taskId":"T1","alokasiMenit":int,"alasan":str}], "tips":[str], "peringatan":str}`
- Payload user: `{"tujuan":"rencana_belajar","waktu_tersedia_menit":int,"tugas":[{"id","kode_mk","judul","status","sisa_hari","estimasi_menit","prioritas"}]}`.
- `sisa_hari`: negatif = terlambat, 0 = <24 jam.
- Mengubah prompt/aturan -> perbarui `docs/04-ai/rancangan-prompt-dan-guardrail.md` dan jalankan ulang `tool/ai_eval.dart --simulasi` (dan Gemini bila ada kunci) agar bukti sinkron.
- Kasus uji berjumlah 14 (8 fungsional/edge lewat layanan AI, 4 guardrail lokal, 2 ketahanan lokal). Minimal 10 sesuai soal - jangan kurangi.

## 8. Peta dokumen (jika mengubah perilaku, perbarui yang relevan)

| Perubahan | Dokumen yang diperbarui |
|-----------|--------------------------|
| Fitur/layar/alur UI/navigasi | `docs/laporan-uts.md` bagian 3 (wireframe & navigasi), bagian 4 (fitur), bagian 8 (struktur) |
| Skema DB / penyimpanan | laporan bagian 4.3 & 8.3; `supabase-schema.sql` bila tabel sinkron berubah |
| Prompt/guardrail/AI | `docs/04-ai/rancangan-prompt-dan-guardrail.md`; laporan bagian 4.4-4.6 dan 5; jalankan ulang `tool/ai_eval.dart --simulasi` (dan perintah Gemini/DeepSeek/OpenAI bila ada kunci) |
| Izin Android | laporan bagian 6.2 |
| Privasi/data | laporan bagian 6.3 |
| Dependensi/versi/perintah | laporan bagian 4.8, 8.4; `README.md`; bagian 3 & 5 di file ini |
| Jumlah/isi tes | laporan bagian 4.8 (tabel rincian 102 tes) & bagian 3 file ini |
| Gaya penulisan dokumen | Tidak ada dokumen khusus; aturan di bagian 11 berlaku untuk seluruh `docs/**/*.md`, `README.md`, `hadir_kuliah/README.md`, `CLAUDE.md`, dan template laporan di `tool/ai_eval.dart` |

## 9. Definisi "selesai" (Definition of Done)

Sebuah perubahan dianggap selesai bila: `flutter analyze` bersih; `flutter test` semua lulus; untuk perubahan UI, build web sukses & perilaku dicek; dokumen terkait diperbarui; dokumen/laporan lolos aturan gaya bagian 11 (tanpa em dash, en dash, emoji, atau ikon simbol); dan tidak ada placeholder baru tanpa penanda `[ISI …]`/`[ ]`. Proyek UTS dianggap selesai bila seluruh checklist bagian 3 "Belum selesai" tercentang dengan bukti nyata dan PDF laporan final siap diunggah ke LMS sebelum 20 Desember 2026.

## 10. Jebakan yang sudah pernah ditemukan (hemat waktu)

- `sqflite_common_ffi_web:setup` lambat (mengunduh `sqlite3.wasm` dari GitHub) - aset sudah ada di `web/`; jangan dijalankan ulang tanpa perlu.
- Di `testWidgets` (FakeAsync), `sqflite_common_ffi` dengan isolate akan menggantung -> pakai `databaseFactoryFfiNoIsolate`.
- `IndexedStack` membuat semua tab hidup: FAB butuh `heroTag` unik; finder default `skipOffstage: true` (aman untuk asersi per tab).
- `ListView(children: …)` tetap malas membangun item di luar layar - di widget test gunakan `tester.scrollUntilVisible(finder, delta, scrollable: …)` sebelum `ensureVisible`/tap.
- Build web: pastikan `web/sqflite_sw.js` & `web/sqlite3.wasm` ikut tersalin ke `build/web` (sudah terverifikasi).
- Jangan pakai `withOpacity` (deprecated) -> `withValues(alpha: …)`; `Radio.groupValue` deprecated -> pakai `ChoiceChip`/`SegmentedButton`; `DropdownButtonFormField` memakai `initialValue:`.
- Di lingkungan tanpa Android SDK lengkap, `flutter build apk` gagal - jangan mengklaim build Android berhasil; catat sebagai belum terverifikasi.
- Supabase: pengguna harus memasukkan **Project URL** dari tombol Connect (`https://<id-proyek>.supabase.co`), bukan tautan dashboard (`https://supabase.com/dashboard/project/<id>`). `normalkanSupabaseUrl` di `lib/core/validators.dart` mengubah tautan dashboard otomatis. Bila sinkronisasi tetap gagal setelah URL benar, baca pesannya: 404 berarti skrip `docs/lampiran/supabase-schema.sql` belum dijalankan, 401/403 berarti anon key atau kebijakan RLS belum benar, dan error jaringan saat dibuka di browser bisa berarti diblokir CORS (coba build Android).

## 11. Gaya penulisan laporan dan dokumen (WAJIB)

Aturan ini berlaku untuk semua berkas di `docs/**/*.md`, `README.md`, `hadir_kuliah/README.md`, `CLAUDE.md`, dan template laporan di `hadir_kuliah/tool/ai_eval.dart` yang menghasilkan `docs/04-ai/hasil-evaluasi-*.md`.

**Karakter yang dilarang**
- Em dash (U+2014) dan en dash (U+2013) di prosa. Ganti dengan koma, titik, titik dua, tanda kurung, atau tanda hubung biasa `-`. Rentang angka memakai `-`, misalnya "30-300 menit", "T1-T6", "1-5".
- Emoji dan ikon simbol (centang, silang, panah, kotak centang, bintang, dan sejenisnya) di tabel, daftar, wireframe, dan judul. Ganti dengan kata ("Sudah jadi", "Belum ada", "LULUS", "GAGAL") atau label teks seperti `[ikon kunci]`, `[ikon kalender]`. Di diagram alur pakai `->`, `<-`, atau `v`.

**Gaya bahasa**
- Bahasa Indonesia yang santai tetapi tetap akademis. Boleh memakai "kami", "aplikasi ini", "sebenarnya", "jadi", tetapi tetap rapi dan tidak memakai bahasa gaul.
- Tulis mengalir dalam paragraf. Bullet dan tabel dipakai hanya kalau memang cocok untuk perbandingan atau daftar langkah. Hindari bold di tengah kalimat dan pembuka template seperti "Penting untuk dicatat", "Secara keseluruhan", atau "Berikut adalah".
- Jelaskan istilah teknis dengan bahasa sehari-hari saat pertama muncul. Contoh: SQLite seperti file tabel kecil di dalam ponsel; API seperti pintu resmi layanan untuk program lain; RLS adalah aturan baris mana yang boleh diakses di database; payload adalah isi data yang dikirim.
- Judul bagian memakai titik dua, bukan tanda pisah. Contoh: "## 5. Jawaban Soal 4: Integrasi Generative AI (15 poin)".
- Angka, fakta, nama berkas, kode rujukan, dan penanda `[ISI ...]` tidak boleh berubah saat merapikan gaya.

**Pengecualian yang boleh**
- Data uji yang memang sengaja memuat emoji atau em dash, misalnya judul tugas pada TC-07 di `assets/ai_test_cases.json`, beserta kutipan outputnya di laporan evaluasi.

**Cara memeriksa dari root proyek (harus 0 untuk semua laporan):**

```powershell
python -c "import glob,io; files=['README.md','CLAUDE.md']+glob.glob('docs/**/*.md',recursive=True)+['hadir_kuliah/README.md']; [print(f, io.open(f,encoding='utf-8').read().count(chr(0x2014)), io.open(f,encoding='utf-8').read().count(chr(0x2013))) for f in files]"
```

Hasil yang diharapkan: semua 0. Pengecualiannya hanya `docs/04-ai/hasil-evaluasi-mode-simulasi.md` (dan versi gemini) yang boleh memuatnya pada data TC-07. Emoji dan ikon simbol juga harus 0; karakter non-ASCII yang wajar hanya kotak garis wireframe, huruf beraksen, dan simbol matematika umum seperti `<=` atau `>=`.

**Jika mengubah teks UI aplikasi** (misalnya menghapus em dash dari `lib/screens/**` atau `lib/widgets/**`): perbarui string yang diuji di `test/`, jalankan `flutter analyze` dan `flutter test`, lakukan `flutter build web --release`, lalu ambil ulang tangkapan layar di `docs/bukti/screenshots-web/` (saat ini 19 berkas; halaman panjang diambil beberapa bagian dari atas ke bawah) agar cocok dengan teks baru.
