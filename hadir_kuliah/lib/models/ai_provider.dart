import 'study_plan.dart';

/// Penyedia layanan AI yang didukung aplikasi.
///
/// - [gemini]: Google Gemini REST API (`generativelanguage.googleapis.com`).
/// - [openaiCompatible]: endpoint gaya OpenAI Chat Completions
///   (`{baseUrl}/chat/completions` dengan header `Authorization: Bearer`).
///   Cocok untuk DeepSeek resmi (https://api.deepseek.com), OpenAI
///   (https://api.openai.com/v1), OpenRouter, Groq, atau model lokal
///   (Ollama/LM Studio) lewat Base URL yang diisi pengguna.
enum AiProvider {
  gemini(
    'gemini',
    'Google Gemini',
    'gemini-2.5-flash',
    '',
  ),
  openaiCompatible(
    'openai',
    'OpenAI-compatible',
    'deepseek-chat',
    kDefaultBaseUrlOpenAi,
  );

  const AiProvider(this.code, this.label, this.defaultModel, this.defaultBaseUrl);

  final String code;
  final String label;
  final String defaultModel;
  final String defaultBaseUrl;

  bool get isGemini => this == AiProvider.gemini;

  static AiProvider fromCode(String? code) =>
      code == 'openai' ? AiProvider.openaiCompatible : AiProvider.gemini;
}

/// Base URL bawaan untuk provider OpenAI-compatible (contoh: DeepSeek resmi).
const String kDefaultBaseUrlOpenAi = 'https://api.deepseek.com';

/// Model bawaan bila pengguna belum mengisi nama model untuk provider
/// OpenAI-compatible: menyesuaikan Base URL yang dipakai.
String modelBawaanOpenAi(String baseUrl) {
  final host = (Uri.tryParse(baseUrl.trim())?.host ?? '').toLowerCase();
  if (host.contains('openai.com')) return 'gpt-4o-mini';
  return 'deepseek-chat';
}

/// Nama pendek penyedia untuk ditampilkan di UI, diturunkan dari Base URL.
/// Contoh: api.deepseek.com -> "DeepSeek", api.openai.com -> "OpenAI".
String namaPenyediaAi(AiProvider provider, String baseUrl) {
  if (provider.isGemini) return 'Gemini';
  final host = (Uri.tryParse(baseUrl.trim())?.host ?? '').toLowerCase();
  if (host.contains('deepseek')) return 'DeepSeek';
  if (host.contains('openai.com')) return 'OpenAI';
  if (host.contains('openrouter')) return 'OpenRouter';
  if (host.contains('groq')) return 'Groq';
  if (host.contains('together')) return 'Together';
  if (host.contains('fireworks')) return 'Fireworks';
  if (host.contains('mistral')) return 'Mistral';
  if (host.contains('x.ai')) return 'xAI';
  if (host.contains('localhost') ||
      host.contains('127.0.0.1') ||
      host.contains('10.0.2.2')) {
    return 'Model Lokal';
  }
  return 'AI';
}

/// Label sumber rencana yang aman ditampilkan ke pengguna.
String labelSumberAi(PlanSource source, String providerName) {
  if (source == PlanSource.simulation) return PlanSource.simulation.label;
  // Riwayat lama (sebelum dukungan multi-provider) tidak menyimpan providerName.
  final nama = providerName.trim().isEmpty
      ? (source == PlanSource.gemini ? 'Gemini' : 'AI')
      : providerName.trim();
  if (nama == 'Gemini') return 'Gemini AI';
  if (nama == 'OpenAI') return 'OpenAI';
  if (nama == 'AI') return 'Model AI (OpenAI-compatible)';
  return '$nama AI';
}

/// Label sumber lengkap dengan nama model, dipakai di riwayat rencana.
String labelSumberLengkap(
  PlanSource source,
  String providerName,
  String modelName,
) {
  final dasar = labelSumberAi(source, providerName);
  if (modelName.trim().isEmpty) return dasar;
  return '$dasar (${modelName.trim()})';
}
