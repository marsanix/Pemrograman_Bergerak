# Bukti Pengujian dan Tangkapan Layar: HadirKuliah

Folder ini menampung seluruh bukti untuk laporan UTS. Tangkapan layar yang sudah
ada di `screenshots-web/` adalah hasil nyata build web rilis (`flutter build web
--release`) yang dijalankan di Chrome headless berukuran 430 x 932, bukan
mockup. Bukti yang belum tersedia ditandai kotak centang kosong dan harus
dilengkapi kelompok.

## 1. Yang sudah tersedia

Tangkapan layar build web diambil ulang pada 16 Desember 2026 dari build
terbaru setelah penyederhanaan aplikasi (Beranda dan cuaca dihapus; tab sekarang
Jadwal, Tugas, Asisten AI, Pengaturan). Total ada 19 berkas yang mencakup
keempat tab, formulir, lembar bawah, serta bagian atas sampai bawah halaman
yang perlu digulir.

| Berkas | Isi | Sumber |
|--------|-----|--------|
| `screenshots-web/01a-jadwal.png` | Jadwal Kuliah (tab awal): daftar mata kuliah per hari, persentase dan status risiko | Build web, data contoh dummy |
| `screenshots-web/01b-detail-mata-kuliah.png` | Detail Mata Kuliah: info MK, statistik kehadiran, awal riwayat | Build web |
| `screenshots-web/01c-detail-mata-kuliah-bawah.png` | Detail Mata Kuliah bagian bawah: sisa riwayat dan tombol Catat Kehadiran | Build web |
| `screenshots-web/01d-lembar-catat-kehadiran.png` | Lembar bawah Catat Kehadiran: tanggal, lima status, catatan, tombol Simpan | Build web |
| `screenshots-web/01e-form-mata-kuliah.png` | Form Tambah Mata Kuliah sebelum disimpan | Build web |
| `screenshots-web/01f-form-mata-kuliah-validasi.png` | Form Tambah Mata Kuliah dengan pesan validasi wajib isi | Build web |
| `screenshots-web/02a-tugas-atas.png` | Tugas: filter dan kartu tugas (hitung mundur, prioritas, estimasi) | Build web |
| `screenshots-web/02b-tugas-bawah.png` | Tugas bagian bawah setelah digulir | Build web |
| `screenshots-web/02c-form-tugas.png` | Form Tambah Tugas | Build web |
| `screenshots-web/03a-asisten-ai-atas.png` | Asisten AI bagian atas: kartu pengantar, persetujuan, status kunci, Langkah 1 | Build web |
| `screenshots-web/03b-asisten-ai-pilih-tugas.png` | Asisten AI: lima tugas terpilih, slider waktu 2 jam, kartu transparansi, tombol Buat Rencana | Build web |
| `screenshots-web/03c-asisten-ai-pratinjau-data.png` | Asisten AI: pratinjau JSON payload anonim yang akan dikirim | Build web |
| `screenshots-web/03d-asisten-ai-prompt-sistem.png` | Asisten AI: teks prompt sistem dan aturan guardrail | Build web |
| `screenshots-web/03e-asisten-ai-hasil-atas.png` | Asisten AI hasil mode simulasi bagian atas: label sumber, ringkasan, alokasi waktu | Build web |
| `screenshots-web/03f-asisten-ai-hasil-bawah.png` | Asisten AI hasil bagian bawah: tips, peringatan, tombol, riwayat rencana | Build web |
| `screenshots-web/04a-pengaturan-provider-ai.png` | Pengaturan bagian Provider AI (Google Gemini aktif): mode simulasi offline, pilihan provider, kunci API, model, persetujuan | Build web |
| `screenshots-web/04b-pengaturan-openai-compatible.png` | Pengaturan bagian Provider AI dengan OpenAI-compatible aktif: preset DeepSeek dan OpenAI, Base URL, kunci API, nama model | Build web |
| `screenshots-web/04c-pengaturan-sinkronisasi-cloud.png` | Pengaturan bagian Sinkronisasi Cloud (Supabase): Project URL, anon key, ID perangkat anonim, tombol sinkronisasi, panduan persiapan | Build web |
| `screenshots-web/04d-pengaturan-data-privasi-dan-tentang.png` | Pengaturan bagian Data dan Privasi serta Tentang dan Sumber Data | Build web |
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
- [ ] Tangkapan layar tab Asisten AI saat memakai layanan AI setelah mengisi kunci dan menyalakan persetujuan. Hasil rencananya berlabel nama penyedia (Gemini AI, DeepSeek AI, atau OpenAI)
- [ ] Tangkapan layar Pengaturan saat provider OpenAI-compatible dipilih dan preset DeepSeek atau OpenAI terisi
- [ ] Tangkapan layar pratinjau "Lihat data yang dikirim ke AI" yang menunjukkan `[EMAIL]`, `[TELEPON]`, atau `[NOMOR_ID]` bila judul memuat data dummy tersebut
- [ ] Tangkapan layar pesan guardrail, misalnya judul tugas berisi kata "password" lalu diblokir
- [ ] Penilaian manual 1 sampai 5 pada tabel di `hasil-evaluasi-gemini.md` sudah diisi
- [ ] Opsional: tangkapan layar pesan error saat kunci salah, lalu tombol "Pakai Rencana Simulasi"

### D. Sinkronisasi Supabase (opsional, bila dijalankan)

- [ ] Skrip `lampiran/supabase-schema.sql` sudah dijalankan di proyek Supabase sendiri, dan Project URL yang diisi berbentuk `https://<id-proyek>.supabase.co` (disalin dari tombol Connect, bukan tautan `supabase.com/dashboard/...`)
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
