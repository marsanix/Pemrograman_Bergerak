import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_exception.dart';
import '../core/validators.dart';

/// Ringkasan hasil sinkronisasi.
class SyncResult {
  final int courses;
  final int attendance;
  final int tasks;
  final DateTime waktu;

  const SyncResult({
    required this.courses,
    required this.attendance,
    required this.tasks,
    required this.waktu,
  });
}

/// Klien sinkronisasi cadangan ke Supabase (REST/PostgREST).
///
/// Sumber: Supabase - https://supabase.com/docs/guides/api
/// Tabel yang dipakai: `hk_courses`, `hk_attendance`, `hk_tasks`
/// (lihat `docs/supabase-schema.sql`). Setiap baris diberi `device_id`
/// anonim agar kebijakan RLS dapat membatasi data per perangkat.
///
/// Strategi: "local-first, cloud backup". Data selalu ditulis ke SQLite dulu;
/// fungsi ini hanya mengunggah (upsert) salinan ke cloud saat pengguna meminta.
class SupabaseService {
  static const String sumber = 'Supabase REST API (https://supabase.com/docs/guides/api)';

  final http.Client _client;
  SupabaseService({http.Client? client}) : _client = client ?? http.Client();

  Future<SyncResult> unggah({
    required String url,
    required String publishableKey,
    required String deviceId,
    required List<Map<String, Object?>> courses,
    required List<Map<String, Object?>> attendance,
    required List<Map<String, Object?>> tasks,
  }) async {
    // Tautan dashboard (https://supabase.com/dashboard/project/<id>) dirapikan
    // otomatis menjadi Project URL API (https://<id>.supabase.co).
    final base = normalkanSupabaseUrl(url);
    if (base.isEmpty || publishableKey.trim().isEmpty) {
      throw const AppException('Konfigurasi Supabase belum lengkap.');
    }
    final uri = Uri.tryParse(base);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const AppException(
          'Project URL Supabase tidak valid. Contoh: https://abcdefghijklm.supabase.co');
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      throw const AppException('Project URL Supabase harus diawali https://');
    }
    if (uri.host == 'supabase.com' || uri.host.endsWith('.supabase.com')) {
      throw const AppException(
        'URL yang dimasukkan adalah alamat dashboard Supabase, bukan Project URL. '
        'Salin Project URL dari tombol Connect (atau Project Settings), bentuknya https://<id-proyek>.supabase.co',
      );
    }
    final host = uri.host.toLowerCase();
    final lokal =
        host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
    if (!lokal && !host.contains('.')) {
      throw const AppException(
          'Project URL Supabase tidak valid. Contoh: https://abcdefghijklm.supabase.co');
    }

    try {
      await _kirimTabel(
          base, 'hk_courses', publishableKey.trim(), deviceId, courses);
      await _kirimTabel(
          base, 'hk_attendance', publishableKey.trim(), deviceId, attendance);
      await _kirimTabel(
          base, 'hk_tasks', publishableKey.trim(), deviceId, tasks);
      return SyncResult(
        courses: courses.length,
        attendance: attendance.length,
        tasks: tasks.length,
        waktu: DateTime.now(),
      );
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const AppException(
        'Sinkronisasi melebihi batas waktu. Periksa koneksi lalu coba lagi.',
        isNetwork: true,
      );
    } catch (e) {
      throw AppException(
        'Tidak dapat terhubung ke Supabase. Periksa koneksi internet dan Project URL '
        '(bentuknya https://<id-proyek>.supabase.co, bukan tautan dashboard). '
        'Bila di browser, coba juga aplikasi Android karena sebagian browser memblokir permintaan lintas domain.',
        isNetwork: true,
        detail: '$e',
      );
    }
  }

  Future<void> _kirimTabel(
    String base,
    String tabel,
    String publishableKey,
    String deviceId,
    List<Map<String, Object?>> rows,
  ) async {
    if (rows.isEmpty) return;
    final uri = Uri.parse('$base/rest/v1/$tabel?on_conflict=id');
    final res = await _client
        .post(
          uri,
          headers: {
            'apikey': publishableKey,
            'Authorization': 'Bearer $publishableKey',
            'Content-Type': 'application/json',
            'Prefer': 'resolution=merge-duplicates,return=minimal',
            'x-device-id': deviceId,
          },
          body: jsonEncode(rows),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final pelanggaranRls = res.body.contains('42501') ||
          res.body.toLowerCase().contains('row-level security');
      if (res.statusCode == 401 && pelanggaranRls) {
        throw AppException(
          'Akses Supabase ditolak kebijakan RLS pada tabel $tabel (kode 401). '
          'Baris dengan ID yang sama mungkin dimiliki perangkat lain atau header '
          'x-device-id tidak cocok. Periksa kebijakan RLS dan ID perangkat.',
          detail: 'HTTP ${res.statusCode}: ${_potong(res.body, 300)}',
        );
      }
      throw AppException(
        pesanErrorHttp(res.statusCode, tabel),
        detail: 'HTTP ${res.statusCode}: ${_potong(res.body, 300)}',
      );
    }
  }

  static String pesanErrorHttp(int status, String tabel) {
    if (status == 401 || status == 403) {
      return 'Akses Supabase ditolak (kode $status) pada tabel $tabel. '
          'Periksa Publishable Key dan kebijakan RLS.';
    }
    if (status == 404) {
      return 'Tabel "$tabel" belum ada di Supabase (kode 404). '
          'Jalankan skrip SQL di docs/supabase-schema.sql.';
    }
    if (status == 400 || status == 409 || status == 422) {
      return 'Data ditolak Supabase (kode $status) pada tabel $tabel. '
          'Pastikan skema tabel sesuai dengan dokumentasi.';
    }
    if (status >= 500) {
      return 'Server Supabase sedang bermasalah (kode $status). Coba lagi nanti.';
    }
    return 'Sinkronisasi gagal (kode $status) pada tabel $tabel.';
  }

  static String _potong(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}...';
}
