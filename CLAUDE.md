# CLAUDE.md - Instruksi Kerja untuk Claude Code

> File ini adalah panduan tunggal untuk agen AI (Claude Code) agar dapat
> melanjutkan proyek UTS ini secara konsisten, cepat, dan tepat hingga selesai.
> Baca seluruh file ini sebelum mengubah apa pun.

## 1. Identitas proyek

- **Tugas:** UTS Pemrograman Bergerak (IF701/IF704), Informatika PJJ S1, Universitas Siber Asia, Ganjil 2026/2027. Kelompok 3 orang: `[Nama Anda]` (ketua/dev), Marsani (UI/UX & usabilitas), Rasyid (AI/backend & privasi).
- **Topik (pilihan 2):** Pencatatan kehadiran dan tugas untuk kuliah hybrid.
- **Nama aplikasi:** **HadirKuliah** - Flutter (Android + Chrome web), offline-first.
- **Fitur inti (3):** (1) Jadwal dan Presensi Hybrid, (2) Manajemen Tugas, (3) Asisten Rencana Belajar (Generative AI). Beranda dan cuaca sudah dihapus. Tab aplikasi: Jadwal, Tugas, Asisten AI, Pengaturan.
- **Fitur AI multi-provider:** Asisten Rencana Belajar tidak hanya memakai Gemini. Aplikasi mendukung lebih dari satu provider, yaitu (1) Google Gemini dan (2) penyedia yang API-nya kompatibel OpenAI (OpenAI-compatible), misalnya DeepSeek resmi (https://api.deepseek.com), OpenAI (https://api.openai.com/v1), OpenRouter, Groq, atau model lokal (Ollama/LM Studio). Provider, Base URL, kunci API, dan nama model disimpan statis di `lib/core/app_config.dart` (bisa ditimpa lewat `--dart-define=AI_PROVIDER=gemini|openai`). Layar Pengaturan hanya menampilkan status koneksi ke penyedia AI. Saat perangkat offline (tidak ada internet), Asisten AI tidak dapat digunakan dan aplikasi menampilkan keterangan status offline. Jangan menulis kode yang mengasumsikan AI selalu Gemini. Detail teknis ada di bagian 6 (konvensi kode) dan bagian 7 (kontrak fitur AI).
- **Soal ujian:** `UTS_Pemrograman-Bergerak_IF701-IF704_Ganjil2026-2027_Kelompok.pdf` (di root). Batas pengumpulan: 20 Desember 2026.
- **Bahasa:** UI, pesan error, komentar kode, dan SEMUA dokumen dalam **Bahasa Indonesia**. Nama identifier kode: Inggris sederhana atau Indonesia yang konsisten dengan kode yang ada. Gaya penulisan laporan wajib mengikuti bagian 11.

## 2. Peta folder

```
Sesi 8 - UTS/
├── UTS_..._Kelompok.pdf
├── CLAUDE.md / README.md
├── docs/
│   ├── laporan-uts-struktur-baru.md  # LAPORAN UTAMA (struktur baru 1-7: identitas, pendahuluan, jawaban seluruh soal, source code, bukti, pustaka, kesimpulan)
│   ├── laporan-uts.md                # draf lama dengan struktur 0-12 (tetap disimpan sebagai arsip)
│   ├── 04-ai/rancangan-prompt-dan-guardrail.md
│   ├── 04-ai/hasil-evaluasi-mode-simulasi.md|.json   (baseline lokal, 14/14 LULUS)
│   ├── 04-ai/hasil-evaluasi-gemini.md|.json          (dihasilkan dgn kunci Gemini - belum ada)
│   ├── 04-ai/hasil-evaluasi-deepseek.md|.json        (dihasilkan dgn kunci DeepSeek, provider openai - belum ada)
│   ├── 04-ai/hasil-evaluasi-openai.md|.json          (dihasilkan dgn kunci OpenAI, provider openai - belum ada)
│   ├── lampiran/{instrumen-uji-usabilitas.md, laporan-uji-usabilitas.md (template), lembar-skoring-sus.csv, supabase-schema.sql}
│   ├── wireframe/*.png (9 wireframe lo-fi, W1-W9)
│   └── bukti/{README.md, screenshots-web/*.png (14 berkas)}
└── hadir_kuliah/                  # proyek Flutter
    ├── lib/{core,models,data,services,state,screens,widgets}
    ├── test/ (5 berkas, 117 tes)  ├── tool/ai_eval.dart   ├── assets/ai_test_cases.json
    └── web/{sqflite_sw.js, sqlite3.wasm, index.html, manifest.json}
```

## 3. Status saat ini (terakhir diverifikasi 20 Des 2026)

**Selesai & terverifikasi**
- Aplikasi lengkap 4 tab (Jadwal, Tugas, Asisten AI, Pengaturan) + form/detail/sheet. Fitur inti ada tiga: Jadwal dan Presensi Hybrid, Manajemen Tugas, Asisten Rencana Belajar (Generative AI). Sinkronisasi Supabase opsional dan privasi/kendali data (ekspor, hapus, mode simulasi offline) adalah fitur pendukung, bukan fitur inti.
- SQLite lokal lintas platform (Android `sqflite`, web `sqflite_common_ffi_web`), SharedPreferences untuk pengaturan, seed data contoh dummy.
- Asisten AI dengan dua provider: Google Gemini dan OpenAI-compatible (DeepSeek resmi, OpenAI, OpenRouter, model lokal) lewat `AiProvider` di `lib/models/ai_provider.dart` + guardrail (RencanaSimulasi hanya untuk baseline alat evaluasi). Supabase REST (opsional).
- `flutter analyze` -> **No issues found**.
- `flutter test` -> **117/117 lulus** (12 + 21 + 39 + 36 + 9).
- `flutter build web --release` -> sukses; build web diuji di Chrome headless (4 tab tampil, catat kehadiran berjalan, tombol Buat Rencana tampil nonaktif saat persetujuan/kunci belum aktif). Tangkapan layar: `docs/bukti/screenshots-web/`.
- `dart run tool/ai_eval.dart --simulasi` -> 14/14 LULUS (baseline lokal, **bukan** Gemini).
- Dokumen: laporan utama (`docs/laporan-uts-struktur-baru.md`, struktur 1-7 sesuai permintaan kelompok, ditulis 20 Des 2026), draf lama `docs/laporan-uts.md`, rancangan AI, instrumen & template usabilitas, skema Supabase, `bukti/README.md`.
- Struktur laporan baru (20 Des 2026): `docs/laporan-uts-struktur-baru.md` berisi 1. Identitas kelompok dan kontribusi anggota; 2. Pendahuluan dan permasalahan; 3. Jawaban seluruh soal (3.1 informasi data dummy dan pernyataan penggunaan alat AI, 3.2 analisis masalah/pengguna/topik Soal 1, 3.3 desain UI/UX Soal 2, 3.4 implementasi Android Soal 3 termasuk cuplikan kode, tangkapan layar, dan saran bukti uji perangkat/emulator, 3.5 Integrasi Generative AI Soal 4 termasuk lampiran prompt/contoh input-output/evaluasi 14 kasus, 3.6 evaluasi pengguna dan UU PDP Soal 5, 3.7 demo dan presentasi Soal 6); 4. Source code (tautan GitHub https://github.com/marsanix/Pemrograman_Bergerak), berkas pendukung, konfigurasi utama; 5. Bukti pengujian dan tangkapan layar; 6. Daftar Pustaka; 7. Kesimpulan dan refleksi.
- Teks UI penyedia AI (20 Des 2026): semua teks pra-panggilan AI memakai sebutan umum "penyedia AI" atau "AI" dan tidak menyebut Gemini secara statis. Sakelar persetujuan berbunyi "Saya setuju data tugas anonim dikirim ke penyedia AI", tombol "Buat Rencana dengan AI", status di Pengaturan "kunci API penyedia AI ...". Nama penyedia asli (Gemini/DeepSeek/OpenAI) hanya muncul di label hasil dan riwayat dari `providerName` yang benar-benar dipakai dan di pesan error kode HTTP. Jangan menulis nama DeepSeek atau Gemini secara statis di teks UI umum. Tangkapan layar 03a, 03b, 03g, 04a, 04c diambil ulang; total tes 117 lulus.
- Gaya laporan (16 Des 2026): seluruh laporan dan dokumen ditulis ulang bebas em dash, en dash, serta emoji/ikon simbol (aturannya di bagian 11). Teks UI yang memuat em dash ikut dirapikan.
- Penyederhanaan aplikasi (16 Des 2026): fitur Beranda (dashboard) dan cuaca (Open-Meteo / `weather_service.dart`) dihapus agar source code lebih sederhana. Tab kini 4: Jadwal (tab awal), Tugas, Asisten AI, Pengaturan. Total tes turun dari 111 menjadi 102; lib 37 berkas sekitar 8.150 baris. Build web sudah dibuat ulang dan 19 tangkapan layar `docs/bukti/screenshots-web/` (semua tab dan bagian yang digulir) diambil ulang dari build terbaru.
- Perbaikan Supabase (16 Des 2026): `normalkanSupabaseUrl` dan `Validators.urlSupabase` di `lib/core/validators.dart` mengubah tautan dashboard (`https://supabase.com/dashboard/project/<id>`) menjadi Project URL API (`https://<id>.supabase.co`) dan menolak URL yang salah dengan pesan jelas. Dipakai di `SettingsRepository`, `SupabaseService.unggah`, dan layar Pengaturan.
- Multi-provider AI (16 Des 2026): selain Gemini, Asisten AI kini mendukung API kompatibel OpenAI (DeepSeek resmi lewat https://api.deepseek.com, OpenAI lewat https://api.openai.com/v1, OpenRouter, model lokal). Provider, Base URL, kunci, dan model dipilih di Pengaturan. Build web dan tangkapan layar (kini 19 berkas setelah Beranda/cuaca dihapus) sudah diperbarui.
- Konfigurasi Supabase statis (17 Des 2026): Project URL (bawaan `https://bvlnsdacxuumgsshozdu.supabase.co`) dan Publishable Key Supabase dipindah ke `lib/core/app_config.dart`; layar Pengaturan tidak lagi punya field isian Project URL/Anon key maupun tombol Simpan Konfigurasi, hanya status, ID perangkat, dan tombol Sinkronkan Sekarang. Publishable Key bawaan masih kosong dan perlu diisi kelompok; selama kosong `supabaseTerkonfigurasi` false dan tombol Sinkronkan nonaktif. Bisa ditimpa lewat `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`. Tes memakai override `SettingsRepository(supabaseUrl: ..., supabasePublishableKey: ...)` lewat `buatAppStateTes`. Wireframe W9, tangkapan layar `04c`/`04d`, dan dokumen terkait sudah disesuaikan.
- Konfigurasi AI statis dan status koneksi (17 Des 2026): provider (`aiProvider`), kunci API (`geminiApiKey`, `openaiApiKey`), Base URL (`openaiBaseUrl`), dan model (`geminiModel`, `openaiModel`) kini statis di `lib/core/app_config.dart` dan tidak disimpan lagi di SharedPreferences. Layar Pengaturan hanya menampilkan kartu Status Koneksi & Konfigurasi AI (online, offline, atau memeriksa; status kunci sudah/belum dikonfigurasi) dengan tombol Periksa Koneksi Jaringan, tanpa field isian, pilihan provider, atau tombol simpan/hapus kunci. `KoneksiService` (`lib/services/koneksi_service.dart` + `koneksi_platform_io/web.dart`) memeriksa soket host penyedia di Android/VM dan `navigator.onLine` di browser; pemeriksaan ini hanya menilai jaringan, bukan memvalidasi kunci API. Saat offline atau mode simulasi offline aktif, tombol Buat Rencana di Asisten AI nonaktif, `buatRencanaBelajar()` mengembalikan pesan status offline tanpa memanggil layanan AI, dan pita offline menjelaskan bahwa Asisten AI tidak dapat digunakan. `RencanaSimulasi` tetap menjadi cadangan saat online tanpa persetujuan atau kunci dan saat layanan gagal dengan error server; kegagalan jaringan menandai status offline. Tes memakai override `SettingsRepository(aiProvider: ..., geminiApiKey: ..., ...)` dan `KoneksiService(cekKoneksi: ...)` lewat `buatAppStateTes`. Total tes menjadi 105; build web, tangkapan layar (17 berkas: 03a, 03b, 03e, 03f, 03g, 04a, 04c, 04d diambil ulang; 03c dan 03d dihapus), wireframe W7/W9, laporan, README, dan dokumen terkait sudah disesuaikan.
- Teks otomatis pemeriksaan koneksi (19 Des 2026): keterangan di kartu Status Koneksi & Konfigurasi AI diperjelas bahwa koneksi diperiksa otomatis saat aplikasi dibuka, berkala tiap 30 detik, saat membuka tab, dan sebelum AI/sinkron; tombol Periksa Koneksi Jaringan hanya untuk memeriksa ulang manual. Perbaikan kecil salah ketik "local" menjadi "lokal" pada teks status cloud. Tangkapan layar 04a/04c diambil ulang, widget test diperbarui.
- Status internet realtime (19 Des 2026): `KoneksiService.pasangPemantau()` memasang listener event `online`/`offline`/`focus` window dan `visibilitychange` document di web (`koneksi_platform_web.dart` via `dart:js_interop`), no-op di Android/VM (`koneksi_platform_io.dart`/stub). Pemeriksaan web memakai fetch `no-cors` ke host penyedia karena `navigator.onLine` bisa tetap true saat WiFi mati. `AppState._mulaiPemantauanKoneksi()` memanggil pemantau saat init dan melepasnya di `tutup()`/`dispose()`; event memicu `periksaKoneksiAi()` seketika tanpa menunggu timer 30 detik. `StatusInternetBar` kini punya dua baris: judul status dan keterangan bahwa internet putus membuat aplikasi menjalani mode offline (data tetap lokal, AI dan sinkronisasi nonaktif) atau internet tersambung membuat aplikasi kembali ke mode online. Tes memakai parameter `pasangPemantau` di `buatAppStateTes`; diverifikasi di Chrome headless dengan `context.set_offline(true/false)` (status berubah seketika). Tangkapan layar 01a/02a/02b diambil ulang; total tes menjadi 117 (12 + 21 + 39 + 36 + 9).
- Indikator status internet di Jadwal dan Tugas (19 Des 2026): widget `StatusInternetBar` (`lib/widgets/status_internet_bar.dart`) ditambahkan di bagian atas `courses_screen.dart` dan `tasks_screen.dart`. Menampilkan Status internet: Online (hijau), Offline (kuning), Offline (mode simulasi offline), atau Memeriksa... (abu-abu), mengikuti `AppState.statusKoneksi`/`offlineTerdeteksi` yang diperbarui otomatis oleh pemeriksaan berkala. Tangkapan layar 01a, 02a, 02b diambil ulang; widget test memeriksa indikator di kedua tab dan saat offline. Dokumentasi disesuaikan.
- Asisten AI hanya provider AI (19 Des 2026): mode simulasi dihapus dari alur pengguna. `buatRencanaBelajar()` menolak lebih awal bila offline, persetujuan mati, atau kunci API kosong (semua 0 panggilan AI, `aiError` berisi pesan jelas); kegagalan provider/cuaca output/jaringan menampilkan kartu error dengan tombol Coba Lagi. `aiBisaSimulasi`, parameter `paksaSimulasi`, tombol "Buat Rencana (Mode Simulasi)"/"Tanpa Internet (Simulasi)", dan tombol "Pakai Rencana Simulasi" dihapus dari UI/state. `RencanaSimulasi` dipertahankan hanya untuk `tool/ai_eval.dart --simulasi` dan `ai_guardrails_test.dart`. Tombol Buat Rencana nonaktif kecuali online, consent aktif, kunci tersedia, dan ada tugas dipilih. Teks status AI di Pengaturan diubah menjadi "belum dapat digunakan" bila kunci kosong. Total tes menjadi 117 (widget test 9); tangkapan layar 03a, 03b, 03g, 04a, 04c diambil ulang, 03e/03f dihapus (14 berkas web), laporan dan dokumen AI disesuaikan.
- Penyederhanaan layar Pengaturan (18 Des 2026): card Data & Privasi (ekspor JSON, muat ulang data contoh, hapus semua data) dan card Tentang & Sumber Data dihapus dari `settings_screen.dart`. Card Tentang diganti menjadi "Tentang Aplikasi" yang hanya berisi nama, deskripsi singkat, versi, dan keterangan proyek UTS. Helper `_hapusSemuaData` dan import `flutter/services.dart` dihapus; method `buatEksporJson`, `muatUlangDataContoh`, `hapusSemuaData` tetap ada di `AppState` dan teruji unit. Tangkapan layar 04a dan 04c diambil ulang, 04d dihapus (total 16 berkas web), widget test memastikan card lama tidak muncul. Total tes tetap 115 lulus, `flutter analyze` bersih, build web sukses, laporan dan README disesuaikan.
- Kejujuran pesan status (18 Des 2026): pesan tombol di Pengaturan diganti dari "Terhubung ke penyedia AI Gemini" menjadi "Periksa Koneksi Jaringan" karena pemeriksaan hanya menguji jaringan. Kartu status memisahkan status jaringan dan status konfigurasi kunci API, menjelaskan bahwa validitas kunci belum diuji, dan menampilkan pesan berbeda untuk kunci sudah/belum dikonfigurasi. `buatRencanaBelajar()` memberi awalan "Mode simulasi lokal dipakai karena:" pada notice dan menyebut cara mengisi kunci (`geminiApiKey`/`openaiApiKey` di `app_config.dart` atau `--dart-define`).
- Penyederhanaan layar Asisten AI (18 Des 2026): bagian "Lihat data yang dikirim ke AI", "Lihat prompt sistem & aturan guardrail", dan baris status kunci API/Pengaturan dihapus dari `ai_planner_screen.dart` beserta `_KotakKode` dan callback `onBukaPengaturan`. Layar kini hanya berisi kartu pengantar, sakelar persetujuan, pemilihan tugas, waktu belajar, tombol Buat Rencana, hasil, dan riwayat. Pratinjau payload/prompt tidak lagi tampil di UI; guardrail (sanitizer, payload 7 field, validator) tetap berjalan di `ai_guardrails.dart` dan diuji. Wireframe W7 digambar ulang tanpa kartu transparansi; W9 tetap. Total tangkapan layar web menjadi 17 berkas; tes tetap 105 lulus, `flutter analyze` bersih, build web sukses.
- Sinkron otomatis dan status cloud (18 Des 2026): `AppState` memantau koneksi internet berkala tiap 30 detik (parameter `intervalCekKoneksi`; null menonaktifkan, dipakai di tes). Setiap mutasi lokal (simpan/hapus MK, catat/hapus kehadiran, simpan/ubah status/hapus tugas, muat ulang data contoh) memanggil `_jadwalkanSinkronOtomatis()` yang juga menandai `sync_pending` di SharedPreferences sehingga unggahan tertunda dilanjutkan setelah aplikasi dibuka ulang: data disimpan dulu ke SQLite lokal, lalu bila Supabase terkonfigurasi, bukan mode simulasi offline, dan status online, seluruh data diunggah di latar belakang lewat antrean tunggal. Bila offline, perubahan tertunda dan dikirim otomatis setelah koneksi kembali (pemeriksaan berkala atau `periksaKoneksiAi()`); kegagalan server menandai status gagal tanpa mengulang terus-menerus. ID baris dan `course_id` yang dikirim ke Supabase diberi awalan `device_id` lewat `idSinkron()` (`lib/core/sync_ids.dart`) agar data ber-ID tetap (`c1`-`c4`) antarperangkat tidak bentrok primary key. Model `StatusSinkronCloud` (`lib/models/status_sinkron.dart`: belumSiap, memeriksa, offline, menyinkronkan, siap, gagal) ditampilkan di kartu Sinkronisasi Cloud pada layar Pengaturan; teks pita offline juga menyebut sinkronisasi cloud tertunda. Total tes menjadi 115 (12 + 21 + 38 + 36 + 8); tangkapan layar web 03g, 04a, 04c diambil ulang, laporan/README/dokumen bukti disesuaikan.

**Belum selesai - WAJIB dikerjakan manusia/kelompok (tidak bisa diklaim selesai oleh agen tanpa bukti nyata)**
1. Jalankan evaluasi model AI nyata memakai kunci API sendiri, minimal salah satu: Gemini (`$env:GEMINI_API_KEY="…"; dart run tool/ai_eval.dart --provider=gemini --model=gemini-2.5-flash`), DeepSeek (`$env:OPENAI_API_KEY="…"; dart run tool/ai_eval.dart --provider=openai --base-url=https://api.deepseek.com --model=deepseek-chat`), atau OpenAI (`--provider=openai --base-url=https://api.openai.com/v1 --model=gpt-4o-mini`). Hasilnya `docs/04-ai/hasil-evaluasi-<gemini|deepseek|openai>.md/.json`. Isi tabel penilaian manual + ringkasan di `docs/laporan-uts-struktur-baru.md` bagian 3.5.5 dan lampiran bukti di 3.5.6.
2. Build & uji di perangkat/emulator Android (`flutter build apk --release`), ambil tangkapan layar sesuai checklist `docs/bukti/README.md` bagian 2A, perbarui tabel bagian 3.4.5, 5.3, dan 5.4 laporan. Sertakan tangkapan layar aplikasi di perangkat/emulator dan log `flutter run`.
3. Uji usabilitas ≥5 responden -> isi `docs/lampiran/laporan-uji-usabilitas.md`, CSV SUS, bukti di `docs/bukti/usabilitas/`, salin ringkasan ke laporan bagian 3.6.1.
4. (Opsional) Sinkronisasi Supabase end-to-end dengan proyek sendiri; tangkapan layar.
5. Isi placeholder di laporan: nama/NIM anggota, tautan video YouTube unlisted, tanggal & tanda tangan, akses repositori GitHub untuk dosen, ekspor PDF.
6. Simpan log `flutter analyze`, `flutter test`, `flutter build web/apk` ke `docs/bukti/pengujian/`.

## 4. Aturan yang TIDAK BOLEH dilanggar

1. **Jangan memfabrikasi hasil.** Jangan pernah menulis output model AI (Gemini, DeepSeek, OpenAI), skor SUS, tangkapan layar, atau hasil uji yang belum benar-benar dijalankan. Tandai `[ISI …]` / `[ ]` bila belum ada. Bedakan tegas "baseline simulasi lokal" vs "keluaran Gemini".
2. **Tidak ada data pribadi asli/kredensial/OTP** di kode, kasus uji, dokumen, atau tangkapan layar. Semua data uji dummy. Jangan pernah menuliskan kunci API AI atau service_role/secret key Supabase ke file/laporan. Pengecualian: Publishable Key Supabase (`sb_publishable_...`) memang dirancang publik dan disimpan di `lib/core/app_config.dart`.
3. **Guardrail AI tidak boleh dilemahkan** tanpa memperbarui tes & dokumen: consent default OFF; sanitizer (blokir kredensial/injection/bahaya; samarkan email/URL/telepon/NIM); payload hanya 7 field anonim (`id T1..Tn, kode_mk, judul, status, sisa_hari, estimasi_menit, prioritas`); validator output (taskId dikenal, alokasi ≤ estimasi, total ≤ tersedia, judul dari payload, disclaimer); tanpa fallback simulasi di UI (error + Coba Lagi); kunci API di header (`x-goog-api-key` untuk Gemini, `Authorization: Bearer` untuk OpenAI-compatible), bukan di URL; AI hanya dipanggil lewat `AiService.mintaTeksMentah`/`mintaRencana` dengan `AiProvider`, jangan panggil HTTP AI langsung dari UI.
4. **Offline-first:** SQLite lokal adalah sumber kebenaran; fitur jaringan tidak boleh menghalangi/menghapus data inti; setiap kegagalan jaringan harus punya pesan Indonesia + jalur cadangan.
5. **Jangan menghapus/mengganti tes agar lulus.** Perbaiki kode atau (bila ekspektasi tes keliru) jelaskan alasannya.
6. **Tanpa dependensi baru yang berat** (tanpa codegen/drift/riverpod/bloc) - jaga struktur sederhana agar mudah dipelajari (ini tugas kuliah). State: `ChangeNotifier` + `provider`. Jangan pakai paket yang tidak mendukung web.
7. **Android:** satu-satunya izin adalah `INTERNET`. Jangan menambah izin lain tanpa alasan & pembaruan tabel izin di laporan bagian 3.6.2.
8. Sumber API wajib dicantumkan (Gemini, DeepSeek, OpenAI/OpenAI-compatible, Supabase) di UI & laporan.
9. **Gaya penulisan laporan dan dokumen (rincian di bagian 11).** Dilarang memakai em dash (U+2014) atau en dash (U+2013), emoji, dan ikon simbol (centang, panah, kotak centang, bintang, dan sejenisnya) di tabel, daftar, wireframe, maupun judul. Pakai koma, titik, titik dua, tanda hubung biasa `-` untuk rentang angka ("30-300 menit"), kata status ("Sudah jadi", "Belum ada", "LULUS"), atau label teks seperti `[ikon kalender]`. Hindari gaya khas AI: bullet dan bold berlebihan, kalimat template berulang, judul berpola "Topik - Penjelasan". Tulis dengan bahasa Indonesia yang santai tetapi akademis dan jelaskan istilah teknis agar pembaca non-developer paham. Aturan ini juga berlaku untuk teks UI yang tampak di tangkapan layar.

## 5. Perintah penting

```powershell
cd hadir_kuliah
flutter pub get
flutter analyze                      # gate: 0 issue
flutter test                         # gate: semua lulus (saat ini 117)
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
flutter run -d chrome --dart-define=GEMINI_API_KEY=… --dart-define=SUPABASE_URL=… --dart-define=SUPABASE_PUBLISHABLE_KEY=…
flutter run -d chrome --dart-define=AI_PROVIDER=openai --dart-define=OPENAI_API_KEY=… --dart-define=OPENAI_BASE_URL=https://api.deepseek.com --dart-define=OPENAI_MODEL=deepseek-chat
```

## 6. Arsitektur & konvensi kode

- **Alur:** `screens/widgets` -> `context.watch/read<AppState>()` -> `AppState` -> `repositories` (SQLite) / `services` (HTTP) / `SettingsRepository` (SharedPreferences + `AppConfig`). Jangan memanggil SQL/HTTP langsung dari widget.
- **Supabase:** Project URL dan Publishable Key statis di `lib/core/app_config.dart` (`AppConfig.supabaseUrl`, `AppConfig.supabasePublishableKey`), bukan di SharedPreferences. `SettingsRepository` meneruskan nilainya (dengan `normalkanSupabaseUrl`) dan menerima override lewat konstruktor untuk keperluan tes. Jangan pernah menaruh service_role/secret key (`sb_secret_...`) di sini.
- **Konfigurasi AI:** provider, kunci API, Base URL, dan model AI statis di `lib/core/app_config.dart` (`AppConfig.aiProvider`, `geminiApiKey`, `geminiModel`, `openaiApiKey`, `openaiBaseUrl`, `openaiModel`; kunci API bawaan kosong). `SettingsRepository` meneruskan nilainya dan menerima override konstruktor (`aiProvider`, `geminiApiKey`, `geminiModel`, `openaiApiKey`, `openaiBaseUrl`, `openaiModel`) untuk tes. Jangan menyimpan kunci AI di SharedPreferences atau field isian Pengaturan.
- **Koneksi AI:** `KoneksiService` di `lib/services/koneksi_service.dart` memakai conditional import `koneksi_platform_io.dart` (Socket.connect ke host penyedia, batas 4 detik) dan `koneksi_platform_web.dart` (cek `navigator.onLine`, lalu fetch `GET` mode `no-cors` ke host penyedia lewat `dart:js_interop`; fetch gagal berarti offline karena `navigator.onLine` bisa tetap true walau WiFi mati). `AppState.statusKoneksi` bernilai `memeriksa`, `online`, atau `offline`; mode simulasi offline memaksa status offline. `AppState` menjalankan pemeriksaan berkala `intervalCekKoneksi` (bawaan 30 detik), ditambah saat init, saat membuka tab Asisten AI/Pengaturan, lewat tombol Periksa Koneksi Jaringan, dan sebelum `buatRencanaBelajar()`. Pemeriksaan ini hanya menilai jaringan, bukan validasi kunci API; jangan memberi pesan seolah API sudah terautentikasi. Tes menyuntik `KoneksiService(cekKoneksi: ...)` agar tidak memakai jaringan nyata.
- **Sinkronisasi otomatis:** jangan memanggil `SupabaseService.unggah` dari UI atau dari method CRUD selain lewat `AppState._jadwalkanSinkronOtomatis()`/`_unggahData()`. Antrean memakai satu future `_antreanSinkron`; kegagalan jaringan menyetel `_offlineTerdeteksi` dan `statusKoneksi=offline` lalu ditandai `_perluSinkronOtomatis` agar dicoba lagi saat online. `statusSinkronCloud` (`lib/models/status_sinkron.dart`) adalah sumber teks kartu Supabase di Pengaturan. Sinkronisasi tetap unggah saja (upsert); penghapusan lokal tidak menghapus baris Supabase karena role anon tidak punya hak DELETE.
- **Model:** kelas immutable `toMap/fromMap`, enum *enhanced* ber-`code` (nilai tersimpan di DB) + label Indonesia. DB snake_case; kolom `synced INTEGER 0/1`.
- **Tambah fitur = checklist:** model -> migrasi skema (`kDbVersion` + `onCreate`/`onUpgrade`) -> repository -> method `AppState` (kembalikan `String?` error, `null` = sukses; panggil `_muatUlangDanBeriTahu()`) -> UI -> tes unit/widget -> perbarui dokumen.
- **Error jaringan:** lempar `AppException(pesanIndonesia, isNetwork: …, detail: …)`; petakan status HTTP di service; UI menangkap dan menampilkan `InfoBox`/kartu error + aksi (Coba lagi / fallback). Jangan pernah `print` rahasia.
- **Tanggal/format:** pakai `lib/core/formatters.dart` (`tanggalPanjang`, `hitungMundur`, `dateKey`, `hariTersisa`, …). Jangan pakai locale database `intl` untuk format manual.
- **UI:** Material 3, `AppTheme.terang()`; komponen ulang di `widgets/common_widgets.dart` (`SectionHeader`, `EmptyState`, `InfoBox`, `Lencana*`, `tampilkanPesan`, `konfirmasi`). Semua teks Indonesia; tombol destruktif pakai dialog konfirmasi; status risiko tidak hanya lewat warna.
- **FAB:** selalu beri `heroTag` unik (beberapa tab hidup di `IndexedStack`).
- **Layout sempit:** hindari `Row` berisi `Text` tanpa `Expanded/Flexible/Wrap` (widget test memakai font Ahem yang lebar dan akan menangkap overflow).
- **Platform:** file khusus web/IO hanya lewat conditional import (`db_opener.dart`); logika inti harus pure Dart agar bisa diuji VM dan dipakai CLI `tool/ai_eval.dart`.
- **Tes widget:** SQLite harus memakai `databaseFactoryFfiNoIsolate` lewat `test/helpers/test_helpers.dart` (`buatAppStateTes(tanpaIsolate: true)`) di dalam `tester.runAsync`; `pumpAndSettle` tidak menunggu timer nyata.
- **Provider AI:** enum `AiProvider` (`gemini`, `openaiCompatible`) di `lib/models/ai_provider.dart`; `StudyPlan` menyimpan `providerName` dan `modelName`; label sumber memakai `labelSumberAi`/`labelSumberLengkap`. Konfigurasi berasal dari `AppConfig` (bisa ditimpa `--dart-define`): `AI_PROVIDER` (`gemini`/`openai`), `GEMINI_API_KEY`, `GEMINI_MODEL`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENAI_MODEL`. SharedPreferences hanya menyimpan `ai_consent`, `offline_simulation`, `device_id`, `last_sync_time`, `seeded_v1`, dan `sync_pending` (penanda perubahan lokal yang belum terunggah).

## 7. Fitur AI multi-provider: jangan rusak kontrak ini

- Pipeline: `periksaKoneksiAi()` -> cek persetujuan -> cek kunci API -> `siapkanPermintaanAi` (validasi + sanitasi + payload) -> `AiService.mintaTeksMentah`/`mintaRencana` -> `AiOutputValidator.validasi` -> `StudyPlan`. Saat offline (atau mode simulasi offline aktif), `buatRencanaBelajar()` mengisi `aiError` status offline dan tidak memanggil layanan AI. Saat online tanpa consent -> `aiError` persetujuan; tanpa kunci API -> `aiError` kunci belum dikonfigurasi; keduanya 0 panggilan AI. Kegagalan server/HTTP, output rusak, atau jaringan -> `aiError` + tombol Coba Lagi di UI; kegagalan jaringan menandai status offline. Tidak ada mode/fallback `RencanaSimulasi` di alur pengguna; kelas itu hanya dipakai `tool/ai_eval.dart --simulasi` dan unit test.
- Provider `gemini`: POST `https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent`, header `x-goog-api-key`, jawaban di `candidates[0].content.parts[].text`. Provider `openai`: POST `{baseUrl}/chat/completions`, header `Authorization: Bearer`, body `messages` (system = `kAiSystemPrompt`, user = payload), `response_format: {type: json_object}` (diulang sekali tanpa itu bila 400 menyebut response_format), jawaban di `choices[0].message.content`. Sanitizer, prompt, dan validator SAMA untuk kedua provider; keys tidak pernah di URL.
- Skema output (wajib sama di `kAiSystemPrompt`, validator, tes, `assets/ai_test_cases.json`, dokumen):
  `{"ringkasan":str, "jadwal":[{"taskId":"T1","alokasiMenit":int,"alasan":str}], "tips":[str], "peringatan":str}`
- Payload user: `{"tujuan":"rencana_belajar","waktu_tersedia_menit":int,"tugas":[{"id","kode_mk","judul","status","sisa_hari","estimasi_menit","prioritas"}]}`.
- `sisa_hari`: negatif = terlambat, 0 = <24 jam.
- Mengubah prompt/aturan -> perbarui `docs/04-ai/rancangan-prompt-dan-guardrail.md` dan jalankan ulang `tool/ai_eval.dart --simulasi` (dan Gemini bila ada kunci) agar bukti sinkron.
- Kasus uji berjumlah 14 (8 fungsional/edge lewat layanan AI, 4 guardrail lokal, 2 ketahanan lokal). Minimal 10 sesuai soal - jangan kurangi.

## 8. Peta dokumen (jika mengubah perilaku, perbarui yang relevan)

Laporan utama adalah `docs/laporan-uts-struktur-baru.md` (struktur 1-7). Perbarui laporan ini lebih dulu; samakan juga `docs/laporan-uts.md` bila perubahan menyentuh isi yang sama dan masih dipertahankan sebagai arsip.

| Perubahan | Dokumen yang diperbarui |
|-----------|--------------------------|
| Fitur/layar/alur UI/navigasi | laporan utama bagian 3.3 (wireframe, navigasi, offline-first), 3.4.1 (fitur inti), 4.2-4.3 (struktur dan berkas) |
| Skema DB / penyimpanan | laporan utama bagian 3.4.2 dan 4.3; `supabase-schema.sql` bila tabel sinkron berubah |
| Prompt/guardrail/AI | `docs/04-ai/rancangan-prompt-dan-guardrail.md`; laporan utama bagian 3.5; jalankan ulang `tool/ai_eval.dart --simulasi` (dan perintah Gemini/DeepSeek/OpenAI bila ada kunci) |
| Teks UI penyedia AI | laporan utama bagian 3.3, 3.4.5, 5.2; tangkapan layar terkait di `docs/bukti/screenshots-web/`; widget test |
| Izin Android | laporan utama bagian 3.6.2 |
| Privasi/data | laporan utama bagian 3.5.4 dan 3.6.3 |
| Dependensi/versi/perintah | laporan utama bagian 3.4.1, 4.4, 4.5; `README.md`; bagian 3 & 5 di file ini |
| Jumlah/isi tes | laporan utama bagian 5.1 (tabel rincian 117 tes) & bagian 3 file ini |
| Bukti/tangkapan layar | laporan utama bagian 3.4.5 dan 5; `docs/bukti/README.md` |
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
- Teks UI umum jangan menyebut penyedia tertentu ("Gemini" atau "DeepSeek"). Gunakan "penyedia AI" atau "AI"; nama penyedia asli hanya dari `state.namaPenyediaAiAktif` pada label hasil/riwayat (dari `providerName` yang benar-benar dipakai), bukan ditulis statis di kalimat persetujuan, tombol, atau status. Petunjuk konfigurasi boleh menyebut nama field (`geminiApiKey`, `openaiApiKey`) dan `--dart-define` karena itu nama nyata di `app_config.dart`.
- Konfigurasi AI dan Supabase sama-sama statis di `lib/core/app_config.dart`; layar Pengaturan hanya menampilkan status koneksi jaringan dan konfigurasi AI serta status Supabase. Tombol Periksa Koneksi Jaringan tidak memanggil API dan tidak memvalidasi kunci API. Kunci API AI bawaan harus kosong. Pemeriksaan koneksi di tes wajib memakai `KoneksiService(cekKoneksi: ...)` lewat `buatAppStateTes` agar tidak mencoba jaringan nyata; saat offline tombol Buat Rencana nonaktif dan `buatRencanaBelajar()` tidak memanggil layanan AI.
- Tes `buatAppStateTes` secara bawaan memakai konfigurasi Supabase kosong dan `intervalCekKoneksi: null` (tanpa timer) agar tes CRUD tidak memicu unggahan/jaringan atau timer tertunda; isi `supabaseUrl`/`supabasePublishableKey`/`supabaseClient` atau `intervalCekKoneksi` hanya pada tes sinkron. Setelah mutasi, tes yang memeriksa hasil sinkron otomatis wajib `await state.tungguSinkronOtomatis()`.
- Supabase mengembalikan HTTP 401 untuk key salah dan juga untuk pelanggaran RLS (`code 42501`). `SupabaseService` membedakan keduanya lewat isi body. ID baris cloud kini diberi awalan `device_id` (`idSinkron`) sehingga data contoh ber-ID tetap aman antarperangkat; baris lama tanpa awalan tetap dianggap milik perangkat lama dan tidak mengganggu unggahan baru.
- Supabase: konfigurasi statis di `lib/core/app_config.dart`, bukan di layar Pengaturan. Project URL harus alamat API `https://<id-proyek>.supabase.co`; tautan dashboard tetap dirapikan oleh `normalkanSupabaseUrl` di `lib/core/validators.dart`. Bila Publishable Key kosong, tombol Sinkronkan nonaktif dan `sinkronkanSekarang()` mengembalikan pesan "belum dikonfigurasi" yang menyebut `app_config.dart`. Bila sinkronisasi gagal setelah kunci diisi, baca pesannya: 404 berarti skrip `docs/lampiran/supabase-schema.sql` belum dijalankan, 401/403 berarti Publishable Key atau kebijakan RLS belum benar, dan error jaringan saat dibuka di browser bisa berarti diblokir CORS (coba build Android).

## 11. Gaya penulisan laporan dan dokumen (WAJIB)

Aturan ini berlaku untuk semua berkas di `docs/**/*.md`, `README.md`, `hadir_kuliah/README.md`, `CLAUDE.md`, dan template laporan di `hadir_kuliah/tool/ai_eval.dart` yang menghasilkan `docs/04-ai/hasil-evaluasi-*.md`.

**Karakter yang dilarang**
- Em dash (U+2014) dan en dash (U+2013) di prosa. Ganti dengan koma, titik, titik dua, tanda kurung, atau tanda hubung biasa `-`. Rentang angka memakai `-`, misalnya "30-300 menit", "T1-T6", "1-5".
- Emoji dan ikon simbol (centang, silang, panah, kotak centang, bintang, dan sejenisnya) di tabel, daftar, wireframe, dan judul. Ganti dengan kata ("Sudah jadi", "Belum ada", "LULUS", "GAGAL") atau label teks seperti `[ikon kunci]`, `[ikon kalender]`. Di diagram alur pakai `->`, `<-`, atau `v`.

**Gaya bahasa**
- Bahasa Indonesia yang santai tetapi tetap akademis. Boleh memakai "kami", "aplikasi ini", "sebenarnya", "jadi", tetapi tetap rapi dan tidak memakai bahasa gaul.
- Tulis mengalir dalam paragraf. Bullet dan tabel dipakai hanya kalau memang cocok untuk perbandingan atau daftar langkah. Hindari bold di tengah kalimat dan pembuka template seperti "Penting untuk dicatat", "Secara keseluruhan", atau "Berikut adalah".
- Jelaskan istilah teknis dengan bahasa sehari-hari saat pertama muncul. Contoh: SQLite seperti file tabel kecil di dalam ponsel; API seperti pintu resmi layanan untuk program lain; RLS adalah aturan baris mana yang boleh diakses di database; payload adalah isi data yang dikirim.
- Judul bagian memakai titik dua, bukan tanda pisah. Contoh: "### 3.5 Integrasi Generative AI (Soal 4, 15 poin)".
- Angka, fakta, nama berkas, kode rujukan, dan penanda `[ISI ...]` tidak boleh berubah saat merapikan gaya.

**Pengecualian yang boleh**
- Data uji yang memang sengaja memuat emoji atau em dash, misalnya judul tugas pada TC-07 di `assets/ai_test_cases.json`, beserta kutipan outputnya di laporan evaluasi.

**Cara memeriksa dari root proyek (harus 0 untuk semua laporan):**

```powershell
python -c "import glob,io; files=['README.md','CLAUDE.md']+glob.glob('docs/**/*.md',recursive=True)+['hadir_kuliah/README.md']; [print(f, io.open(f,encoding='utf-8').read().count(chr(0x2014)), io.open(f,encoding='utf-8').read().count(chr(0x2013))) for f in files]"
```

Hasil yang diharapkan: semua 0. Pengecualiannya hanya `docs/04-ai/hasil-evaluasi-mode-simulasi.md` (dan versi gemini) yang boleh memuatnya pada data TC-07. Emoji dan ikon simbol juga harus 0; karakter non-ASCII yang wajar hanya kotak garis wireframe, huruf beraksen, dan simbol matematika umum seperti `<=` atau `>=`.

**Jika mengubah teks UI aplikasi** (misalnya menghapus em dash dari `lib/screens/**` atau `lib/widgets/**`): perbarui string yang diuji di `test/`, jalankan `flutter analyze` dan `flutter test`, lakukan `flutter build web --release`, lalu ambil ulang tangkapan layar di `docs/bukti/screenshots-web/` (saat ini 14 berkas; halaman panjang diambil beberapa bagian dari atas ke bawah) agar cocok dengan teks baru.
