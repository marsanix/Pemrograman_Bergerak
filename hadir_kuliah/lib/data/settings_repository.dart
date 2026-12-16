import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/validators.dart';
import '../models/ai_provider.dart';

/// Konfigurasi kecil aplikasi (disimpan di SharedPreferences).
///
/// Catatan keamanan: pada demo ini API key tersimpan lokal di perangkat
/// (SharedPreferences/localStorage). Untuk produksi, kunci sebaiknya disimpan
/// di server (misalnya Supabase Edge Function) dan tidak dibundel ke aplikasi.
class SettingsRepository {
  static const _kAiConsent = 'ai_consent';
  static const _kAiProvider = 'ai_provider';
  static const _kGeminiKey = 'gemini_api_key';
  static const _kGeminiModel = 'gemini_model';
  static const _kOpenaiKey = 'openai_api_key';
  static const _kOpenaiBaseUrl = 'openai_base_url';
  static const _kOpenaiModel = 'openai_model';
  static const _kSupabaseUrl = 'supabase_url';
  static const _kSupabaseKey = 'supabase_anon_key';
  static const _kDeviceId = 'device_id';
  static const _kOfflineSim = 'offline_simulation';
  static const _kWeatherCache = 'weather_cache';
  static const _kWeatherCacheTime = 'weather_cache_time';
  static const _kLastSync = 'last_sync_time';
  static const _kSeeded = 'seeded_v1';

  static const String kDefaultGeminiModel = 'gemini-2.5-flash';

  /// Nilai awal opsional lewat `--dart-define` saat build/run.
  static const String _envAiProvider = String.fromEnvironment('AI_PROVIDER');
  static const String _envGeminiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _envGeminiModel =
      String.fromEnvironment('GEMINI_MODEL', defaultValue: kDefaultGeminiModel);
  static const String _envOpenaiKey = String.fromEnvironment('OPENAI_API_KEY');
  static const String _envOpenaiBaseUrl =
      String.fromEnvironment('OPENAI_BASE_URL');
  static const String _envOpenaiModel =
      String.fromEnvironment('OPENAI_MODEL');
  static const String _envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envSupabaseKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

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

  // ---------- Persetujuan & AI ----------
  bool get aiConsent => _p.getBool(_kAiConsent) ?? false;
  Future<void> setAiConsent(bool value) => _p.setBool(_kAiConsent, value);

  /// Provider aktif: pilihan pengguna di Pengaturan, lalu --dart-define
  /// AI_PROVIDER, bawaannya Gemini.
  AiProvider get aiProvider {
    final stored = (_p.getString(_kAiProvider) ?? '').trim();
    if (stored.isNotEmpty) return AiProvider.fromCode(stored);
    return AiProvider.fromCode(_envAiProvider.trim());
  }

  Future<void> setAiProvider(AiProvider value) =>
      _p.setString(_kAiProvider, value.code);

  // ----- Google Gemini -----

  /// Kunci API Gemini: prioritas dari pengaturan, lalu dari --dart-define.
  String get geminiApiKey {
    final stored = (_p.getString(_kGeminiKey) ?? '').trim();
    return stored.isNotEmpty ? stored : _envGeminiKey.trim();
  }

  bool get geminiKeyFromEnv => (_p.getString(_kGeminiKey) ?? '').trim().isEmpty &&
      _envGeminiKey.trim().isNotEmpty;
  Future<void> setGeminiApiKey(String value) =>
      _p.setString(_kGeminiKey, value.trim());

  String get geminiModel {
    final stored = (_p.getString(_kGeminiModel) ?? '').trim();
    if (stored.isNotEmpty) return stored;
    return _envGeminiModel.trim().isEmpty
        ? kDefaultGeminiModel
        : _envGeminiModel.trim();
  }

  Future<void> setGeminiModel(String value) {
    final v = value.trim();
    return _p.setString(_kGeminiModel, v.isEmpty ? kDefaultGeminiModel : v);
  }

  // ----- OpenAI-compatible (DeepSeek, OpenAI, OpenRouter, model lokal, dll.) -----

  String get openaiApiKey {
    final stored = (_p.getString(_kOpenaiKey) ?? '').trim();
    return stored.isNotEmpty ? stored : _envOpenaiKey.trim();
  }

  bool get openaiKeyFromEnv => (_p.getString(_kOpenaiKey) ?? '').trim().isEmpty &&
      _envOpenaiKey.trim().isNotEmpty;

  Future<void> setOpenaiApiKey(String value) =>
      _p.setString(_kOpenaiKey, value.trim());

  /// Base URL tanpa garis miring di ujung. Bawaan mengikuti --dart-define
  /// OPENAI_BASE_URL, lalu DeepSeek resmi (https://api.deepseek.com).
  String get openaiBaseUrl {
    final stored = (_p.getString(_kOpenaiBaseUrl) ?? '').trim();
    final nilai = stored.isNotEmpty ? stored : _envOpenaiBaseUrl.trim();
    final hasil = nilai.isEmpty ? kDefaultBaseUrlOpenAi : nilai;
    return hasil.replaceAll(RegExp(r'/+$'), '');
  }

  Future<void> setOpenaiBaseUrl(String value) =>
      _p.setString(_kOpenaiBaseUrl, value.trim());

  String get openaiModel {
    final stored = (_p.getString(_kOpenaiModel) ?? '').trim();
    if (stored.isNotEmpty) return stored;
    if (_envOpenaiModel.trim().isNotEmpty) return _envOpenaiModel.trim();
    return modelBawaanOpenAi(openaiBaseUrl);
  }

  Future<void> setOpenaiModel(String value) {
    final v = value.trim();
    return _p.setString(
      _kOpenaiModel,
      v.isEmpty ? modelBawaanOpenAi(openaiBaseUrl) : v,
    );
  }

  // ----- Ringkasan provider aktif (dipakai AppState & UI) -----

  String get aiApiKey =>
      aiProvider.isGemini ? geminiApiKey : openaiApiKey;
  bool get aiKeyFromEnv =>
      aiProvider.isGemini ? geminiKeyFromEnv : openaiKeyFromEnv;
  String get aiModel => aiProvider.isGemini ? geminiModel : openaiModel;
  String get aiBaseUrl => aiProvider.isGemini ? '' : openaiBaseUrl;

  // ---------- Supabase ----------
  /// Project URL API Supabase (bukan tautan dashboard). Tautan dashboard
  /// yang mungkin tersimpan dari versi lama dirapikan otomatis menjadi
  /// `https://<id-proyek>.supabase.co`.
  String get supabaseUrl {
    final stored = (_p.getString(_kSupabaseUrl) ?? '').trim();
    return normalkanSupabaseUrl(stored.isNotEmpty ? stored : _envSupabaseUrl);
  }

  bool get supabaseKeyFromEnv => (_p.getString(_kSupabaseKey) ?? '').trim().isEmpty &&
      _envSupabaseKey.trim().isNotEmpty;
  String get supabaseAnonKey {
    final stored = (_p.getString(_kSupabaseKey) ?? '').trim();
    return stored.isNotEmpty ? stored : _envSupabaseKey.trim();
  }

  Future<void> setSupabaseConfig(String url, String anonKey) async {
    await _p.setString(_kSupabaseUrl, normalkanSupabaseUrl(url));
    await _p.setString(_kSupabaseKey, anonKey.trim());
  }

  bool get supabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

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

  // ---------- Cache cuaca ----------
  String? get weatherCacheJson => _p.getString(_kWeatherCache);
  DateTime? get weatherCacheTime {
    final s = _p.getString(_kWeatherCacheTime);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> saveWeatherCache(String json, DateTime time) async {
    await _p.setString(_kWeatherCache, json);
    await _p.setString(_kWeatherCacheTime, time.toIso8601String());
  }

  Future<void> clearWeatherCache() async {
    await _p.remove(_kWeatherCache);
    await _p.remove(_kWeatherCacheTime);
  }

  // ---------- Sinkronisasi ----------
  DateTime? get lastSyncTime {
    final s = _p.getString(_kLastSync);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> setLastSyncTime(DateTime time) =>
      _p.setString(_kLastSync, time.toIso8601String());

  // ---------- Data contoh ----------
  bool get seeded => _p.getBool(_kSeeded) ?? false;
  Future<void> setSeeded(bool value) => _p.setBool(_kSeeded, value);

  /// Mengosongkan seluruh pengaturan (dipakai saat "Hapus semua data").
  Future<void> resetAll() async {
    await _p.clear();
  }
}
