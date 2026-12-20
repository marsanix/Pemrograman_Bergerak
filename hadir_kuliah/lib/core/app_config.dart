import '../models/ai_provider.dart';

/// Konfigurasi statis aplikasi yang dibaca saat build.
///
/// Project URL dan Publishable Key Supabase disimpan di sini sehingga tidak
/// perlu diisi atau diubah pengguna lewat layar Pengaturan. Konfigurasi
/// Asisten AI (provider, kunci API, Base URL, model) juga disimpan statis di
/// kelas ini. Semua nilai bawaan bisa ditimpa saat build dengan:
///
/// - `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`
/// - `--dart-define=AI_PROVIDER=gemini|openai`
/// - `--dart-define=GEMINI_API_KEY=... --dart-define=GEMINI_MODEL=gemini-2.5-flash`
/// - `--dart-define=OPENAI_API_KEY=... --dart-define=OPENAI_BASE_URL=https://api.deepseek.com --dart-define=OPENAI_MODEL=deepseek-chat`
///
/// Catatan keamanan: Publishable Key dari Supabase memang dirancang untuk
/// dipakai di sisi klien dan dilindungi oleh kebijakan RLS. Jangan pernah
/// mengisi service_role key atau secret key (`sb_secret_...`) di sini. Untuk
/// kunci API AI, jangan menulis kunci asli ke repositori; kosongkan nilai
/// bawaan dan isi lewat `--dart-define` saat build, atau isi langsung di
/// mesin pengembang bila aplikasi hanya dipakai untuk demo lokal.
class AppConfig {
  AppConfig._();

  /// Project URL API Supabase (bentuknya `https://<id-proyek>.supabase.co`).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://bvlnsdacxuumgsshozdu.supabase.co',
  );

  /// Publishable Key Supabase (diawali `sb_publishable_`).
  ///
  /// Isi string kosong di bawah dengan Publishable Key proyek Supabase Anda,
  /// atau berikan lewat `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    // defaultValue: 'sb_publishable_2n6KiyByIiChkouetM4xpQ_v5mTjsh3'
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ2bG5zZGFjeHV1bWdzc2hvemR1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTczNjM2MjYsImV4cCI6MjExMjkzOTYyNn0.Eg895Q5hCPtHBMySVfyCtmovVRXfr5K0NwE7DNV9FEQ'
  );

  /// True bila Project URL dan Publishable Key sudah terisi.
  static bool get supabaseTerkonfigurasi =>
      supabaseUrl.trim().isNotEmpty && supabasePublishableKey.trim().isNotEmpty;

  // ---------- Asisten AI (konfigurasi statis) ----------

  /// Provider AI aktif: `gemini` atau `openai` (OpenAI-compatible).
  static const String aiProvider = String.fromEnvironment(
    'AI_PROVIDER',
    // defaultValue: 'gemini',
    defaultValue: 'openai'
  );

  /// Kunci API Google Gemini. Kosong secara bawaan agar tidak ada kunci
  /// yang tersimpan di repositori.
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Nama model Gemini.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  /// Kunci API penyedia OpenAI-compatible (DeepSeek, OpenAI, OpenRouter, dll.).
  static const String openaiApiKey = String.fromEnvironment(
    'OPENAI_API_KEY', 
    defaultValue: 'ppe-sk-yCw8oN23YSSOw426C9E3AYcVqbLbNcEtm86hMxDjDbc');

  /// Base URL penyedia OpenAI-compatible tanpa garis miring di ujung.
  static const String openaiBaseUrl = String.fromEnvironment(
    'OPENAI_BASE_URL',
    // defaultValue: 'https://api.deepseek.com',
    defaultValue: 'https://coding-portal.premiumportal.id/api/v1',
  );

  /// Nama model penyedia OpenAI-compatible. Bila kosong, dipilih otomatis
  /// sesuai Base URL (deepseek-chat untuk DeepSeek, gpt-4o-mini untuk OpenAI).
  static const String openaiModel = String.fromEnvironment(
    'OPENAI_MODEL',
    defaultValue: 'deepseek-v4.1-flash'
    );

  /// Provider aktif dalam bentuk enum.
  static AiProvider get providerAi => AiProvider.fromCode(aiProvider.trim());

  /// Base URL bersih untuk provider OpenAI-compatible.
  static String get openaiBaseUrlBersih {
    final nilai = openaiBaseUrl.trim();
    final dasar = nilai.isEmpty ? kDefaultBaseUrlOpenAi : nilai;
    return dasar.replaceAll(RegExp(r'/+$'), '');
  }

  /// Model efektif untuk provider OpenAI-compatible.
  static String get openaiModelEfektif {
    final nilai = openaiModel.trim();
    return nilai.isEmpty ? modelBawaanOpenAi(openaiBaseUrlBersih) : nilai;
  }

  /// Kunci API untuk provider aktif.
  static String get aiApiKey =>
      providerAi.isGemini ? geminiApiKey.trim() : openaiApiKey.trim();

  /// True bila kunci API untuk provider aktif sudah terisi.
  static bool get aiTerkonfigurasi => aiApiKey.isNotEmpty;
}
