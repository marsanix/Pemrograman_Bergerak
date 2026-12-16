import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hadir_kuliah/core/app_exception.dart';
import 'package:hadir_kuliah/core/validators.dart';
import 'package:hadir_kuliah/models/ai_provider.dart';
import 'package:hadir_kuliah/models/study_plan.dart';
import 'package:hadir_kuliah/models/task_item.dart';
import 'package:hadir_kuliah/services/ai_guardrails.dart';
import 'package:hadir_kuliah/services/ai_service.dart';
import 'package:hadir_kuliah/services/supabase_service.dart';
import 'package:hadir_kuliah/services/weather_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/test_helpers.dart';

AiPreparedRequest _permintaanContoh() {
  final now = DateTime(2026, 12, 15, 10, 0);
  final task = TaskItem(
    id: 'id-asli',
    courseId: 'c1',
    title: 'Laporan UTS budi@example.com',
    deadline: now.add(const Duration(days: 1)),
    estimatedMinutes: 60,
    createdAt: now.toIso8601String(),
    updatedAt: now.toIso8601String(),
  );
  return siapkanPermintaanAi(
    tasks: [task],
    courses: const [],
    availableMinutes: 90,
    now: now,
  );
}

void main() {
  group('WeatherService (Open-Meteo)', () {
    test('respons hujan diparse & memberi rekomendasi hybrid', () async {
      final service = WeatherService(client: mockCuaca(body: jsonCuacaHujan));
      final info = await service.ambilCuaca();
      expect(info.temperatureC, 29.5);
      expect(info.weatherCode, 61);
      expect(info.description, 'Hujan');
      expect(info.precipitationProbability, 80);
      expect(info.isRainy, isTrue);
      expect(info.recommendation.toLowerCase(), contains('online'));
    });

    test('respons cerah tidak dianggap hujan', () async {
      final service = WeatherService(client: mockCuaca(body: jsonCuacaCerah));
      final info = await service.ambilCuaca();
      expect(info.description, 'Cerah');
      expect(info.isRainy, isFalse);
      expect(info.recommendation, contains('mendukung'));
    });

    test('status 500 -> AppException non-jaringan dengan pesan ramah', () async {
      final service =
          WeatherService(client: mockCuaca(body: 'error', status: 500));
      await expectLater(
        service.ambilCuaca(),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('bermasalah'))
            .having((e) => e.isNetwork, 'isNetwork', isFalse)),
      );
    });

    test('body bukan JSON -> AppException format', () async {
      final service =
          WeatherService(client: mockCuaca(body: '<html>oops</html>'));
      await expectLater(
        service.ambilCuaca(),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('tidak dikenali'))),
      );
    });

    test('koneksi gagal -> AppException jaringan', () async {
      final service = WeatherService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        service.ambilCuaca(),
        throwsA(isA<AppException>()
            .having((e) => e.isNetwork, 'isNetwork', isTrue)),
      );
    });

    test('timeout -> AppException jaringan', () async {
      final service = WeatherService(
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(seconds: 10));
          return http.Response(jsonCuacaCerah, 200);
        }),
      );
      await expectLater(
        service.ambilCuaca(),
        throwsA(isA<AppException>()
            .having((e) => e.isNetwork, 'isNetwork', isTrue)),
      );
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('pemetaan kode cuaca WMO', () {
      expect(WeatherService.deskripsiKodeCuaca(0), 'Cerah');
      expect(WeatherService.deskripsiKodeCuaca(3), 'Mendung');
      expect(WeatherService.deskripsiKodeCuaca(95), 'Badai petir');
      expect(WeatherService.deskripsiKodeCuaca(1234), 'Cuaca tidak diketahui');
    });
  });

  group('AiService (Gemini)', () {
    test('sukses: request benar, header kunci, output tervalidasi', () async {
      late http.Request tertangkap;
      final client = MockClient((req) async {
        tertangkap = req;
        return http.Response(responsGeminiValid(alokasiMenit: 40), 200);
      });
      final service = AiService(client: client);
      final plan = await service.mintaRencanaGemini(
        permintaan: _permintaanContoh(),
        apiKey: 'kunci-rahasia-tes',
        model: 'gemini-2.5-flash',
        now: DateTime(2026, 12, 15, 10, 0),
      );

      expect(tertangkap.method, 'POST');
      expect(tertangkap.url.toString(),
          contains('/v1beta/models/gemini-2.5-flash:generateContent'));
      expect(tertangkap.url.toString(), isNot(contains('kunci-rahasia-tes')));
      expect(tertangkap.headers['x-goog-api-key'], 'kunci-rahasia-tes');
      final body = jsonDecode(tertangkap.body) as Map<String, dynamic>;
      expect(body['systemInstruction'], isNotNull);
      expect(body['generationConfig']['responseMimeType'], 'application/json');
      final dikirim = tertangkap.body;
      expect(dikirim, isNot(contains('budi@example.com')));
      expect(dikirim, isNot(contains('id-asli')));
      expect(dikirim, contains('[EMAIL]'));

      expect(plan.source, PlanSource.gemini);
      expect(plan.items.single.taskId, 'T1');
      expect(plan.items.single.minutes, 40);
    });

    test('401/403 -> pesan API key tidak valid', () async {
      final service = AiService(
        client: MockClient((_) async => http.Response('{}', 403)),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'salah',
          model: 'gemini-2.5-flash',
        ),
        throwsA(isA<AppException>().having(
            (e) => e.message, 'message', contains('API key Gemini tidak valid'))),
      );
    });

    test('429 -> pesan batas penggunaan', () async {
      final service = AiService(
        client: MockClient((_) async => http.Response('{}', 429)),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'k',
          model: 'gemini-2.5-flash',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('Batas penggunaan'))),
      );
    });

    test('404 -> pesan model tidak ditemukan', () async {
      final service = AiService(
        client: MockClient((_) async => http.Response('{}', 404)),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'k',
          model: 'model-salah',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('tidak ditemukan'))),
      );
    });

    test('500 -> pesan server bermasalah', () async {
      final service = AiService(
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'k',
          model: 'gemini-2.5-flash',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('bermasalah'))),
      );
    });

    test('promptFeedback blockReason -> AppException diblokir', () async {
      final service = AiService(
        client: MockClient((_) async => http.Response(
              jsonEncode({
                'promptFeedback': {'blockReason': 'SAFETY'}
              }),
              200,
            )),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'k',
          model: 'gemini-2.5-flash',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('diblokir'))),
      );
    });

    test('koneksi gagal -> AppException jaringan', () async {
      final service = AiService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'k',
          model: 'gemini-2.5-flash',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.isNetwork, 'isNetwork', isTrue)),
      );
    });

    test('jawaban AI bukan JSON sesuai format -> FormatException', () async {
      final service = AiService(
        client: MockClient((_) async =>
            http.Response(responsGemini('Maaf, ini bukan JSON.'), 200)),
      );
      await expectLater(
        service.mintaRencanaGemini(
          permintaan: _permintaanContoh(),
          apiKey: 'k',
          model: 'gemini-2.5-flash',
        ),
        throwsFormatException,
      );
    });

    test('ambilTeksJawaban menggabungkan semua parts', () {
      expect(
        AiService.ambilTeksJawaban({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Halo '},
                  {'text': 'dunia'},
                ],
              },
            },
          ],
        }),
        'Halo dunia',
      );
      expect(AiService.ambilTeksJawaban({'candidates': []}), isNull);
    });
  });

  group('SupabaseService', () {
    test('sukses: upsert ke 3 tabel dengan header yang benar', () async {
      final request = <http.Request>[];
      final client = MockClient((req) async {
        request.add(req);
        return http.Response('', 201);
      });
      final service = SupabaseService(client: client);
      final hasil = await service.unggah(
        url: 'https://contoh.supabase.co/',
        anonKey: 'anon-key',
        deviceId: 'dev-abc',
        courses: [
          {'id': 'c1', 'name': 'MK'}
        ],
        attendance: [
          {'id': 'a1'}
        ],
        tasks: [
          {'id': 't1'}
        ],
      );

      expect(hasil.courses, 1);
      expect(hasil.attendance, 1);
      expect(hasil.tasks, 1);
      expect(request.length, 3);
      expect(request[0].url.toString(),
          'https://contoh.supabase.co/rest/v1/hk_courses?on_conflict=id');
      expect(request[1].url.path, '/rest/v1/hk_attendance');
      expect(request[2].url.path, '/rest/v1/hk_tasks');
      for (final r in request) {
        expect(r.headers['apikey'], 'anon-key');
        expect(r.headers['Authorization'], 'Bearer anon-key');
        expect(r.headers['x-device-id'], 'dev-abc');
        expect(r.headers['Prefer'], 'resolution=merge-duplicates,return=minimal');
      }
    });

    test('tautan dashboard dinormalkan otomatis menjadi Project URL API', () async {
      final urlTertangkap = <String>[];
      final client = MockClient((req) async {
        urlTertangkap.add(req.url.toString());
        return http.Response('', 201);
      });
      final service = SupabaseService(client: client);
      await service.unggah(
        url: 'https://supabase.com/dashboard/project/bvlnsdacxuumgsshozdu',
        anonKey: 'anon',
        deviceId: 'dev',
        courses: [
          {'id': 'c1'}
        ],
        attendance: [],
        tasks: [],
      );
      expect(urlTertangkap.single,
          'https://bvlnsdacxuumgsshozdu.supabase.co/rest/v1/hk_courses?on_conflict=id');
    });

    test('tautan dashboard tanpa id proyek ditolak dengan pesan jelas tanpa request',
        () async {
      var dipanggil = 0;
      final service = SupabaseService(client: MockClient((_) async {
        dipanggil++;
        return http.Response('', 201);
      }));
      await expectLater(
        service.unggah(
          url: 'https://supabase.com/dashboard',
          anonKey: 'anon',
          deviceId: 'dev',
          courses: [
            {'id': 'c1'}
          ],
          attendance: [],
          tasks: [],
        ),
        throwsA(isA<AppException>().having(
            (e) => e.message, 'message', contains('dashboard'))),
      );
      expect(dipanggil, 0);
    });

    test('daftar kosong tidak mengirim request', () async {
      var jumlah = 0;
      final service = SupabaseService(client: MockClient((_) async {
        jumlah++;
        return http.Response('', 201);
      }));
      await service.unggah(
        url: 'https://contoh.supabase.co',
        anonKey: 'anon',
        deviceId: 'dev',
        courses: [],
        attendance: [],
        tasks: [],
      );
      expect(jumlah, 0);
    });

    test('404 -> pesan tabel belum ada', () async {
      final service = SupabaseService(
        client: MockClient((_) async => http.Response('not found', 404)),
      );
      await expectLater(
        service.unggah(
          url: 'https://contoh.supabase.co',
          anonKey: 'anon',
          deviceId: 'dev',
          courses: [
            {'id': 'c1'}
          ],
          attendance: [],
          tasks: [],
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('belum ada'))),
      );
    });

    test('401 -> pesan akses ditolak', () async {
      final service = SupabaseService(
        client: MockClient((_) async => http.Response('denied', 401)),
      );
      await expectLater(
        service.unggah(
          url: 'https://contoh.supabase.co',
          anonKey: 'salah',
          deviceId: 'dev',
          courses: [
            {'id': 'c1'}
          ],
          attendance: [],
          tasks: [],
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('ditolak'))),
      );
    });

    test('konfigurasi tidak lengkap / URL tidak valid ditolak lebih awal', () async {
      final service = SupabaseService(
        client: MockClient((_) async => http.Response('', 201)),
      );
      await expectLater(
        service.unggah(
          url: '',
          anonKey: '',
          deviceId: 'dev',
          courses: [],
          attendance: [],
          tasks: [],
        ),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        service.unggah(
          url: 'bukan-url',
          anonKey: 'anon',
          deviceId: 'dev',
          courses: [],
          attendance: [],
          tasks: [],
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('koneksi gagal -> AppException jaringan', () async {
      final service = SupabaseService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        service.unggah(
          url: 'https://contoh.supabase.co',
          anonKey: 'anon',
          deviceId: 'dev',
          courses: [
            {'id': 'c1'}
          ],
          attendance: [],
          tasks: [],
        ),
        throwsA(isA<AppException>()
            .having((e) => e.isNetwork, 'isNetwork', isTrue)),
      );
    });
  });

  group('AiService (OpenAI-compatible: DeepSeek dan OpenAI)', () {
    test('sukses DeepSeek: URL, header Bearer, body chat completions, hasil tervalidasi',
        () async {
      late http.Request tertangkap;
      final client = MockClient((req) async {
        tertangkap = req;
        return http.Response(responsOpenAiValid(alokasiMenit: 35), 200);
      });
      final service = AiService(client: client);
      final plan = await service.mintaRencana(
        provider: AiProvider.openaiCompatible,
        baseUrl: 'https://api.deepseek.com',
        permintaan: _permintaanContoh(),
        apiKey: 'kunci-deepseek-tes',
        model: 'deepseek-chat',
        now: DateTime(2026, 12, 15, 10, 0),
      );

      expect(tertangkap.method, 'POST');
      expect(tertangkap.url.toString(),
          'https://api.deepseek.com/chat/completions');
      expect(tertangkap.headers['Authorization'], 'Bearer kunci-deepseek-tes');
      expect(tertangkap.headers['x-goog-api-key'], isNull);
      final body = jsonDecode(tertangkap.body) as Map<String, dynamic>;
      expect(body['model'], 'deepseek-chat');
      expect(body['stream'], false);
      expect(body['temperature'], 0.2);
      expect(body['response_format'], {'type': 'json_object'});
      final messages = body['messages'] as List;
      expect(messages.length, 2);
      expect(messages[0]['role'], 'system');
      expect(messages[0]['content'], contains('Asisten Rencana Belajar'));
      expect(messages[1]['role'], 'user');
      expect(messages[1]['content'], contains('"id":"T1"'));
      // Data pribadi tetap tersamarkan pada jalur provider ini.
      expect(tertangkap.body, isNot(contains('budi@example.com')));
      expect(tertangkap.body, contains('[EMAIL]'));

      expect(plan.source, PlanSource.openaiCompatible);
      expect(plan.providerName, 'DeepSeek');
      expect(plan.modelName, 'deepseek-chat');
      expect(plan.items.single.minutes, 35);
    });

    test('normalisasi Base URL: /v1, garis miring akhir, atau endpoint lengkap', () {
      expect(AiService.urlChatCompletions('https://api.deepseek.com')!.toString(),
          'https://api.deepseek.com/chat/completions');
      expect(AiService.urlChatCompletions('https://api.openai.com/v1/')!.toString(),
          'https://api.openai.com/v1/chat/completions');
      expect(AiService.urlChatCompletions('https://api.deepseek.com/v1')!.toString(),
          'https://api.deepseek.com/v1/chat/completions');
      expect(
          AiService.urlChatCompletions('https://contoh.ai/v1/chat/completions')!
              .toString(),
          'https://contoh.ai/v1/chat/completions');
      expect(AiService.urlChatCompletions(''), isNull);
      expect(AiService.urlChatCompletions('bukan-url'), isNull);
    });

    test('cadangan: ulangi tanpa response_format bila penyedia menolak (400)',
        () async {
      final bodies = <String>[];
      final client = MockClient((req) async {
        bodies.add(req.body);
        if (bodies.length == 1) {
          return http.Response(
              '{"error":{"message":"response_format is not supported"}}', 400);
        }
        return http.Response(responsOpenAiValid(alokasiMenit: 20), 200);
      });
      final service = AiService(client: client);
      final plan = await service.mintaRencana(
        provider: AiProvider.openaiCompatible,
        baseUrl: 'https://api.deepseek.com',
        permintaan: _permintaanContoh(),
        apiKey: 'kunci',
        model: 'deepseek-chat',
      );
      expect(bodies.length, 2);
      expect((jsonDecode(bodies[0]) as Map)['response_format'], isNotNull);
      expect((jsonDecode(bodies[1]) as Map).containsKey('response_format'),
          isFalse);
      expect(plan.items.single.minutes, 20);
    });

    test('401 dan 402 dipetakan ke pesan yang sesuai', () async {
      for (final kasus in [
        (401, 'Kunci API tidak valid'),
        (402, 'Saldo atau kuota'),
      ]) {
        final service = AiService(
          client: MockClient((_) async => http.Response('{}', kasus.$1)),
        );
        await expectLater(
          service.mintaTeksMentah(
            provider: AiProvider.openaiCompatible,
            baseUrl: 'https://api.deepseek.com',
            permintaan: _permintaanContoh(),
            apiKey: 'kunci',
            model: 'deepseek-chat',
          ),
          throwsA(isA<AppException>()
              .having((e) => e.message, 'message', contains(kasus.$2))),
        );
      }
    });

    test('404, 429, dan 500 dipetakan ke pesan yang ramah', () async {
      for (final kasus in [
        (404, 'tidak ditemukan'),
        (429, 'Batas penggunaan'),
        (500, 'bermasalah'),
      ]) {
        final service = AiService(
          client: MockClient((_) async => http.Response('{}', kasus.$1)),
        );
        await expectLater(
          service.mintaTeksMentah(
            provider: AiProvider.openaiCompatible,
            baseUrl: 'https://api.deepseek.com',
            permintaan: _permintaanContoh(),
            apiKey: 'kunci',
            model: 'deepseek-chat',
          ),
          throwsA(isA<AppException>()
              .having((e) => e.message, 'message', contains(kasus.$2))),
        );
      }
    });

    test('koneksi gagal -> AppException jaringan', () async {
      final service = AiService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        service.mintaTeksMentah(
          provider: AiProvider.openaiCompatible,
          baseUrl: 'https://api.deepseek.com',
          permintaan: _permintaanContoh(),
          apiKey: 'kunci',
          model: 'deepseek-chat',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.isNetwork, 'isNetwork', isTrue)),
      );
    });

    test('finish_reason content_filter ditolak dengan pesan diblokir', () async {
      final service = AiService(
        client: MockClient((_) async => http.Response(
            responsOpenAi('maaf', finishReason: 'content_filter'), 200)),
      );
      await expectLater(
        service.mintaTeksMentah(
          provider: AiProvider.openaiCompatible,
          baseUrl: 'https://api.deepseek.com',
          permintaan: _permintaanContoh(),
          apiKey: 'kunci',
          model: 'deepseek-chat',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('diblokir'))),
      );
    });

    test('konten berupa daftar bagian teks tetap terbaca', () {
      expect(
        AiService.ambilTeksJawabanOpenAi({
          'choices': [
            {
              'message': {
                'role': 'assistant',
                'content': [
                  {'type': 'text', 'text': 'Halo '},
                  {'type': 'text', 'text': 'dunia'},
                ],
              },
            },
          ],
        }),
        'Halo dunia',
      );
      expect(AiService.ambilTeksJawabanOpenAi({'choices': []}), isNull);
      expect(
          AiService.ambilTeksJawabanOpenAi({
            'choices': [
              {
                'message': {'content': '   '}
              }
            ]
          }),
          isNull);
    });

    test('jawaban bukan JSON sesuai format -> FormatException', () async {
      final service = AiService(
        client: MockClient((_) async =>
            http.Response(responsOpenAi('Maaf, ini bukan JSON.'), 200)),
      );
      await expectLater(
        service.mintaRencana(
          provider: AiProvider.openaiCompatible,
          baseUrl: 'https://api.deepseek.com',
          permintaan: _permintaanContoh(),
          apiKey: 'kunci',
          model: 'deepseek-chat',
        ),
        throwsFormatException,
      );
    });

    test('model kosong memakai model bawaan sesuai Base URL', () async {
      final models = <String>[];
      final client = MockClient((req) async {
        models.add((jsonDecode(req.body) as Map)['model'].toString());
        return http.Response(responsOpenAiValid(), 200);
      });
      final service = AiService(client: client);
      await service.mintaRencana(
        provider: AiProvider.openaiCompatible,
        baseUrl: 'https://api.deepseek.com',
        permintaan: _permintaanContoh(),
        apiKey: 'kunci',
        model: '',
      );
      await service.mintaRencana(
        provider: AiProvider.openaiCompatible,
        baseUrl: 'https://api.openai.com/v1',
        permintaan: _permintaanContoh(),
        apiKey: 'kunci',
        model: '',
      );
      expect(models, ['deepseek-chat', 'gpt-4o-mini']);
    });

    test('Base URL kosong ditolak sebelum ada permintaan jaringan', () async {
      var dipanggil = 0;
      final service = AiService(client: MockClient((_) async {
        dipanggil++;
        return http.Response('{}', 200);
      }));
      await expectLater(
        service.mintaTeksMentah(
          provider: AiProvider.openaiCompatible,
          baseUrl: '',
          permintaan: _permintaanContoh(),
          apiKey: 'kunci',
          model: 'deepseek-chat',
        ),
        throwsA(isA<AppException>()
            .having((e) => e.message, 'message', contains('Base URL'))),
      );
      expect(dipanggil, 0);
    });

    test('kunci API kosong ditolak sebelum ada permintaan jaringan', () async {
      var dipanggil = 0;
      final service = AiService(client: MockClient((_) async {
        dipanggil++;
        return http.Response('{}', 200);
      }));
      await expectLater(
        service.mintaTeksMentah(
          provider: AiProvider.openaiCompatible,
          baseUrl: 'https://api.deepseek.com',
          permintaan: _permintaanContoh(),
          apiKey: '   ',
          model: 'deepseek-chat',
        ),
        throwsA(isA<AppException>()),
      );
      expect(dipanggil, 0);
    });
  });

  group('Helper provider AI dan validator Base URL', () {
    test('namaPenyediaAi menebak nama dari Base URL', () {
      expect(namaPenyediaAi(AiProvider.gemini, ''), 'Gemini');
      expect(namaPenyediaAi(AiProvider.openaiCompatible, 'https://api.deepseek.com'),
          'DeepSeek');
      expect(namaPenyediaAi(AiProvider.openaiCompatible, 'https://api.openai.com/v1'),
          'OpenAI');
      expect(
          namaPenyediaAi(
              AiProvider.openaiCompatible, 'https://openrouter.ai/api/v1'),
          'OpenRouter');
      expect(
          namaPenyediaAi(AiProvider.openaiCompatible,
              'https://api.groq.com/openai/v1'),
          'Groq');
      expect(
          namaPenyediaAi(AiProvider.openaiCompatible,
              'http://localhost:11434/v1'),
          'Model Lokal');
      expect(
          namaPenyediaAi(AiProvider.openaiCompatible, 'http://10.0.2.2:1234/v1'),
          'Model Lokal');
      expect(
          namaPenyediaAi(
              AiProvider.openaiCompatible, 'https://ai.contoh.ac.id/v1'),
          'AI');
    });

    test('modelBawaanOpenAi mengikuti Base URL', () {
      expect(modelBawaanOpenAi('https://api.deepseek.com'), 'deepseek-chat');
      expect(modelBawaanOpenAi('https://api.openai.com/v1'), 'gpt-4o-mini');
      expect(modelBawaanOpenAi(''), 'deepseek-chat');
    });

    test('labelSumberAi dan labelSumberLengkap', () {
      expect(labelSumberAi(PlanSource.simulation, ''),
          'Mode Simulasi (aturan lokal)');
      expect(labelSumberAi(PlanSource.gemini, 'Gemini'), 'Gemini AI');
      // Riwayat lama tanpa providerName tetap terbaca sebagai Gemini AI.
      expect(labelSumberAi(PlanSource.gemini, ''), 'Gemini AI');
      expect(labelSumberAi(PlanSource.openaiCompatible, 'DeepSeek'),
          'DeepSeek AI');
      expect(labelSumberAi(PlanSource.openaiCompatible, 'OpenAI'), 'OpenAI');
      expect(labelSumberAi(PlanSource.openaiCompatible, 'AI'),
          'Model AI (OpenAI-compatible)');
      expect(
          labelSumberLengkap(
              PlanSource.openaiCompatible, 'DeepSeek', 'deepseek-chat'),
          'DeepSeek AI (deepseek-chat)');
      expect(labelSumberLengkap(PlanSource.simulation, '', ''),
          'Mode Simulasi (aturan lokal)');
    });

    test('AiProvider.fromCode dan model bawaan', () {
      expect(AiProvider.fromCode('openai'), AiProvider.openaiCompatible);
      expect(AiProvider.fromCode('gemini'), AiProvider.gemini);
      expect(AiProvider.fromCode(null), AiProvider.gemini);
      expect(AiProvider.fromCode('entah'), AiProvider.gemini);
      expect(AiProvider.gemini.isGemini, isTrue);
      expect(AiProvider.gemini.defaultModel, 'gemini-2.5-flash');
      expect(AiProvider.openaiCompatible.defaultModel, 'deepseek-chat');
    });

    test('Validators.baseUrlAi menerima https dan model lokal, menolak yang salah',
        () {
      expect(Validators.baseUrlAi(''), isNotNull);
      expect(Validators.baseUrlAi('bukan-url'), isNotNull);
      expect(Validators.baseUrlAi('ftp://contoh.com'), isNotNull);
      expect(Validators.baseUrlAi('http://intranet'), isNotNull);
      expect(Validators.baseUrlAi('https://api.deepseek.com'), isNull);
      expect(Validators.baseUrlAi('https://api.openai.com/v1'), isNull);
      expect(Validators.baseUrlAi('http://localhost:11434/v1'), isNull);
      expect(Validators.baseUrlAi('http://127.0.0.1:1234/v1'), isNull);
      expect(Validators.baseUrlAi('http://10.0.2.2:1234/v1'), isNull);
    });

    test('validator output meneruskan sumber, nama penyedia, dan nama model', () {
      final plan = AiOutputValidator.validasi(
        jsonRencanaValid(),
        tugas: const [
          AiTaskPayload(
            taskKey: 'T1',
            title: 'Tugas A',
            courseCode: 'IF201',
            status: 'todo',
            sisaHari: 1,
            estimasiMenit: 60,
            priority: TaskPriority.high,
          ),
        ],
        availableMinutes: 60,
        source: PlanSource.openaiCompatible,
        providerName: 'DeepSeek',
        modelName: 'deepseek-chat',
      );
      expect(plan.source, PlanSource.openaiCompatible);
      expect(plan.providerName, 'DeepSeek');
      expect(plan.modelName, 'deepseek-chat');
    });
  });
}
