# Bukti Pengujian dan Tangkapan Layar: HadirKuliah

Folder ini menampung seluruh bukti untuk laporan UTS. Tangkapan layar yang sudah
ada di `screenshots-web/` adalah hasil nyata build web rilis (`flutter build web
--release`) yang dijalankan di Chrome headless berukuran 430 x 932, bukan
mockup. Bukti yang belum tersedia ditandai kotak centang kosong dan harus
dilengkapi kelompok.

## 1. Yang sudah tersedia

Tangkapan layar build web diambil dari build rilis terbaru. Bagian Pengaturan
diambil ulang pada 17 Desember 2026 setelah konfigurasi AI dipindah ke
`lib/core/app_config.dart` dan status koneksi ditambahkan; bagian Asisten AI
diambil ulang pada 18 Desember 2026 setelah pratinjau payload, teks prompt, dan
baris status kunci API dihapus. Tangkapan layar 03g, 04a, dan 04c diambil ulang
pada 18 Desember 2026 setelah sinkron otomatis dan status cloud Supabase
ditambahkan; 04a dan 04c diambil ulang setelah card Data & Privasi dan Tentang &
Sumber Data dihapus serta card Tentang menjadi Tentang Aplikasi (04d dihapus).
Pada 19 Desember 2026 mode simulasi di layar Asisten AI dihapus: 03a, 03b, dan
03g diambil ulang; 03e dan 03f dihapus karena hasil rencana nyata menunggu kunci
API kelompok. Tab sekarang Jadwal, Tugas, Asisten AI,
Pengaturan. Total ada 14 berkas yang mencakup keempat tab, formulir, lembar
bawah, status offline, serta bagian atas sampai bawah halaman yang perlu
digulir.

| Berkas | Isi | Sumber |
|--------|-----|--------|
| `screenshots-web/01a-jadwal.png` | Jadwal Kuliah (tab awal): indikator Status internet: Online beserta keterangan mode online di bagian atas, daftar mata kuliah per hari, persentase dan status risiko | Build web, data contoh dummy |
| `screenshots-web/01b-detail-mata-kuliah.png` | Detail Mata Kuliah: info MK, statistik kehadiran, awal riwayat | Build web |
| `screenshots-web/01c-detail-mata-kuliah-bawah.png` | Detail Mata Kuliah bagian bawah: sisa riwayat dan tombol Catat Kehadiran | Build web |
| `screenshots-web/01d-lembar-catat-kehadiran.png` | Lembar bawah Catat Kehadiran: tanggal, lima status, catatan, tombol Simpan | Build web |
| `screenshots-web/01e-form-mata-kuliah.png` | Form Tambah Mata Kuliah sebelum disimpan | Build web |
| `screenshots-web/01f-form-mata-kuliah-validasi.png` | Form Tambah Mata Kuliah dengan pesan validasi wajib isi | Build web |
| `screenshots-web/02a-tugas-atas.png` | Tugas: indikator Status internet: Online beserta keterangan mode online di bagian atas, filter, dan kartu tugas (hitung mundur, prioritas, estimasi) | Build web |
| `screenshots-web/02b-tugas-bawah.png` | Tugas bagian bawah setelah digulir; indikator status internet tetap di atas | Build web |
| `screenshots-web/02c-form-tugas.png` | Form Tambah Tugas | Build web |
| `screenshots-web/03a-asisten-ai-atas.png` | Asisten AI bagian atas: kartu pengantar, sakelar konfirmasi "Saya setuju data tugas anonim dikirim ke penyedia AI" (tanpa persetujuan Asisten AI tidak dapat digunakan), Langkah 1 pilih tugas, Langkah 2 waktu belajar | Build web |
| `screenshots-web/03b-asisten-ai-pilih-tugas.png` | Asisten AI: lima tugas terpilih, slider waktu 2 jam, tombol Buat Rencana dengan AI nonaktif dan keterangan persetujuan belum aktif, tanpa tombol simulasi, riwayat kosong | Build web |
| `screenshots-web/03g-asisten-ai-status-offline.png` | Asisten AI saat offline: pita status offline yang menyebut sinkronisasi cloud tertunda, kotak keterangan status offline, kartu persetujuan, daftar tugas | Build web |
| `screenshots-web/04a-pengaturan-status-koneksi-ai.png` | Pengaturan: mode simulasi offline, kartu Status Koneksi & Konfigurasi AI (koneksi internet tersedia, kunci API belum dikonfigurasi sehingga Asisten AI belum dapat digunakan, tombol Periksa Koneksi Jaringan), kartu Sinkronisasi Cloud siap, card Tentang Aplikasi | Build web |
| `screenshots-web/04c-pengaturan-sinkronisasi-cloud.png` | Pengaturan bagian Sinkronisasi Cloud (Supabase) dan Tentang Aplikasi: status cloud siap dipakai dengan keterangan unggah otomatis setelah setiap perubahan, Project URL dari `app_config.dart`, ID perangkat anonim, tombol Sinkronkan Sekarang, serta informasi aplikasi tanpa card Data & Privasi | Build web |
| `../04-ai/hasil-evaluasi-mode-simulasi.md` dan `.json` | Hasil alat evaluasi AI untuk baseline simulasi lokal (14 kasus) | `dart run tool/ai_eval.dart --simulasi` |

## 2. Bukti yang masih harus dilengkapi

### A. Aplikasi berjalan di Android (wajib, Soal 3)

- [ ] `flutter build apk --release` berhasil. Simpan log atau tangkapan layar terminal di `bukti/build/apk-build-log.txt`
- [ ] APK terpasang dan berjalan di perangkat atau emulator Android. Sebutkan model dan versi Android
- [ ] Tangkapan layar Android: Jadwal, Detail mata kuliah beserta lembar catat kehadiran, Form mata kuliah dengan pesan validasi, Tugas, Form tugas, Asisten AI sebelum dan sesudah rencana, Pengaturan, pita Mode simulasi offline
- [ ] Opsional: tangkapan layar build web di Chrome

### B. Pengujian otomatis (bisa dijalankan ulang)

- [ ] Simpan keluaran `flutter analyze` ke `bukti/pengujian/analyze.txt`
- [ ] Simpan keluaran `flutter test` ke `bukti/pengujian/flutter-test.txt`
- [ ] Simpan keluaran build web ke `bukti/pengujian/build-web.txt`

### C. Evaluasi Generative AI (wajib, Soal 4; pilih Gemini dan/atau DeepSeek/OpenAI)

- [ ] Jalankan `dart run tool/ai_eval.dart` dengan kunci API Gemini. Hasilnya `../04-ai/hasil-evaluasi-gemini.md` dan `.json`
- [ ] (Disarankan) Jalankan juga dengan provider OpenAI-compatible: `dart run tool/ai_eval.dart --provider=openai --base-url=https://api.deepseek.com --model=deepseek-chat` memakai kunci DeepSeek. Hasilnya `../04-ai/hasil-evaluasi-deepseek.md` dan `.json`. Opsi OpenAI: `--base-url=https://api.openai.com/v1 --model=gpt-4o-mini` menghasilkan `../04-ai/hasil-evaluasi-openai.md` dan `.json`
- [ ] Tangkapan layar tab Asisten AI saat memakai layanan AI setelah mengisi kunci API di `lib/core/app_config.dart` (atau lewat `--dart-define`) dan menyalakan persetujuan. Hasil rencananya berlabel nama penyedia (Gemini AI, DeepSeek AI, atau OpenAI)
- [ ] Tangkapan layar Pengaturan yang menampilkan status koneksi ke penyedia AI (konfigurasi statis dari `lib/core/app_config.dart`) serta tangkapan layar status offline di Asisten AI
- [ ] Tangkapan layar pesan guardrail, misalnya judul tugas berisi kata "password" lalu diblokir
- [ ] Penilaian manual 1 sampai 5 pada tabel di `hasil-evaluasi-gemini.md` sudah diisi
- [ ] Opsional: tangkapan layar pesan error saat kunci salah beserta tombol "Coba Lagi"

### D. Sinkronisasi Supabase (opsional, bila dijalankan)

- [ ] Skrip `lampiran/supabase-schema.sql` sudah dijalankan di proyek Supabase sendiri, lalu Project URL (`https://<id-proyek>.supabase.co`) dan Publishable Key diisi di `hadir_kuliah/lib/core/app_config.dart` sebelum build (bukan di layar Pengaturan)
- [ ] Tangkapan layar pesan "Sinkronisasi berhasil" di Pengaturan
- [ ] Tangkapan layar tabel `hk_courses`, `hk_attendance`, dan `hk_tasks` di Supabase Table Editor
- [ ] Bila tidak dijalankan, tulis di laporan bahwa fitur sinkronisasi baru diuji dengan klien tiruan pada unit test dan belum diuji langsung karena tidak ada proyek Supabase yang dibagikan

### E. Uji usabilitas (wajib, Soal 5)

- [ ] Bukti persetujuan responden (minimal 5 orang) di `bukti/usabilitas/persetujuan/`
- [ ] Lembar SUS terisi per responden di `bukti/usabilitas/sus/`
- [ ] Lembar observasi skenario T1-T6 di `bukti/usabilitas/observasi/`
- [ ] `lembar-skoring-sus.csv` yang sudah terisi di `bukti/usabilitas/lembar-skoring-sus-terisi.csv`
- [ ] Tangkapan layar sesi bila daring di `bukti/usabilitas/sesi/`
- [ ] Laporan `lampiran/laporan-uji-usabilitas.md` sudah terisi penuh

### F. Demo dan presentasi (Soal 6)

- [ ] Video presentasi 10 sampai 15 menit, setiap anggota menjelaskan bagiannya, diunggah ke YouTube Unlisted. Tautannya ditempel di laporan: `[TAUTAN VIDEO]`
- [ ] Laporan final diekspor ke PDF: `Laporan-UTS-HadirKuliah-[Kelompok].pdf`

## 3. Konvensi penamaan

Gunakan pola `NN-nama-layar.png`, huruf kecil, tanpa spasi. Untuk tangkapan
layar Android beri awalan `android-`, untuk web beri awalan `web-`. Contoh:
`android-01-jadwal.png`.

## 4. Catatan privasi bukti

- Jangan memasukkan nama, NIM, email, nomor telepon, atau kunci API asli pada
  tangkapan layar dan bukti lain. Sensor atau buramkan bila tidak sengaja
  tertangkap.
- Semua data pada aplikasi contoh adalah data fiktif atau dummy.
