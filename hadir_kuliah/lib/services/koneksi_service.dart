import '../models/ai_provider.dart';
import 'ai_service.dart';
import 'koneksi_platform_stub.dart'
    if (dart.library.io) 'koneksi_platform_io.dart'
    if (dart.library.js_interop) 'koneksi_platform_web.dart';

/// Status koneksi jaringan perangkat ke host penyedia AI.
///
/// Pemeriksaan ini hanya menilai ketersediaan jaringan, bukan validitas kunci
/// API atau izin akses ke layanan AI.
enum StatusKoneksi {
  /// Pemeriksaan koneksi sedang berjalan.
  memeriksa,

  /// Jaringan tersedia; di Android/VM host penyedia juga berhasil dijangkau
  /// lewat soket TCP, di browser berdasarkan `navigator.onLine`.
  online,

  /// Tidak ada koneksi internet atau host penyedia tidak dapat dijangkau.
  offline,
}

/// Tanda tangan fungsi pemeriksaan koneksi yang bisa diganti saat pengujian.
typedef CekKoneksi = Future<bool> Function(Uri target, Duration batasWaktu);

/// Memasang pendengar event perubahan koneksi; mengembalikan fungsi pelepas.
typedef PasangPemantau = void Function() Function(
    void Function() onPerubahan);

/// Layanan pemeriksaan koneksi ke penyedia AI.
class KoneksiService {
  final Duration batasWaktu;
  final CekKoneksi _cek;
  final PasangPemantau _pasangPemantau;

  KoneksiService({
    Duration? batasWaktu,
    CekKoneksi? cekKoneksi,
    PasangPemantau? pasangPemantau,
  })  : batasWaktu = batasWaktu ?? const Duration(seconds: 4),
        _cek = cekKoneksi ?? cekKoneksiPerangkat,
        _pasangPemantau = pasangPemantau ?? pasangPemantauKoneksi;

  /// Alamat host penyedia AI yang akan diperiksa.
  ///
  /// Gemini memakai host generativelanguage.googleapis.com, sedangkan provider
  /// OpenAI-compatible memakai host dari Base URL (misalnya api.deepseek.com).
  static Uri targetProvider(AiProvider provider, String baseUrl) {
    if (provider.isGemini) {
      return Uri.parse(AiService.endpointDasarGemini);
    }
    final uri = Uri.tryParse(baseUrl.trim());
    if (uri != null && uri.host.isNotEmpty) return uri;
    return Uri.parse(kDefaultBaseUrlOpenAi);
  }

  /// True bila host penyedia AI dapat dijangkau.
  Future<bool> cekKoneksi(Uri target) async {
    try {
      return await _cek(target, batasWaktu);
    } catch (_) {
      return false;
    }
  }

  /// Memasang pemantau perubahan koneksi (event browser di web, no-op di
  /// platform lain). Mengembalikan fungsi untuk melepas pemantau.
  void Function() pasangPemantau(void Function() onPerubahan) =>
      _pasangPemantau(onPerubahan);
}
