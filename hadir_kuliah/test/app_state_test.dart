import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hadir_kuliah/core/attendance_calculator.dart';
import 'package:hadir_kuliah/models/ai_provider.dart';
import 'package:hadir_kuliah/models/attendance_record.dart';
import 'package:hadir_kuliah/models/course.dart';
import 'package:hadir_kuliah/models/study_plan.dart';
import 'package:hadir_kuliah/models/task_item.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/test_helpers.dart';

void main() {
  group('Inisialisasi & data contoh', () {
    test('seed otomatis: 4 mata kuliah, 20 kehadiran, 6 tugas', () async {
      final state = await buatAppStateTes();
      expect(state.memuat, isFalse);
      expect(state.errorInisialisasi, isNull);
      expect(state.courses.length, 4);
      expect(state.attendance.length, 20);
      expect(state.tasks.length, 6);
      expect(state.cuaca, isNotNull);
      expect(state.cuaca!.isRainy, isTrue);
      await state.tutup();
    });

    test('turunan dashboard: jadwal hari ini, statistik, peringatan', () async {
      final state = await buatAppStateTes();
      final hariIni = state.mataKuliahHariIni();
      expect(hariIni.map((c) => c.id).toList(), ['c1']);

      final c1 = state.courseById('c1')!;
      final s1 = state.statistik(c1);
      expect(s1.percent, 80);
      expect(s1.risk, AttendanceRisk.aman);

      final berisiko = state.mataKuliahBerisiko;
      expect(berisiko.map((c) => c.id).toList(), ['c4']);
      expect(state.statistik(berisiko.single).risk, AttendanceRisk.melebihiBatas);

      expect(state.jumlahTugasAktif, 5);
      expect(state.jumlahTugasTerlambat, 1); // t5
      expect(state.tugasTerdekat(limit: 1).single.id, 't5');
      expect(state.persenKehadiranKeseluruhan, greaterThan(0));
      await state.tutup();
    });

    test('seed tidak dijalankan ulang bila sudah ada data', () async {
      final state = await buatAppStateTes(prefs: {'seeded_v1': true});
      expect(state.courses, isEmpty);
      expect(state.tasks, isEmpty);
      await state.tutup();
    });
  });

  group('CRUD mata kuliah, kehadiran, tugas', () {
    test('tambah, ubah, dan hapus mata kuliah (cascade kehadiran, tugas tetap)', () async {
      final state = await buatAppStateTes();
      final baru = Course(
        id: 'mk-baru',
        name: 'Kecerdasan Buatan',
        code: 'IF301',
        day: 3,
        startTime: '08:00',
        endTime: '10:00',
        createdAt: DateTime.now().toIso8601String(),
      );
      expect(await state.simpanMataKuliah(baru, baru: true), isNull);
      expect(state.courses.length, 5);

      expect(
        await state.simpanMataKuliah(baru.copyWith(name: 'AI Terapan')),
        isNull,
      );
      expect(state.courseById('mk-baru')!.name, 'AI Terapan');

      expect(await state.hapusMataKuliah('c1'), isNull);
      expect(state.courseById('c1'), isNull);
      expect(state.kehadiranUntuk('c1'), isEmpty);
      // Tugas yang sebelumnya milik c1 tetap ada, tetapi course_id menjadi null.
      final t4 = state.tasks.firstWhere((t) => t.id == 't4');
      expect(t4.courseId, isNull);
      await state.tutup();
    });

    test('catat kehadiran: tanggal sama memperbarui, bukan duplikat', () async {
      final state = await buatAppStateTes();
      final awal = state.attendance.length;
      final tanggal = DateTime(2026, 1, 5);

      expect(
        await state.catatKehadiran(
          courseId: 'c2',
          tanggal: tanggal,
          status: AttendanceStatus.hadirOffline,
          note: 'Pertama',
        ),
        isNull,
      );
      expect(state.attendance.length, awal + 1);
      final pertama = state.kehadiranPada('c2', tanggal)!;
      expect(pertama.status, AttendanceStatus.hadirOffline);
      expect(pertama.synced, isFalse);

      expect(
        await state.catatKehadiran(
          courseId: 'c2',
          tanggal: tanggal,
          status: AttendanceStatus.izin,
          note: 'Diperbarui',
        ),
        isNull,
      );
      expect(state.attendance.length, awal + 1);
      final kedua = state.kehadiranPada('c2', tanggal)!;
      expect(kedua.id, pertama.id);
      expect(kedua.status, AttendanceStatus.izin);
      expect(kedua.note, 'Diperbarui');

      expect(await state.hapusKehadiran(kedua.id), isNull);
      expect(state.kehadiranPada('c2', tanggal), isNull);
      await state.tutup();
    });

    test('tambah, ubah status, dan hapus tugas', () async {
      final state = await buatAppStateTes();
      final now = DateTime.now();
      final tugas = TaskItem(
        id: 'task-baru',
        courseId: 'c2',
        title: 'Membuat ERD perpustakaan',
        deadline: now.add(const Duration(days: 4)),
        estimatedMinutes: 75,
        priority: TaskPriority.high,
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );
      expect(await state.simpanTugas(tugas, baru: true), isNull);
      expect(state.tasks.length, 7);
      expect(state.jumlahTugasAktif, 6);

      expect(await state.ubahStatusTugas(tugas, TaskStatus.done), isNull);
      expect(state.tasks.firstWhere((t) => t.id == 'task-baru').isDone, isTrue);
      expect(state.jumlahTugasAktif, 5);

      expect(await state.hapusTugas('task-baru'), isNull);
      expect(state.tasks.length, 6);
      await state.tutup();
    });

    test('muat ulang data contoh mengembalikan data awal', () async {
      final state = await buatAppStateTes();
      await state.hapusTugas('t1');
      await state.hapusMataKuliah('c2');
      expect(state.tasks.length, 5);
      expect(state.courses.length, 3);

      expect(await state.muatUlangDataContoh(), isNull);
      expect(state.courses.length, 4);
      expect(state.attendance.length, 20);
      expect(state.tasks.length, 6);
      await state.tutup();
    });
  });

  group('Cuaca & offline-first', () {
    test('gagal jaringan -> pakai cache, tandai stale & offline', () async {
      var panggilan = 0;
      final client = MockClient((req) async {
        panggilan++;
        if (panggilan == 1) return http.Response(jsonCuacaHujan, 200);
        throw http.ClientException('offline');
      });
      final state = await buatAppStateTes(cuacaClient: client);
      expect(state.cuaca, isNotNull);
      expect(state.cuacaStale, isFalse);
      expect(state.offlineTerdeteksi, isFalse);

      await state.muatCuaca();
      expect(panggilan, 2);
      expect(state.cuaca, isNotNull); // cache tetap ditampilkan
      expect(state.cuaca!.isRainy, isTrue);
      expect(state.cuacaStale, isTrue);
      expect(state.cuacaError, contains('terhubung'));
      expect(state.offlineTerdeteksi, isTrue);

      // Panggilan berikutnya pulih (panggilan ke-3 mengembalikan ... error lagi,
      // jadi kita uji bahwa flag offline tetap konsisten saat masih gagal).
      await state.muatCuaca();
      expect(state.offlineTerdeteksi, isTrue);
      await state.tutup();
    });

    test('mode simulasi offline: cuaca dari cache, tidak ada request', () async {
      var panggilan = 0;
      final client = MockClient((req) async {
        panggilan++;
        return http.Response(jsonCuacaCerah, 200);
      });
      final state = await buatAppStateTes(cuacaClient: client);
      final awal = panggilan; // 1 (saat init)
      await state.aturModeOfflineSimulasi(true);
      await state.muatCuaca();
      expect(panggilan, awal);
      expect(state.cuacaStale, isTrue);
      expect(state.cuacaError, contains('Mode simulasi offline'));
      await state.tutup();
    });
  });

  group('Asisten AI', () {
    test('tanpa persetujuan -> mode simulasi, payload anonim tersedia', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(aiClient: aiClient);
      final tugas = state.tugasBelumSelesai.take(2).toList();

      final err = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err, isNull);
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNotNull);
      expect(state.aiPlan!.source, PlanSource.simulation);
      expect(state.aiPlan!.totalMinutes, lessThanOrEqualTo(90));
      expect(state.aiNotice, contains('belum memberi persetujuan'));
      expect(state.aiPayloadPretty, contains('"waktu_tersedia_menit": 90'));
      expect(state.aiPayloadPretty, contains('"id": "T1"'));
      expect(state.aiHistory.length, 1);
      await state.tutup();
    });

    test('guardrail: judul mengandung kata sandi/OTP diblokir sebelum dikirim', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true, 'gemini_api_key': 'kunci-tes'},
        aiClient: aiClient,
      );
      final now = DateTime.now();
      final berbahaya = TaskItem(
        id: 'task-rahasia',
        title: 'Kirim password wifi lab ke grup',
        deadline: now.add(const Duration(days: 1)),
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );
      final err = await state.buatRencanaBelajar(
        tugasPilihan: [berbahaya],
        menitTersedia: 60,
      );
      expect(err, isNotNull);
      expect(err, contains('kata kunci rahasia'));
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNull);
      expect(state.aiHistory, isEmpty);
      await state.tutup();
    });

    test('persetujuan + kunci -> memanggil Gemini, email disamarkan', () async {
      var panggilanAi = 0;
      String? bodyTerkirim;
      final aiClient = MockClient((req) async {
        panggilanAi++;
        bodyTerkirim = req.body;
        return http.Response(responsGeminiValid(alokasiMenit: 30), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true, 'gemini_api_key': 'kunci-tes'},
        aiClient: aiClient,
      );
      final now = DateTime.now();
      final tugas = TaskItem(
        id: 'task-rahasia-123',
        courseId: 'c3',
        title: 'Revisi laporan budi@example.com',
        deadline: now.add(const Duration(days: 1)),
        estimatedMinutes: 60,
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );

      final err = await state.buatRencanaBelajar(
        tugasPilihan: [tugas],
        menitTersedia: 120,
      );
      expect(err, isNull);
      expect(panggilanAi, 1);
      expect(state.aiPlan!.source, PlanSource.gemini);
      expect(state.aiPlan!.items.single.taskId, 'T1');
      expect(state.aiPlan!.items.single.minutes, 30);
      expect(state.aiNotice, contains('disamarkan'));
      expect(state.aiRedactions, 1);
      expect(bodyTerkirim, isNot(contains('budi@example.com')));
      expect(bodyTerkirim, isNot(contains('task-rahasia-123')));
      expect(bodyTerkirim, contains('[EMAIL]'));
      expect(state.aiHistory.length, 1);
      expect(state.aiHistory.first.source, PlanSource.gemini);
      await state.tutup();
    });

    test('Gemini gagal -> error + tawaran simulasi; fallback berhasil', () async {
      final aiClient = MockClient((_) async => http.Response('error', 503));
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true, 'gemini_api_key': 'kunci-tes'},
        aiClient: aiClient,
      );
      final tugas = state.tugasBelumSelesai.take(2).toList();

      final err = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err, contains('bermasalah'));
      expect(state.aiError, contains('bermasalah'));
      expect(state.aiBisaSimulasi, isTrue);
      expect(state.aiPlan, isNull);

      final err2 = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
        paksaSimulasi: true,
      );
      expect(err2, isNull);
      expect(state.aiPlan!.source, PlanSource.simulation);
      expect(state.aiError, isNull);
      expect(state.aiNotice, contains('Mode simulasi dipilih'));
      await state.tutup();
    });

    test('tanpa kunci API -> simulasi dengan pemberitahuan', () async {
      final state = await buatAppStateTes(prefs: {'ai_consent': true});
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, isNull);
      expect(state.aiPlan!.source, PlanSource.simulation);
      expect(state.aiNotice, contains('Kunci API Gemini belum diatur'));
      await state.tutup();
    });

    test('mode offline aktif -> tidak pernah memanggil API', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true, 'gemini_api_key': 'kunci-tes'},
        aiClient: aiClient,
      );
      await state.aturModeOfflineSimulasi(true);
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, isNull);
      expect(panggilanAi, 0);
      expect(state.aiPlan!.source, PlanSource.simulation);
      expect(state.aiNotice, contains('Mode simulasi offline aktif'));
      await state.tutup();
    });

    test('hapus riwayat AI', () async {
      final state = await buatAppStateTes();
      await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(state.aiHistory.length, 1);
      await state.hapusRiwayatAi();
      expect(state.aiHistory, isEmpty);
      await state.tutup();
    });
  });

  group('Sinkronisasi Supabase', () {
    Map<String, Object> prefsSupa() => {
          'supabase_url': 'https://contoh.supabase.co',
          'supabase_anon_key': 'anon-key',
        };

    test('belum dikonfigurasi -> pesan jelas', () async {
      final state = await buatAppStateTes();
      final err = await state.sinkronkanSekarang();
      expect(err, contains('belum dikonfigurasi'));
      expect(state.syncError, contains('belum dikonfigurasi'));
      await state.tutup();
    });

    test('Project URL dari tautan dashboard dinormalkan saat dibaca dan disimpan',
        () async {
      final paths = <String>[];
      final client = MockClient((req) async {
        paths.add(req.url.toString());
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        prefs: {
          'supabase_url':
              'https://supabase.com/dashboard/project/bvlnsdacxuumgsshozdu',
          'supabase_anon_key': 'anon-key',
        },
        supabaseClient: client,
      );
      expect(state.supabaseUrl, 'https://bvlnsdacxuumgsshozdu.supabase.co');

      final err = await state.sinkronkanSekarang();
      expect(err, isNull);
      expect(paths.first,
          'https://bvlnsdacxuumgsshozdu.supabase.co/rest/v1/hk_courses?on_conflict=id');

      // Simpan ulang memakai tautan dashboard tetap tersimpan dalam bentuk rapi.
      await state.aturSupabaseConfig(
          'https://supabase.com/dashboard/project/proyekbaru123', 'anon-key');
      expect(state.supabaseUrl, 'https://proyekbaru123.supabase.co');
      await state.tutup();
    });

    test('sukses: unggah 3 tabel, tandai tersinkron', () async {
      final paths = <String>[];
      final client = MockClient((req) async {
        paths.add(req.url.path);
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        prefs: prefsSupa(),
        supabaseClient: client,
      );
      expect(state.jumlahBelumSinkron, 26); // 20 kehadiran + 6 tugas
      final err = await state.sinkronkanSekarang();
      expect(err, isNull);
      expect(state.syncMessage, contains('berhasil'));
      expect(state.lastSyncTime, isNotNull);
      expect(state.jumlahBelumSinkron, 0);
      expect(paths, [
        '/rest/v1/hk_courses',
        '/rest/v1/hk_attendance',
        '/rest/v1/hk_tasks',
      ]);

      // Perubahan baru menandai catatan kembali belum tersinkron.
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: DateTime(2026, 1, 6),
        status: AttendanceStatus.hadirOnline,
      );
      expect(state.jumlahBelumSinkron, 1);
      await state.tutup();
    });

    test('gagal 404 -> tetap belum tersinkron & pesan panduan SQL', () async {
      final client = MockClient((_) async => http.Response('no table', 404));
      final state = await buatAppStateTes(
        prefs: prefsSupa(),
        supabaseClient: client,
      );
      final err = await state.sinkronkanSekarang();
      expect(err, contains('belum ada'));
      expect(state.syncError, contains('supabase-schema.sql'));
      expect(state.jumlahBelumSinkron, 26);
      expect(state.lastSyncTime, isNull);
      await state.tutup();
    });

    test('gagal jaringan -> tandai offline terdeteksi', () async {
      final client =
          MockClient((_) async => throw http.ClientException('offline'));
      final state = await buatAppStateTes(
        prefs: prefsSupa(),
        supabaseClient: client,
      );
      final err = await state.sinkronkanSekarang();
      expect(err, contains('Tidak dapat terhubung ke Supabase'));
      expect(state.offlineTerdeteksi, isTrue);
      expect(state.jumlahBelumSinkron, 26);
      await state.tutup();
    });
  });

  group('Data & privasi', () {
    test('ekspor JSON berisi data lokal tanpa kunci API', () async {
      final state = await buatAppStateTes(
        prefs: {
          'ai_consent': true,
          'gemini_api_key': 'AKU-JANGAN-BOCOR',
          'supabase_anon_key': 'anon-rahasia',
        },
      );
      final json = state.buatEksporJson();
      final data = jsonDecode(json) as Map<String, dynamic>;
      expect(data['aplikasi'], 'HadirKuliah');
      expect((data['mata_kuliah'] as List).length, 4);
      expect((data['kehadiran'] as List).length, 20);
      expect((data['tugas'] as List).length, 6);
      expect(json, isNot(contains('AKU-JANGAN-BOCOR')));
      expect(json, isNot(contains('anon-rahasia')));
      expect(json, isNot(contains('gemini')));
      await state.tutup();
    });

    test('hapus semua data: data & pengaturan bersih, tidak seed ulang', () async {
      final state = await buatAppStateTes(
        prefs: {
          'ai_consent': true,
          'gemini_api_key': 'kunci-tes',
        },
      );
      expect(state.courses, isNotEmpty);
      final err = await state.hapusSemuaData();
      expect(err, isNull);
      expect(state.courses, isEmpty);
      expect(state.tasks, isEmpty);
      expect(state.attendance, isEmpty);
      expect(state.aiHistory, isEmpty);
      expect(state.aiConsent, isFalse);
      expect(state.geminiKey, isEmpty);
      expect(state.cuaca, isNull);

      // Data contoh masih bisa dimuat ulang secara manual setelahnya.
      expect(await state.muatUlangDataContoh(), isNull);
      expect(state.courses.length, 4);
      await state.tutup();
    });
  });

  group('Repositori SQLite langsung', () {
    test('skema membuat tabel yang diharapkan', () async {
      final db = await bukaDbTes();
      final tabel = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'");
      final nama = tabel.map((e) => e['name']).toSet();
      expect(nama, containsAll(['courses', 'attendance', 'tasks', 'ai_history']));
      await db.close();
    });
  });

  group('Asisten AI dengan provider OpenAI-compatible', () {
    test('provider DeepSeek lewat preferensi memanggil endpoint chat completions',
        () async {
      var panggilan = 0;
      late http.Request tertangkap;
      final aiClient = MockClient((req) async {
        panggilan++;
        tertangkap = req;
        return http.Response(responsOpenAiValid(alokasiMenit: 25), 200);
      });
      final state = await buatAppStateTes(
        prefs: {
          'ai_consent': true,
          'ai_provider': 'openai',
          'openai_api_key': 'kunci-ds',
          'openai_base_url': 'https://api.deepseek.com',
          'openai_model': 'deepseek-chat',
        },
        aiClient: aiClient,
      );
      expect(state.aiProvider, AiProvider.openaiCompatible);
      expect(state.namaPenyediaAiAktif, 'DeepSeek');
      expect(state.aiTerkonfigurasi, isTrue);
      expect(state.aiBaseUrl, 'https://api.deepseek.com');

      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, isNull);
      expect(panggilan, 1);
      expect(tertangkap.url.toString(),
          'https://api.deepseek.com/chat/completions');
      expect(tertangkap.headers['Authorization'], 'Bearer kunci-ds');
      expect(state.aiPlan!.source, PlanSource.openaiCompatible);
      expect(state.aiPlan!.providerName, 'DeepSeek');
      expect(state.aiPlan!.modelName, 'deepseek-chat');
      expect(state.aiPlan!.items.single.minutes, 25);
      expect(state.aiHistory.length, 1);
      expect(state.aiHistory.first.source, PlanSource.openaiCompatible);
      expect(state.aiHistory.first.plan.providerName, 'DeepSeek');
      expect(state.aiHistory.first.plan.modelName, 'deepseek-chat');
      await state.tutup();
    });

    test('ganti provider dan simpan konfigurasi lewat method AppState', () async {
      late http.Request tertangkap;
      final aiClient = MockClient((req) async {
        tertangkap = req;
        return http.Response(responsOpenAiValid(alokasiMenit: 30), 200);
      });
      final state = await buatAppStateTes(aiClient: aiClient);
      expect(state.aiProvider, AiProvider.gemini);

      await state.aturAiProvider(AiProvider.openaiCompatible);
      await state.aturAiConsent(true);
      await state.aturOpenaiBaseUrl('https://api.openai.com/v1');
      await state.aturOpenaiKey('sk-tes');
      await state.aturOpenaiModel('gpt-4o-mini');
      expect(state.namaPenyediaAiAktif, 'OpenAI');
      expect(state.openaiModel, 'gpt-4o-mini');
      expect(state.geminiTerkonfigurasi, isFalse);
      expect(state.aiTerkonfigurasi, isTrue);

      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, isNull);
      expect(tertangkap.url.toString(),
          'https://api.openai.com/v1/chat/completions');
      expect(tertangkap.headers['Authorization'], 'Bearer sk-tes');
      expect(state.aiPlan!.source, PlanSource.openaiCompatible);
      expect(state.aiPlan!.providerName, 'OpenAI');
      expect(state.aiPlan!.modelName, 'gpt-4o-mini');
      await state.tutup();
    });

    test('provider OpenAI-compatible tanpa kunci memakai mode simulasi', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsOpenAiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true, 'ai_provider': 'openai'},
        aiClient: aiClient,
      );
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, isNull);
      expect(panggilanAi, 0);
      expect(state.aiPlan!.source, PlanSource.simulation);
      expect(state.aiNotice,
          contains('Kunci API DeepSeek belum diatur di Pengaturan'));
      await state.tutup();
    });

    test('kegagalan provider OpenAI (401) mengisi aiError dan menawarkan simulasi',
        () async {
      final aiClient = MockClient(
          (_) async => http.Response('{"error":"unauthorized"}', 401));
      final state = await buatAppStateTes(
        prefs: {
          'ai_consent': true,
          'ai_provider': 'openai',
          'openai_api_key': 'kunci-salah',
        },
        aiClient: aiClient,
      );
      final tugas = state.tugasBelumSelesai.take(2).toList();
      final err = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err, contains('Kunci API tidak valid'));
      expect(state.aiError, contains('Kunci API tidak valid'));
      expect(state.aiBisaSimulasi, isTrue);
      expect(state.aiPlan, isNull);

      final err2 = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
        paksaSimulasi: true,
      );
      expect(err2, isNull);
      expect(state.aiPlan!.source, PlanSource.simulation);
      await state.tutup();
    });

    test('provider Gemini tetap bawaan dan mencatat penyedia serta model', () async {
      final aiClient = MockClient(
          (_) async => http.Response(responsGeminiValid(alokasiMenit: 20), 200));
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true, 'gemini_api_key': 'kunci-g'},
        aiClient: aiClient,
      );
      expect(state.aiProvider, AiProvider.gemini);
      expect(state.namaPenyediaAiAktif, 'Gemini');
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, isNull);
      expect(state.aiPlan!.source, PlanSource.gemini);
      expect(state.aiPlan!.providerName, 'Gemini');
      expect(state.aiPlan!.modelName, 'gemini-2.5-flash');
      await state.tutup();
    });

    test('hapus semua data mengembalikan provider ke Gemini dan membersihkan kunci',
        () async {
      final state = await buatAppStateTes(
        prefs: {
          'ai_consent': true,
          'ai_provider': 'openai',
          'openai_api_key': 'kunci-ds',
          'openai_base_url': 'https://api.openai.com/v1',
          'openai_model': 'gpt-4o-mini',
          'gemini_api_key': 'kunci-g',
        },
      );
      expect(state.aiProvider, AiProvider.openaiCompatible);
      expect(state.openaiKey, 'kunci-ds');
      final err = await state.hapusSemuaData();
      expect(err, isNull);
      expect(state.aiProvider, AiProvider.gemini);
      expect(state.openaiKey, isEmpty);
      expect(state.geminiKey, isEmpty);
      expect(state.aiTerkonfigurasi, isFalse);
      expect(state.openaiBaseUrl, kDefaultBaseUrlOpenAi);
      expect(state.openaiModel, 'deepseek-chat');
      await state.tutup();
    });
  });
}
