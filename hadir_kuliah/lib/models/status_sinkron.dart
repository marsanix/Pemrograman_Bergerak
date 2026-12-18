/// Status sinkronisasi cloud (Supabase) yang ditampilkan di layar Pengaturan.
enum StatusSinkronCloud {
  /// Project URL atau Publishable Key belum diisi sehingga cloud tidak siap.
  belumSiap,

  /// Koneksi internet untuk sinkronisasi sedang diperiksa.
  memeriksa,

  /// Tidak ada koneksi internet atau mode simulasi offline aktif.
  offline,

  /// Perubahan lokal sedang diunggah ke Supabase.
  menyinkronkan,

  /// Tersinkron dan siap dipakai (termasuk siap menerima unggahan otomatis).
  siap,

  /// Sinkronisasi terakhir gagal karena kesalahan server atau akses.
  gagal,
}
