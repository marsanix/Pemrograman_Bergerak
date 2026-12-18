/// Versi cadangan pemeriksaan koneksi untuk platform yang tidak dikenal.
/// Diapproksimasi selalu online agar fitur tidak terkunci tanpa alasan.
Future<bool> cekKoneksiPerangkat(Uri target, Duration batasWaktu) async => true;
