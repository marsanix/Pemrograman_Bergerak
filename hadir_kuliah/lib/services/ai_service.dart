import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_exception.dart';
import '../models/ai_provider.dart';
import '../models/study_plan.dart';
import 'ai_guardrails.dart';

/// Klien layanan AI untuk fitur "Asisten Rencana Belajar".
///
/// Mendukung dua jenis provider:
/// 1. [AiProvider.gemini] - Google Gemini REST API
///    (https://ai.google.dev/gemini-api/docs).
///    Endpoint: POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent
///    Autentikasi: header `x-goog-api-key` (tidak ditaruh di URL).
/// 2. [AiProvider.openaiCompatible] - endpoint gaya OpenAI Chat Completions
///    (https://platform.openai.com/docs/api-reference/chat).
///    Endpoint: POST {baseUrl}/chat/completions
///    Autentikasi: header `Authorization: Bearer <apiKey>`.
///    Cocok untuk DeepSeek resmi (https://api-docs.deepseek.com, base URL
///    https://api.deepseek.com, model deepseek-chat), OpenAI, OpenRouter,
///    Groq, atau model lokal (Ollama/LM Studio) lewat Base URL sendiri.
class AiService {
  static const String sumber = 'Google Gemini API (https://ai.google.dev), '
      'DeepSeek API (https://api-docs.deepseek.com), dan penyedia '
      'OpenAI-compatible lain (https://platform.openai.com/docs)';
  static const String endpointDasarGemini =
      'https://generativelanguage.googleapis.com/v1beta/models';

  final http.Client _client;
  AiService({http.Client? client}) : _client = client ?? http.Client();

  /// Mengirim permintaan ke provider yang dipilih dan mengembalikan teks
  /// jawaban mentah. Melempar [AppException] untuk kegagalan HTTP/jaringan
  /// dan [FormatException] bila struktur respons tidak dapat dibaca.
  Future<String> mintaTeksMentah({
    AiProvider provider = AiProvider.gemini,
    String baseUrl = '',
    required AiPreparedRequest permintaan,
    required String apiKey,
    required String model,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw const AppException(
          'Kunci API belum diisi. Lengkapi di menu Pengaturan.');
    }
    switch (provider) {
      case AiProvider.gemini:
        return _mintaTeksGemini(permintaan, apiKey.trim(), model);
      case AiProvider.openaiCompatible:
        return _mintaTeksOpenAi(permintaan, apiKey.trim(), model, baseUrl);
    }
  }

  /// Mengirim permintaan lalu memvalidasi jawaban dengan guardrail lokal.
  Future<StudyPlan> mintaRencana({
    AiProvider provider = AiProvider.gemini,
    String baseUrl = '',
    required AiPreparedRequest permintaan,
    required String apiKey,
    required String model,
    DateTime? now,
  }) async {
    final modelTerpakai = model.trim().isEmpty
        ? (provider.isGemini ? 'gemini-2.5-flash' : modelBawaanOpenAi(baseUrl))
        : model.trim();
    final teks = await mintaTeksMentah(
      provider: provider,
      baseUrl: baseUrl,
      permintaan: permintaan,
      apiKey: apiKey,
      model: modelTerpakai,
    );
    return AiOutputValidator.validasi(
      teks,
      tugas: permintaan.tasks,
      availableMinutes: permintaan.availableMinutes,
      now: now,
      source: provider.isGemini
          ? PlanSource.gemini
          : PlanSource.openaiCompatible,
      providerName: namaPenyediaAi(provider, baseUrl),
      modelName: modelTerpakai,
    );
  }

  /// Nama lama untuk provider Gemini; dipertahankan agar kode lama tetap jalan.
  Future<StudyPlan> mintaRencanaGemini({
    required AiPreparedRequest permintaan,
    required String apiKey,
    required String model,
    DateTime? now,
  }) =>
      mintaRencana(
        provider: AiProvider.gemini,
        permintaan: permintaan,
        apiKey: apiKey,
        model: model,
        now: now,
      );

  // =====================================================================
  // GOOGLE GEMINI
  // =====================================================================

  Future<String> _mintaTeksGemini(
    AiPreparedRequest permintaan,
    String apiKey,
    String model,
  ) async {
    final modelBersih =
        model.trim().isEmpty ? 'gemini-2.5-flash' : model.trim();
    final uri = Uri.parse(
      '$endpointDasarGemini/${Uri.encodeComponent(modelBersih)}:generateContent',
    );

    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': kAiSystemPrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': permintaan.userMessage},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.2,
        'topP': 0.8,
        'maxOutputTokens': 1500,
        'responseMimeType': 'application/json',
      },
    });

    try {
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(const Duration(seconds: 25));

      if (res.statusCode != 200) {
        throw AppException(
          pesanErrorHttp(res.statusCode, modelBersih),
          detail: 'HTTP ${res.statusCode}: ${_potong(res.body, 300)}',
        );
      }

      final data = jsonDecode(res.body);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Respons API bukan objek JSON.');
      }

      // Tolak bila permintaan diblokir filter keamanan Gemini.
      final feedback = data['promptFeedback'];
      if (feedback is Map && feedback['blockReason'] != null) {
        throw const AppException(
          'Permintaan diblokir oleh filter keamanan layanan AI. '
          'Periksa kembali isi tugas lalu coba lagi.',
        );
      }

      final teks = ambilTeksJawaban(data);
      if (teks == null || teks.trim().isEmpty) {
        throw const FormatException(
            'AI tidak memberikan jawaban yang dapat dibaca.');
      }
      return teks;
    } on AppException {
      rethrow;
    } on FormatException {
      rethrow;
    } on TimeoutException {
      throw const AppException(
        'Asisten AI tidak merespons dalam batas waktu. Periksa koneksi lalu coba lagi.',
        isNetwork: true,
      );
    } catch (e) {
      throw AppException(
        'Gagal terhubung ke layanan AI. Periksa koneksi internet Anda.',
        isNetwork: true,
        detail: '$e',
      );
    }
  }

  /// Menggabungkan seluruh teks pada `candidates[0].content.parts`.
  static String? ambilTeksJawaban(Map<String, dynamic> data) {
    final candidates = data['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final pertama = candidates.first;
    if (pertama is! Map) return null;
    final content = pertama['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    if (parts is! List) return null;
    final sb = StringBuffer();
    for (final p in parts) {
      if (p is Map && p['text'] is String) sb.write(p['text'] as String);
    }
    final hasil = sb.toString();
    return hasil.trim().isEmpty ? null : hasil;
  }

  /// Memetakan kode status HTTP Gemini ke pesan yang ramah pengguna.
  static String pesanErrorHttp(int status, String model) {
    if (status == 400) {
      return 'Permintaan ke layanan AI ditolak (kode 400). '
          'Periksa nama model "$model" atau format permintaan.';
    }
    if (status == 401 || status == 403) {
      return 'Kunci API tidak valid atau tidak memiliki akses (kode $status). '
          'Periksa kembali konfigurasi kunci API di lib/core/app_config.dart.';
    }
    if (status == 404) {
      return 'Model AI "$model" tidak ditemukan (kode 404). '
          'Periksa nama model di konfigurasi aplikasi (contoh: gemini-2.5-flash).';
    }
    if (status == 429) {
      return 'Batas penggunaan layanan AI tercapai (kode 429). '
          'Tunggu beberapa saat, lalu coba lagi.';
    }
    if (status >= 500) {
      return 'Layanan AI sedang bermasalah (kode $status). Coba lagi nanti.';
    }
    return 'Layanan AI mengembalikan kesalahan (kode $status).';
  }

  // =====================================================================
  // OPENAI-COMPATIBLE (DeepSeek, OpenAI, OpenRouter, model lokal, dll.)
  // =====================================================================

  /// Menyusun URL endpoint chat completions dari Base URL pengguna.
  /// Contoh: "https://api.deepseek.com" -> "https://api.deepseek.com/chat/completions",
  /// "https://api.openai.com/v1" -> "https://api.openai.com/v1/chat/completions".
  static Uri? urlChatCompletions(String baseUrl) {
    final dasar = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (dasar.isEmpty) return null;
    final lengkap = dasar.endsWith('/chat/completions')
        ? dasar
        : '$dasar/chat/completions';
    final uri = Uri.tryParse(lengkap);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    return uri;
  }

  Future<String> _mintaTeksOpenAi(
    AiPreparedRequest permintaan,
    String apiKey,
    String model,
    String baseUrl,
  ) async {
    final uri = urlChatCompletions(baseUrl);
    if (uri == null) {
      throw const AppException(
        'Base URL API belum diatur atau tidak valid. Contoh: https://api.deepseek.com',
      );
    }
    final modelBersih =
        model.trim().isEmpty ? modelBawaanOpenAi(baseUrl) : model.trim();

    Map<String, dynamic> body({required bool jsonMode}) => {
          'model': modelBersih,
          'messages': [
            {'role': 'system', 'content': kAiSystemPrompt},
            {'role': 'user', 'content': permintaan.userMessage},
          ],
          'temperature': 0.2,
          'top_p': 0.8,
          'max_tokens': 1500,
          'stream': false,
          if (jsonMode) 'response_format': {'type': 'json_object'},
        };

    Future<http.Response> kirim({required bool jsonMode}) => _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode(body(jsonMode: jsonMode)),
        )
        .timeout(const Duration(seconds: 40));

    try {
      var res = await kirim(jsonMode: true);
      // Sebagian penyedia OpenAI-compatible belum mendukung response_format.
      // Bila ditolak karena itu, ulangi sekali tanpa response_format.
      if (res.statusCode == 400 &&
          res.body.toLowerCase().contains('response_format')) {
        res = await kirim(jsonMode: false);
      }

      if (res.statusCode != 200) {
        throw AppException(
          pesanErrorHttpOpenAi(res.statusCode, modelBersih),
          detail: 'HTTP ${res.statusCode}: ${_potong(res.body, 300)}',
        );
      }

      final data = jsonDecode(res.body);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Respons API bukan objek JSON.');
      }

      final choices = data['choices'];
      if (choices is List && choices.isNotEmpty && choices.first is Map) {
        final alasan = (choices.first as Map)['finish_reason'];
        if (alasan == 'content_filter') {
          throw const AppException(
            'Jawaban diblokir oleh filter keamanan penyedia AI. '
            'Periksa kembali isi tugas lalu coba lagi.',
          );
        }
      }

      final teks = ambilTeksJawabanOpenAi(data);
      if (teks == null || teks.trim().isEmpty) {
        throw const FormatException(
            'Model AI tidak memberikan jawaban yang dapat dibaca.');
      }
      return teks;
    } on AppException {
      rethrow;
    } on FormatException {
      rethrow;
    } on TimeoutException {
      throw const AppException(
        'Model AI tidak merespons dalam batas waktu. Periksa koneksi lalu coba lagi.',
        isNetwork: true,
      );
    } catch (e) {
      throw AppException(
        'Gagal terhubung ke layanan AI. Periksa koneksi internet, Base URL, dan kunci API Anda.',
        isNetwork: true,
        detail: '$e',
      );
    }
  }

  /// Mengambil teks dari `choices[0].message.content` pada format
  /// OpenAI Chat Completions. Mendukung content berupa String maupun daftar
  /// bagian teks (`[{"type":"text","text":"..."}]`).
  static String? ambilTeksJawabanOpenAi(Map<String, dynamic> data) {
    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final pertama = choices.first;
    if (pertama is! Map) return null;
    final pesan = pertama['message'];
    if (pesan is! Map) return null;
    final konten = pesan['content'];
    if (konten is String) {
      return konten.trim().isEmpty ? null : konten;
    }
    if (konten is List) {
      final sb = StringBuffer();
      for (final bagian in konten) {
        if (bagian is Map && bagian['text'] is String) {
          sb.write(bagian['text'] as String);
        }
      }
      final hasil = sb.toString();
      return hasil.trim().isEmpty ? null : hasil;
    }
    return null;
  }

  /// Memetakan kode status HTTP penyedia OpenAI-compatible ke pesan ramah.
  static String pesanErrorHttpOpenAi(int status, String model) {
    if (status == 400) {
      return 'Permintaan ditolak layanan AI (kode 400). '
          'Periksa nama model "$model" atau format permintaan.';
    }
    if (status == 401) {
      return 'Kunci API tidak valid atau tidak memiliki akses (kode 401). '
          'Periksa kembali konfigurasi kunci API di lib/core/app_config.dart.';
    }
    if (status == 402) {
      return 'Saldo atau kuota akun API habis (kode 402). '
          'Isi ulang saldo di penyedia API Anda, lalu coba lagi.';
    }
    if (status == 403) {
      return 'Akses ke layanan AI ditolak (kode 403). '
          'Periksa izin kunci API atau region layanan Anda.';
    }
    if (status == 404) {
      return 'Endpoint atau model "$model" tidak ditemukan (kode 404). '
          'Periksa Base URL dan nama model di konfigurasi aplikasi.';
    }
    if (status == 429) {
      return 'Batas penggunaan layanan AI tercapai (kode 429). '
          'Tunggu beberapa saat, lalu coba lagi.';
    }
    if (status >= 500) {
      return 'Layanan AI sedang bermasalah (kode $status). Coba lagi nanti.';
    }
    return 'Layanan AI mengembalikan kesalahan (kode $status).';
  }

  static String _potong(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}...';
}
