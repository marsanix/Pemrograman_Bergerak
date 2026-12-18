import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import '../core/validators.dart';
import '../models/ai_provider.dart';

/// Konfigurasi kecil aplikasi (disimpan di SharedPreferences) dan jembatan
/// ke konfigurasi statis [AppConfig].
///
/// Konfigurasi Supabase dan penyedia AI dibaca dari [AppConfig] sehingga
/// pengguna tidak perlu mengetik kunci API di layar Pengaturan. Parameter
/// konstruktor di bawah hanya dipakai untuk pengujian agar tes tidak
/// bergantung pada isi berkas `app_config.dart`.
class SettingsRepository {
  static const _kAiConsent = 'ai_consent';
  static const _kDeviceId = 'device_id';
  static const _kOfflineSim = 'offline_simulation';
  static const _kLastSync = 'last_sync_time';
  static const _kSeeded = 'seeded_v1';
  static const _kSyncPending = 'sync_pending';

  static const String kDefaultGeminiModel = 'gemini-2.5-flash';

  final String? _supabaseUrlOverride;
  final String? _supabasePublishableKeyOverride;
  final String? _aiProviderOverride;
  final String? _geminiApiKeyOverride;
  final String? _geminiModelOverride;
  final String? _openaiApiKeyOverride;
  final String? _openaiBaseUrlOverride;
  final String? _openaiModelOverride;

  SettingsRepository({
    String? supabaseUrl,
    String? supabasePublishableKey,
    String? aiProvider,
    String? geminiApiKey,
    String? geminiModel,
    String? openaiApiKey,
    String? openaiBaseUrl,
    String? openaiModel,
  })  : _supabaseUrlOverride = supabaseUrl,
        _supabasePublishableKeyOverride = supabasePublishableKey,
        _aiProviderOverride = aiProvider,
        _geminiApiKeyOverride = geminiApiKey,
        _geminiModelOverride = geminiModel,
        _openaiApiKeyOverride = openaiApiKey,
        _openaiBaseUrlOverride = openaiBaseUrl,
        _openaiModelOverride = openaiModel;

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    final p = _prefs;
    if (p == null) {
      throw StateError('SettingsRepository.init() belum dipanggil.');
    }
    return p;
  }

  // ---------- Persetujuan AI ----------
  bool get aiConsent => _p.getBool(_kAiConsent) ?? false;
  Future<void> setAiConsent(bool value) => _p.setBool(_kAiConsent, value);

  // ---------- Konfigurasi AI statis (lib/core/app_config.dart) ----------

  /// Provider aktif: nilai `AI_PROVIDER` di [AppConfig], bawaannya Gemini.
  AiProvider get aiProvider =>
      AiProvider.fromCode((_aiProviderOverride ?? AppConfig.aiProvider).trim());

  // ----- Google Gemini -----
  String get geminiApiKey =>
      (_geminiApiKeyOverride ?? AppConfig.geminiApiKey).trim();

  String get geminiModel {
    final nilai = (_geminiModelOverride ?? AppConfig.geminiModel).trim();
    return nilai.isEmpty ? kDefaultGeminiModel : nilai;
  }

  // ----- OpenAI-compatible (DeepSeek, OpenAI, OpenRouter, model lokal, dll.) -----

  String get openaiApiKey =>
      (_openaiApiKeyOverride ?? AppConfig.openaiApiKey).trim();

  /// Base URL tanpa garis miring di ujung.
  String get openaiBaseUrl {
    final nilai =
        (_openaiBaseUrlOverride ?? AppConfig.openaiBaseUrl).trim();
    final dasar = nilai.isEmpty ? kDefaultBaseUrlOpenAi : nilai;
    return dasar.replaceAll(RegExp(r'/+$'), '');
  }

  String get openaiModel {
    final nilai = (_openaiModelOverride ?? AppConfig.openaiModel).trim();
    return nilai.isEmpty ? modelBawaanOpenAi(openaiBaseUrl) : nilai;
  }

  // ----- Ringkasan provider aktif (dipakai AppState & UI) -----

  String get aiApiKey => aiProvider.isGemini ? geminiApiKey : openaiApiKey;
  String get aiModel => aiProvider.isGemini ? geminiModel : openaiModel;
  String get aiBaseUrl => aiProvider.isGemini ? '' : openaiBaseUrl;

  // ---------- Supabase (konfigurasi statis di lib/core/app_config.dart) ----------
  /// Project URL API Supabase (bukan tautan dashboard). Tautan dashboard
  /// dirapikan otomatis menjadi `https://<id-proyek>.supabase.co`.
  String get supabaseUrl => normalkanSupabaseUrl(
      (_supabaseUrlOverride ?? AppConfig.supabaseUrl).trim());

  /// Publishable Key Supabase dari [AppConfig] (bisa ditimpa lewat
  /// `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`).
  String get supabasePublishableKey =>
      (_supabasePublishableKeyOverride ?? AppConfig.supabasePublishableKey)
          .trim();

  bool get supabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  // ---------- Perangkat (ID anonim, bukan data pribadi) ----------
  Future<String> getOrCreateDeviceId() async {
    final existing = _p.getString(_kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    const chars = 'abcdef0123456789';
    final rnd = Random.secure();
    final buffer = StringBuffer('dev-');
    for (var i = 0; i < 24; i++) {
      buffer.write(chars[rnd.nextInt(chars.length)]);
    }
    final id = buffer.toString();
    await _p.setString(_kDeviceId, id);
    return id;
  }

  // ---------- Sakelar simulasi offline ----------
  bool get offlineSimulation => _p.getBool(_kOfflineSim) ?? false;
  Future<void> setOfflineSimulation(bool value) =>
      _p.setBool(_kOfflineSim, value);

  // ---------- Sinkronisasi ----------
  DateTime? get lastSyncTime {
    final s = _p.getString(_kLastSync);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> setLastSyncTime(DateTime time) =>
      _p.setString(_kLastSync, time.toIso8601String());

  /// True bila ada perubahan lokal yang belum berhasil diunggah ke Supabase.
  /// Disimpan agar unggahan otomatis dilanjutkan setelah aplikasi dibuka ulang.
  bool get syncPending => _p.getBool(_kSyncPending) ?? false;
  Future<void> setSyncPending(bool value) => _p.setBool(_kSyncPending, value);

  // ---------- Data contoh ----------
  bool get seeded => _p.getBool(_kSeeded) ?? false;
  Future<void> setSeeded(bool value) => _p.setBool(_kSeeded, value);

  /// Mengosongkan seluruh pengaturan (dipakai saat "Hapus semua data").
  Future<void> resetAll() async {
    await _p.clear();
  }
}
