/// Exception umum untuk kegagalan layanan jaringan (cuaca, AI, sinkronisasi).
class AppException implements Exception {
  /// Pesan ramah pengguna (bahasa Indonesia) yang aman ditampilkan di UI.
  final String message;

  /// True bila penyebabnya jaringan (offline, timeout, gagal terhubung).
  final bool isNetwork;

  /// Detail teknis opsional untuk log/pengujian.
  final String? detail;

  const AppException(this.message, {this.isNetwork = false, this.detail});

  @override
  String toString() => detail == null ? 'AppException: $message' : 'AppException: $message ($detail)';
}
