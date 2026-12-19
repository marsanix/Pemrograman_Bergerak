import 'dart:convert';

import 'package:hadir_kuliah/data/database_schema.dart';
import 'package:hadir_kuliah/data/settings_repository.dart';
import 'package:hadir_kuliah/services/ai_service.dart';
import 'package:hadir_kuliah/services/koneksi_service.dart';
import 'package:hadir_kuliah/services/supabase_service.dart';
import 'package:hadir_kuliah/state/app_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Membungkus teks jawaban model menjadi struktur respons Gemini.
String responsGemini(String teks) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': teks},
            ],
          },
        },
      ],
    });

/// JSON rencana belajar yang valid untuk tugas "T1" (dipakai bersama
/// pembungkus respons Gemini maupun OpenAI-compatible).
String jsonRencanaValid({
  int alokasiMenit = 30,
  String ringkasan = 'Fokus selesaikan tugas paling mendesak lebih dulu.',
}) =>
    jsonEncode({
      'ringkasan': ringkasan,
      'jadwal': [
        {
          'taskId': 'T1',
          'alokasiMenit': alokasiMenit,
          'alasan': 'Tenggat paling dekat.',
        },
      ],
      'tips': ['Gunakan teknik Pomodoro.'],
      'peringatan': 'Rencana AI dapat keliru, periksa kembali.',
    });

/// Respons Gemini dengan JSON rencana yang valid untuk tugas "T1".
String responsGeminiValid({
  int alokasiMenit = 30,
  String ringkasan = 'Fokus selesaikan tugas paling mendesak lebih dulu.',
}) =>
    responsGemini(jsonRencanaValid(
      alokasiMenit: alokasiMenit,
      ringkasan: ringkasan,
    ));

/// Membungkus teks jawaban model menjadi struktur respons OpenAI Chat
/// Completions (`choices[0].message.content`).
String responsOpenAi(String teks, {String finishReason = 'stop'}) => jsonEncode({
      'choices': [
        {
          'index': 0,
          'message': {'role': 'assistant', 'content': teks},
          'finish_reason': finishReason,
        },
      ],
    });

/// Respons OpenAI-compatible dengan JSON rencana yang valid untuk tugas "T1".
String responsOpenAiValid({
  int alokasiMenit = 30,
  String ringkasan = 'Fokus selesaikan tugas paling mendesak lebih dulu.',
}) =>
    responsOpenAi(jsonRencanaValid(
      alokasiMenit: alokasiMenit,
      ringkasan: ringkasan,
    ));

/// Membuka database SQLite in-memory (sqflite_common_ffi) untuk pengujian.
Future<Database> bukaDbTes() async {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: kDbVersion,
      onCreate: createSchema,
      singleInstance: false,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    ),
  );
}

/// Varian tanpa isolate: SQLite dijalankan di isolate yang sama sehingga
/// cocok untuk widget test (zona FakeAsync `testWidgets`).
Future<Database> bukaDbTesTanpaIsolate() async {
  sqfliteFfiInit();
  return databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: kDbVersion,
      onCreate: createSchema,
      singleInstance: false,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    ),
  );
}

/// Membuat [AppState] siap uji dengan penyimpanan lokal in-memory & klien tiruan.
Future<AppState> buatAppStateTes({
  Map<String, Object> prefs = const {},
  bool seedOtomatis = true,
  bool tanpaIsolate = false,
  http.Client? aiClient,
  http.Client? supabaseClient,
  String? supabaseUrl,
  String? supabasePublishableKey,
  String? aiProvider,
  String? geminiApiKey,
  String? geminiModel,
  String? openaiApiKey,
  String? openaiBaseUrl,
  String? openaiModel,
  bool online = true,
  CekKoneksi? cekKoneksi,
  PasangPemantau? pasangPemantau,
  Duration? intervalCekKoneksi,
}) async {
  final nilai = <String, Object>{...prefs};
  if (!seedOtomatis) nilai['seeded_v1'] = true;
  SharedPreferences.setMockInitialValues(nilai);

  final state = AppState(
    // Konfigurasi Supabase dan AI statis di AppConfig; tes dapat menimpanya
    // lewat parameter di atas agar tidak bergantung pada isi app_config.dart.
    // Bawaan tes Supabase kosong agar perubahan data tidak memicu unggahan.
    settings: SettingsRepository(
      supabaseUrl: supabaseUrl ?? '',
      supabasePublishableKey: supabasePublishableKey ?? '',
      aiProvider: aiProvider,
      // Kunci bawaan tes selalu kosong agar tidak bergantung pada isi
      // app_config.dart di mesin pengembang.
      geminiApiKey: geminiApiKey ?? '',
      geminiModel: geminiModel,
      openaiApiKey: openaiApiKey ?? '',
      openaiBaseUrl: openaiBaseUrl,
      openaiModel: openaiModel,
    ),
    openDatabaseFn: tanpaIsolate ? bukaDbTesTanpaIsolate : bukaDbTes,
    aiService: AiService(
      client: aiClient ??
          MockClient((_) async => http.Response('{}', 500)),
    ),
    supabaseService: SupabaseService(
      client: supabaseClient ??
          MockClient((_) async => http.Response('', 201)),
    ),
    koneksiService: KoneksiService(
      cekKoneksi: cekKoneksi ?? (_, _) async => online,
      pasangPemantau: pasangPemantau,
    ),
    // Timer berkala dimatikan secara bawaan di tes agar tidak ada timer
    // tertunda; tes yang menguji pemantauan koneksi dapat mengisinya.
    intervalCekKoneksi: intervalCekKoneksi,
  );
  await state.init();
  return state;
}
