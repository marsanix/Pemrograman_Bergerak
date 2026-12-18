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

/// Layanan pemeriksaan koneksi ke penyedia AI.
class KoneksiService {
  final Duration batasWaktu;
  final CekKoneksi _cek;

  KoneksiService({Duration? batasWaktu, CekKoneksi? cekKoneksi})
      : batasWaktu = batasWaktu ?? const Duration(seconds: 4),
        _cek = cekKoneksi ?? cekKoneksiPerangkat;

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
}
