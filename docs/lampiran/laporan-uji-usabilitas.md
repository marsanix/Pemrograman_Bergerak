# Laporan Uji Usabilitas: HadirKuliah

> STATUS: TEMPLATE, BELUM DIISI.
> Dokumen ini disiapkan sebagai format pelaporan. Angka dan temuan di bawah
> wajib diisi oleh kelompok setelah pengujian dilakukan dengan minimal 5
> responden nyata memakai `instrumen-uji-usabilitas.md` dan
> `lembar-skoring-sus.csv`. Jangan menyalin angka contoh mana pun ke laporan
> akhir sebelum benar-benar diuji.

## 1. Ringkasan Pelaksanaan

| Item | Keterangan |
|------|------------|
| Tanggal pengujian | `[isi]` |
| Tempat atau media | `[isi, misalnya tatap muka di kampus, Google Meet, atau membagikan tautan build web]` |
| Platform yang diuji | `[build web Chrome atau perangkat Android, sebutkan perangkat dan versi Android]` |
| Jumlah responden | `[isi, minimal 5]` |
| Penguji | `[isi nama anggota]` |
| Instrumen | `docs/lampiran/instrumen-uji-usabilitas.md`, berisi skenario T1-T6, kuesioner SUS 10 butir, dan wawancara |
| Data yang dipakai | Data contoh dummy bawaan aplikasi, tanpa data pribadi asli |
| Persetujuan responden | Sesuai Lembar Persetujuan Responden. Dokumentasikan di `[foto, tangkapan layar, atau catatan]` |

Cara aplikasi diakses responden, pilih yang dipakai lalu tulis di sini. Untuk
web: `flutter build web`, lalu hasilnya dihosting atau dibuka lewat
`[URL hosting atau localhost]`. Untuk Android: `flutter build apk`, lalu
dipasang di perangkat `[model]`.

## 2. Profil Responden (anonim)

| Kode | Angkatan atau semester | Pengalaman aplikasi sejenis | Perangkat | Kode sesi |
|------|------------------------|-----------------------------|-----------|-----------|
| R1 | | | | |
| R2 | | | | |
| R3 | | | | |
| R4 | | | | |
| R5 | | | | |

Jumlah responden: `[n]` orang. Seluruh responden adalah mahasiswa
`[program studi]`.

## 3. Hasil Skenario Tugas

### 3.1 Tingkat keberhasilan per tugas

Tabel ini diisi dari lembar observasi. Rumus tingkat keberhasilan adalah
(berhasil + 0,5 x dibantu) dibagi jumlah responden, lalu dikali 100 persen.

| Tugas | Deskripsi singkat | Berhasil | Dibantu | Gagal | Tingkat keberhasilan | Rata-rata waktu |
|-------|-------------------|----------|---------|-------|----------------------|-----------------|
| T1 | Catat kehadiran lewat Detail Mata Kuliah | | | | `__ persen` | `__ detik` |
| T2 | Tambah mata kuliah baru | | | | `__ persen` | `__ detik` |
| T3 | Tambah tugas baru | | | | `__ persen` | `__ detik` |
| T4 | Tandai tugas selesai | | | | `__ persen` | `__ detik` |
| T5 | Buat rencana AI mode simulasi dari semua tugas aktif | | | | `__ persen` | `__ detik` |
| T6 | Aktifkan mode simulasi offline, buka Asisten AI, lihat keterangan status offline dan tombol nonaktif | | | | `__ persen` | `__ detik` |

### 3.2 Catatan kesulitan per tugas

| Tugas | Kesulitan yang teramati | Kutipan komentar responden |
|-------|-------------------------|----------------------------|
| T1 | | |
| T2 | | |
| T3 | | |
| T4 | | |
| T5 | | |
| T6 | | |

## 4. Hasil Kuesioner SUS

Salin nilai Q1 sampai Q10 tiap responden (skala 1 sampai 5) ke
`lembar-skoring-sus.csv`, lalu tulis hasilnya di sini.

| Responden | Total ganjil | Total genap | Skor SUS |
|-----------|--------------|-------------|----------|
| R1 | | | |
| R2 | | | |
| R3 | | | |
| R4 | | | |
| R5 | | | |
| Rata-rata | | | `__` |

- Skor SUS rata-rata: `[isi]` dari 100.
- Interpretasi menurut Sauro dan Lewis (2016): `[Excellent, Good, Above average, Poor, atau Awful]`.
  Acuannya, rata-rata industri 68 dan skor 80,3 ke atas termasuk grade A atau excellent.
- Rentang skor terendah sampai tertinggi: `[isi]`.

Contoh cara menulis interpretasi: skor 78 berarti aplikasi dinilai di atas
rata-rata, tetapi masih ada temuan pada tugas T2 yang perlu diperbaiki.

## 5. Temuan Kualitatif dari Wawancara dan Observasi

| No | Temuan | Sumber (responden atau tugas) | Kategori (positif atau masalah) | Tingkat keparahan (rendah, sedang, tinggi) |
|----|--------|-------------------------------|---------------------------------|---------------------------------------------|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |
| 4 | | | | |
| 5 | | | | |

Ringkasan jawaban pertanyaan terbuka:

1. Bagian paling mudah dan paling membingungkan: `[isi]`
2. Pemahaman persentase kehadiran dan sisa toleransi: `[isi, berapa responden yang paham]`
3. Rasa aman memasukkan data tugas: `[isi]`
4. Pemahaman perbedaan hasil layanan AI (Gemini/DeepSeek) dan Mode Simulasi: `[isi]`
5. Kegunaan saat offline: `[isi, berapa responden yang setuju aplikasi tetap berguna]`
6. Saran perbaikan utama: `[isi, urutkan dari yang paling sering muncul]`

## 6. Prioritas Perbaikan

| Prioritas | Perbaikan yang diusulkan | Dasar temuan | Status tindak lanjut |
|-----------|--------------------------|--------------|----------------------|
| P1 (tinggi) | | | Sudah atau belum, sebutkan alasannya |
| P2 (sedang) | | | Sudah atau belum, sebutkan alasannya |
| P3 (rendah) | | | Sudah atau belum, sebutkan alasannya |

## 7. Keterbatasan Pengujian

`[isi, misalnya jumlah responden terbatas 5 orang dan semuanya dari satu program studi, pengujian terutama pada build web Chrome, belum menguji pembaca layar, data dummy sehingga belum menguji beban data besar]`

## 8. Kesimpulan Uji Usabilitas

`[isi 2 sampai 3 kalimat: skor SUS, tingkat keberhasilan tugas, temuan utama, dan apakah aplikasi layak dilanjutkan dengan perbaikan tertentu]`

## Daftar Bukti yang Perlu Dilampirkan

- [ ] Lembar persetujuan responden (dokumentasi): `docs/bukti/usabilitas/persetujuan/...`
- [ ] Lembar jawaban SUS terisi (pindaian, foto, atau CSV): `docs/bukti/usabilitas/sus/R1...R5`
- [ ] Lembar observasi skenario tugas: `docs/bukti/usabilitas/observasi/...`
- [ ] Tangkapan layar saat pengujian bila daring: `docs/bukti/usabilitas/sesi/...`
- [ ] Berkas `lembar-skoring-sus.csv` yang sudah terisi: `docs/bukti/usabilitas/lembar-skoring-sus-terisi.csv`
