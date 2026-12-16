/// Validasi input pengguna untuk form (mengembalikan pesan error atau null).
library;

class Validators {
  static String? wajib(
    String? value, {
    String label = 'Kolom',
    int min = 1,
    int max = 120,
  }) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$label wajib diisi.';
    if (v.length < min) return '$label minimal $min karakter.';
    if (v.length > max) return '$label maksimal $max karakter.';
    return null;
  }

  static String? namaMataKuliah(String? value) =>
      wajib(value, label: 'Nama mata kuliah', min: 3, max: 60);

  static String? kodeMataKuliah(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Kode mata kuliah wajib diisi.';
    if (!RegExp(r'^[A-Za-z0-9._ -]{2,12}$').hasMatch(v)) {
      return 'Kode 2-12 karakter (huruf, angka, titik, strip).';
    }
    return null;
  }

  static String? namaDosen(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null; // opsional
    if (v.length > 60) return 'Nama dosen maksimal 60 karakter.';
    return null;
  }

  static String? angkaRentang(
    String? value, {
    required String label,
    required int min,
    required int max,
  }) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$label wajib diisi.';
    final n = int.tryParse(v);
    if (n == null) return '$label harus berupa angka bulat.';
    if (n < min || n > max) return '$label harus antara $min dan $max.';
    return null;
  }

  static String? jam(String? value) {
    final v = (value ?? '').trim();
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(v)) {
      return 'Format jam harus HH:MM (contoh 08:30).';
    }
    return null;
  }

  static String? catatan(String? value, {int max = 240}) {
    final v = (value ?? '').trim();
    if (v.length > max) return 'Catatan maksimal $max karakter.';
    return null;
  }

  /// Validasi umum untuk judul tugas.
  static String? judulTugas(String? value) =>
      wajib(value, label: 'Judul tugas', min: 3, max: 100);

  /// Validasi Base URL provider AI bergaya OpenAI (wajib diisi).
  /// Mengizinkan http untuk model lokal (localhost, 127.0.0.1, 10.0.2.2).
  static String? baseUrlAi(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) {
      return 'Base URL wajib diisi. Contoh: https://api.deepseek.com';
    }
    final uri = Uri.tryParse(v);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Base URL tidak valid. Contoh: https://api.deepseek.com';
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return 'Base URL harus diawali http:// atau https://';
    }
    final host = uri.host.toLowerCase();
    final lokal =
        host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
    if (!lokal && !host.contains('.')) {
      return 'Base URL tidak valid. Contoh: https://api.deepseek.com';
    }
    return null;
  }

  /// Validasi Project URL Supabase (opsional; mengembalikan null bila kosong).
  /// Menolak alamat dashboard `https://supabase.com/dashboard/...` dengan
  /// pesan yang menjelaskan cara menyalin Project URL yang benar.
  static String? urlSupabase(String? value) {
    final v = normalkanSupabaseUrl(value ?? '');
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Project URL tidak valid. Salin dari dashboard Supabase, contoh: https://abcdefghijklm.supabase.co';
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return 'Project URL harus diawali https://';
    }
    if (uri.host == 'supabase.com' || uri.host.endsWith('.supabase.com')) {
      return 'Itu alamat dashboard atau situs Supabase, bukan Project URL. Buka tombol Connect (atau Project Settings), lalu salin Project URL yang bentuknya https://<id-proyek>.supabase.co';
    }
    if (!uri.host.contains('.')) {
      return 'Project URL tidak valid. Contoh: https://abcdefghijklm.supabase.co';
    }
    return null;
  }

  /// Validasi untuk URL (opsional). Mengembalikan null bila kosong.
  static String? urlOpsional(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri == null || !uri.hasScheme || !uri.host.contains('.')) {
      return 'URL tidak valid. Contoh: https://contoh.supabase.co';
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return 'URL harus diawali http:// atau https://';
    }
    return null;
  }
}

/// Merapikan Project URL Supabase yang diketik pengguna.
///
/// Tautan dashboard seperti `https://supabase.com/dashboard/project/<id>`
/// diubah otomatis menjadi Project URL API `https://<id>.supabase.co`.
/// Garis miring di ujung dibuang, dan URL tanpa skema diberi `https://`.
String normalkanSupabaseUrl(String input) {
  var v = input.trim();
  if (v.isEmpty) return '';
  if (!v.contains('://')) v = 'https://$v';
  final uri = Uri.tryParse(v);
  if (uri != null) {
    final host = uri.host.toLowerCase();
    if (host == 'supabase.com' ||
        host == 'www.supabase.com' ||
        host == 'app.supabase.com') {
      final seg = uri.pathSegments;
      final i = seg.indexOf('project');
      if (i >= 0 && i + 1 < seg.length) {
        final ref = seg[i + 1].trim();
        if (RegExp(r'^[a-z0-9]{6,}$', caseSensitive: false).hasMatch(ref)) {
          return 'https://$ref.supabase.co';
        }
      }
    }
  }
  return v.replaceAll(RegExp(r'/+$'), '');
}
