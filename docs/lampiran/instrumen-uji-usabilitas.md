# Instrumen Uji Usabilitas: HadirKuliah

Dokumen ini dipakai untuk melaksanakan uji usabilitas dengan minimal 5 responden
(sebaiknya 5 sampai 8 mahasiswa) sesuai Soal 5. Hasil yang terkumpul dituliskan
ke `docs/lampiran/laporan-uji-usabilitas.md`, dan skornya dihitung memakai
`docs/lampiran/lembar-skoring-sus.csv`.

Satu hal yang perlu diingat: pengujian hanya memakai data dummy yang disediakan
aplikasi (data contoh dummy sudah dimuat saat pertama kali dibuka) atau data fiktif
buatan responden. Jangan meminta responden memasukkan data pribadi asli seperti
NIM, email, nomor telepon, kata sandi, atau OTP ke dalam aplikasi.

## 1. Lembar Persetujuan Responden

Lembar ini dibacakan atau ditampilkan sebelum pengujian dimulai.

> Kami adalah kelompok mahasiswa mata kuliah Pemrograman Bergerak yang sedang
> mengevaluasi aplikasi HadirKuliah. Pengujian berlangsung sekitar 15 sampai 20
> menit dan bertujuan menilai kemudahan penggunaan aplikasi.
>
> Partisipasi bersifat sukarela dan Anda boleh berhenti kapan saja. Kami tidak
> mengumpulkan data pribadi. Lembar jawaban hanya memakai kode responden
> (R1, R2, dan seterusnya). Mohon jangan memasukkan nama, NIM, email, nomor
> telepon, atau kata sandi asli ke dalam aplikasi.
>
> Data yang kami catat adalah penilaian kuesioner, waktu penyelesaian tugas,
> serta catatan pengamatan dan komentar. Data itu hanya dipakai untuk laporan
> tugas kuliah. Dengan melanjutkan, Anda menyatakan setuju untuk berpartisipasi.
>
> Kode responden: R___   Tanggal: __________   Program studi dan angkatan: __________

## 2. Data Responden (tanpa identitas pribadi)

| Kode | Jenis kelamin (opsional) | Angkatan atau semester | Pengalaman pakai aplikasi sejenis | Perangkat yang dipakai |
|------|--------------------------|------------------------|-----------------------------------|------------------------|
| R1 | | | | |
| R2 | | | | |
| R3 | | | | |
| R4 | | | | |
| R5 | | | | |
| R6 (opsional) | | | | |

## 3. Skenario Tugas

Berikan aplikasi dalam keadaan data contoh sudah termuat. Data contoh ini muncul
sendiri saat aplikasi pertama dibuka, atau bisa dimuat ulang lewat Pengaturan.
Catat keberhasilan (berhasil, berhasil dengan bantuan, atau gagal) dan waktu
penyelesaiannya.

| No | Skenario | Langkah yang diharapkan | Kriteria berhasil | Waktu | Status |
|----|----------|-------------------------|-------------------|-------|--------|
| T1 | "Catat bahwa Anda menghadiri kuliah Algoritma dan Pemrograman hari ini secara tatap muka." | Tab Jadwal, ketuk kartu Algoritma dan Pemrograman, tombol Catat Kehadiran, pilih status, lalu Simpan | Riwayat bertambah menjadi 6 pertemuan dan persentase kehadiran berubah | ___ detik | |
| T2 | "Tambahkan mata kuliah baru: Kecerdasan Buatan (kode IF301), Senin 08:00 sampai 10:00, mode Hybrid." | Tab Jadwal, tombol Mata Kuliah, isi form, lalu Simpan Mata Kuliah | Mata kuliah muncul di kelompok hari Senin | ___ detik | |
| T3 | "Tambahkan tugas Presentasi kelompok untuk mata kuliah Pemrograman Bergerak, tenggat 2 hari lagi, estimasi 60 menit, prioritas Tinggi." | Tab Tugas, tombol Tugas, isi form, lalu Simpan Tugas | Tugas muncul di daftar dengan label prioritas Tinggi | ___ detik | |
| T4 | "Tandai tugas Rangkuman materi subnetting sebagai selesai." | Tab Tugas, centang kotak pada kartu tugas | Teks tugas dicoret dan statusnya "Selesai" | ___ detik | |
| T5 | "Minta Asisten AI menyusun rencana belajar 2 jam untuk semua tugas aktif." | Tab Asisten AI, nyalakan persetujuan, Pilih semua, lalu "Buat Rencana dengan Gemini/DeepSeek" (kunci API sudah dikonfigurasi) | Rencana AI tampil dengan alokasi waktu dan peringatan, riwayat rencana bertambah; bila kunci/persetujuan belum ada, tombol nonaktif dengan keterangan jelas | ___ detik | |
| T6 | "Nyalakan Mode simulasi offline di Pengaturan, lalu buka Asisten AI dan amati apa yang terjadi." | Tab Pengaturan, sakelar Mode simulasi offline, lalu tab Asisten AI | Pita kuning "Mode simulasi offline aktif" dan keterangan status offline muncul, lalu tombol rencana berubah menjadi "Buat Rencana (Offline)" dan nonaktif | ___ detik | |

Keterangan kolom Status: tulis B (berhasil), D (dibantu), atau G (gagal) untuk
tiap responden.

Lembar observasi diisi penguji untuk setiap responden.

| Kode | Tugas yang gagal atau dibantu | Kesalahan input yang terjadi | Reaksi atau komentar spontan | Waktu total |
|------|-------------------------------|------------------------------|------------------------------|-------------|
| R1 | | | | |
| R2 | | | | |
| R3 | | | | |
| R4 | | | | |
| R5 | | | | |

## 4. Kuesioner System Usability Scale (SUS) Versi Bahasa Indonesia

Petunjuk untuk responden: berikan penilaian 1 sampai 5 untuk setiap pernyataan
berdasarkan pengalaman Anda memakai aplikasi barusan. Arti nilainya: 1 sangat
tidak setuju, 2 tidak setuju, 3 netral, 4 setuju, 5 sangat setuju. Lingkari
angka yang dipilih.

| No | Pernyataan | 1 | 2 | 3 | 4 | 5 |
|----|-----------|---|---|---|---|---|
| Q1 | Saya ingin sering menggunakan aplikasi ini. | | | | | |
| Q2 | Saya merasa aplikasi ini terlalu rumit (tidak perlu sesulit ini). | | | | | |
| Q3 | Saya merasa aplikasi ini mudah digunakan. | | | | | |
| Q4 | Saya membutuhkan bantuan orang lain (atau teknisi) untuk dapat menggunakan aplikasi ini. | | | | | |
| Q5 | Saya merasa fitur-fitur aplikasi ini berjalan dengan baik dan konsisten. | | | | | |
| Q6 | Saya merasa terlalu banyak ketidakkonsistenan pada aplikasi ini. | | | | | |
| Q7 | Saya membayangkan sebagian besar orang akan cepat belajar menggunakan aplikasi ini. | | | | | |
| Q8 | Saya merasa aplikasi ini sangat membingungkan untuk digunakan. | | | | | |
| Q9 | Saya merasa sangat percaya diri saat menggunakan aplikasi ini. | | | | | |
| Q10 | Saya perlu belajar banyak hal terlebih dahulu sebelum bisa menggunakan aplikasi ini. | | | | | |

Kuesioner ini terjemahan bebas dari Brooke (1996). Skornya dihitung di
`lembar-skoring-sus.csv`.

## 5. Pertanyaan Terbuka

Pertanyaan ini diajukan sebagai wawancara singkat setelah semua tugas selesai.

1. Bagian mana yang paling mudah dan paling membingungkan? Mengapa?
2. Apakah Anda memahami informasi persentase kehadiran dan "sisa toleransi"?
   Coba jelaskan dengan kata-kata Anda sendiri.
3. Apakah Anda merasa aman memasukkan data tugas ke aplikasi ini? Apa alasannya?
4. Apakah Anda paham perbedaan hasil layanan AI (misalnya Gemini AI atau
   DeepSeek AI) pada Asisten AI, dan apakah pesan error serta tombol Coba Lagi mudah dipahami?
5. Jika jaringan mati (offline), apakah aplikasi masih berguna menurut Anda?
   Mengapa?
6. Saran perbaikan utama, maksimal 3.

| Kode | Jawaban ringkas atau temuan |
|------|-----------------------------|
| R1 | |
| R2 | |
| R3 | |
| R4 | |
| R5 | |

## 6. Cara Menghitung Skor SUS

Untuk setiap responden, langkahnya sebagai berikut.

1. Item ganjil (Q1, Q3, Q5, Q7, Q9): skor kontribusi sama dengan nilai dikurangi 1.
2. Item genap (Q2, Q4, Q6, Q8, Q10): skor kontribusi sama dengan 5 dikurangi nilai.
3. Jumlahkan semua kontribusi, lalu kalikan 2,5.

Rumus lengkapnya:

`SUS = ((Q1-1)+(Q3-1)+(Q5-1)+(Q7-1)+(Q9-1) + (5-Q2)+(5-Q4)+(5-Q6)+(5-Q8)+(5-Q10)) x 2,5`

Skor akhir adalah rata-rata SUS seluruh responden, dengan rentang 0 sampai 100.

Interpretasi umum menurut Sauro dan Lewis (2016): skor 80,3 ke atas termasuk
excellent (grade A). Skor 68 sampai 80,2 berada di atas rata-rata. Skor 51 sampai
67,9 termasuk poor, dan di bawah 51 termasuk buruk. Sebagai pembanding, skor
rata-rata industri yang sering dikutip adalah 68.

Contoh perhitungan: jawaban `[5, 2, 4, 1, 5, 2, 4, 1, 5, 1]` menghasilkan item
ganjil 4+3+4+3+4 = 18 dan item genap 3+4+3+4+4 = 18. Totalnya (18+18) x 2,5 = 90.
