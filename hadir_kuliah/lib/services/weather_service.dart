import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_exception.dart';

/// Data cuaca ringkas dari Open-Meteo (https://open-meteo.com).
class WeatherInfo {
  final double temperatureC;
  final int weatherCode;
  final int precipitationProbability; // persen, 0-100
  final String description;
  final String recommendation;
  final bool isRainy;
  final DateTime fetchedAt;
  final String locationLabel;

  const WeatherInfo({
    required this.temperatureC,
    required this.weatherCode,
    required this.precipitationProbability,
    required this.description,
    required this.recommendation,
    required this.isRainy,
    required this.fetchedAt,
    required this.locationLabel,
  });

  Map<String, Object?> toJson() => {
        'temperatureC': temperatureC,
        'weatherCode': weatherCode,
        'precipitationProbability': precipitationProbability,
        'description': description,
        'recommendation': recommendation,
        'isRainy': isRainy,
        'fetchedAt': fetchedAt.toIso8601String(),
        'locationLabel': locationLabel,
      };

  static WeatherInfo? fromJsonString(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      final m = jsonDecode(json) as Map<String, dynamic>;
      return WeatherInfo(
        temperatureC: (m['temperatureC'] as num?)?.toDouble() ?? 0,
        weatherCode: (m['weatherCode'] as num?)?.toInt() ?? 0,
        precipitationProbability:
            (m['precipitationProbability'] as num?)?.toInt() ?? 0,
        description: (m['description'] ?? '').toString(),
        recommendation: (m['recommendation'] ?? '').toString(),
        isRainy: m['isRainy'] == true,
        fetchedAt: DateTime.tryParse((m['fetchedAt'] ?? '').toString()) ??
            DateTime.now(),
        locationLabel: (m['locationLabel'] ?? '').toString(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Klien API cuaca publik Open-Meteo.
///
/// Sumber data: Open-Meteo (https://open-meteo.com), gratis untuk penggunaan
/// non-komersial, tanpa API key. Lisensi data: CC BY 4.0.
/// Koordinat default: sekitar Kampus Ragunan, Jakarta Selatan.
class WeatherService {
  static const String sumber = 'Open-Meteo (https://open-meteo.com)';
  static const String lokasiDefault = 'Jakarta Selatan';

  final http.Client _client;
  final double latitude;
  final double longitude;

  WeatherService({
    http.Client? client,
    this.latitude = -6.31,
    this.longitude = 106.82,
  }) : _client = client ?? http.Client();

  /// Mengambil data cuaca saat ini + prakiraan hujan harian.
  /// Melempar [AppException] dengan pesan berbahasa Indonesia bila gagal.
  Future<WeatherInfo> ambilCuaca() async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,weather_code',
      'daily': 'precipitation_probability_max',
      'timezone': 'Asia/Jakarta',
      'forecast_days': '1',
    });

    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        throw AppException(
          'Layanan cuaca sedang bermasalah (kode ${res.statusCode}). '
          'Data terakhir yang tersimpan tetap ditampilkan.',
          detail: 'HTTP ${res.statusCode}',
        );
      }
      final data = jsonDecode(res.body);
      if (data is! Map<String, dynamic> ||
          data['current'] is! Map<String, dynamic>) {
        throw const AppException('Format data cuaca tidak dikenali.');
      }
      final current = data['current'] as Map<String, dynamic>;
      final daily = data['daily'];
      final temperature = (current['temperature_2m'] as num?)?.toDouble();
      final code = (current['weather_code'] as num?)?.toInt();
      if (temperature == null || code == null) {
        throw const AppException('Data cuaca tidak lengkap dari server.');
      }

      var prob = 0;
      if (daily is Map<String, dynamic> &&
          daily['precipitation_probability_max'] is List &&
          (daily['precipitation_probability_max'] as List).isNotEmpty) {
        prob = ((daily['precipitation_probability_max'] as List).first as num?)
                ?.toInt() ??
            0;
      }
      return _susunInfo(
        temperature: temperature,
        code: code,
        precipitationProbability: prob.clamp(0, 100),
        fetchedAt: DateTime.now(),
      );
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const AppException(
        'Permintaan cuaca melebihi batas waktu. Menggunakan data terakhir bila ada.',
        isNetwork: true,
      );
    } on FormatException catch (e) {
      throw AppException('Format data cuaca tidak dikenali.', detail: e.message);
    } catch (e) {
      throw AppException(
        'Tidak dapat terhubung ke layanan cuaca. Periksa koneksi internet Anda.',
        isNetwork: true,
        detail: '$e',
      );
    }
  }

  WeatherInfo _susunInfo({
    required double temperature,
    required int code,
    required int precipitationProbability,
    required DateTime fetchedAt,
  }) {
    final desc = deskripsiKodeCuaca(code);
    final isRainy = _kodeHujan.contains(code) ||
        _kodeBadai.contains(code) ||
        precipitationProbability >= 60;
    final String rekomendasi;
    if (_kodeBadai.contains(code) || precipitationProbability >= 70) {
      rekomendasi =
          'Berpotensi hujan lebat. Jika kuliah Anda hybrid, pertimbangkan mengikuti kelas secara online.';
    } else if (isRainy || precipitationProbability >= 40) {
      rekomendasi =
          'Berpotensi hujan. Siapkan payung atau jas hujan bila kuliah tatap muka.';
    } else {
      rekomendasi = 'Cuaca cukup mendukung untuk kuliah tatap muka.';
    }
    return WeatherInfo(
      temperatureC: temperature,
      weatherCode: code,
      precipitationProbability: precipitationProbability,
      description: desc,
      recommendation: rekomendasi,
      isRainy: isRainy,
      fetchedAt: fetchedAt,
      locationLabel: lokasiDefault,
    );
  }

  static const Set<int> _kodeHujan = {
    51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82,
  };
  static const Set<int> _kodeBadai = {95, 96, 99};

  /// Memetakan kode cuaca WMO (yang dipakai Open-Meteo) ke bahasa Indonesia.
  static String deskripsiKodeCuaca(int code) {
    if (code == 0) return 'Cerah';
    if (code == 1) return 'Sebagian besar cerah';
    if (code == 2) return 'Berawan sebagian';
    if (code == 3) return 'Mendung';
    if (code == 45 || code == 48) return 'Berkabut';
    if (code >= 51 && code <= 57) return 'Gerimis';
    if (code >= 61 && code <= 67) return 'Hujan';
    if (code >= 71 && code <= 77) return 'Salju';
    if (code >= 80 && code <= 82) return 'Hujan lokal';
    if (code == 85 || code == 86) return 'Hujan salju';
    if (code >= 95 && code <= 99) return 'Badai petir';
    return 'Cuaca tidak diketahui';
  }
}
