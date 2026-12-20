import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hadir_kuliah/core/attendance_calculator.dart';
import 'package:hadir_kuliah/models/ai_provider.dart';
import 'package:hadir_kuliah/models/attendance_record.dart';
import 'package:hadir_kuliah/models/course.dart';
import 'package:hadir_kuliah/models/status_sinkron.dart';
import 'package:hadir_kuliah/models/study_plan.dart';
import 'package:hadir_kuliah/models/task_item.dart';
import 'package:hadir_kuliah/services/koneksi_service.dart';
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
      await state.tutup();
    });

    test('statistik kehadiran dan daftar tugas belum selesai', () async {
      final state = await buatAppStateTes();
      final c1 = state.courseById('c1')!;
      final s1 = state.statistik(c1);
      expect(s1.percent, 80);
      expect(s1.risk, AttendanceRisk.aman);

      final c4 = state.courseById('c4')!;
      expect(state.statistik(c4).risk, AttendanceRisk.melebihiBatas);

      final aktif = state.tugasBelumSelesai;
      expect(aktif.length, 5);
      expect(aktif.first.id, 't5'); // tugas terlambat paling lama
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
      expect(state.tugasBelumSelesai.length, 6);

      expect(await state.ubahStatusTugas(tugas, TaskStatus.done), isNull);
      expect(state.tasks.firstWhere((t) => t.id == 'task-baru').isDone, isTrue);
      expect(state.tugasBelumSelesai.length, 5);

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

  group('Asisten AI', () {
    test('tanpa persetujuan -> Asisten AI ditolak, 0 panggilan AI', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(
        geminiApiKey: 'kunci-tes',
        aiClient: aiClient,
      );
      final tugas = state.tugasBelumSelesai.take(2).toList();

      final err = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err, contains('Persetujuan'));
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNull);
      expect(state.aiError, contains('Persetujuan'));
      expect(state.aiHistory, isEmpty);
      await state.tutup();
    });

    test('guardrail: judul mengandung kata sandi/OTP diblokir sebelum dikirim', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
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
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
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

    test('Gemini gagal -> error tanpa fallback; coba lagi berhasil', () async {
      var panggilan = 0;
      final aiClient = MockClient((_) async {
        panggilan++;
        if (panggilan == 1) return http.Response('error', 503);
        return http.Response(responsGeminiValid(alokasiMenit: 30), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        aiClient: aiClient,
      );
      final tugas = state.tugasBelumSelesai.take(2).toList();

      final err = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err, contains('bermasalah'));
      expect(state.aiError, contains('bermasalah'));
      expect(state.aiPlan, isNull);
      expect(state.aiHistory, isEmpty);

      final err2 = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err2, isNull);
      expect(panggilan, 2);
      expect(state.aiPlan!.source, PlanSource.gemini);
      expect(state.aiError, isNull);
      expect(state.aiHistory.length, 1);
      await state.tutup();
    });

    test('tanpa kunci API -> Asisten AI tidak dapat digunakan', () async {
      var panggilanAi = 0;
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        aiClient: MockClient((_) async {
          panggilanAi++;
          return http.Response(responsGeminiValid(), 200);
        }),
      );
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, contains('belum dikonfigurasi'));
      expect(err, contains('geminiApiKey'));
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNull);
      expect(state.aiHistory, isEmpty);
      await state.tutup();
    });

    test('mode offline aktif -> Asisten AI tidak dapat digunakan', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        aiClient: aiClient,
      );
      await state.aturModeOfflineSimulasi(true);
      expect(state.aiOnline, isFalse);
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, contains('Mode simulasi offline aktif'));
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNull);
      await state.tutup();
    });

    test('tidak ada koneksi internet -> status offline dan AI tidak dipanggil',
        () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsGeminiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        aiClient: aiClient,
        online: false,
      );
      await state.periksaKoneksiAi();
      expect(state.statusKoneksi, StatusKoneksi.offline);
      expect(state.aiOnline, isFalse);

      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, contains('Status offline'));
      expect(state.aiError, contains('tidak ada koneksi internet'));
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNull);
      await state.tutup();
    });

    test('event perubahan koneksi dari pemantau langsung memicu periksa ulang',
        () async {
      var online = true;
      void Function()? picuPerubahan;
      var dilepas = false;
      final state = await buatAppStateTes(
        cekKoneksi: (_, _) async => online,
        pasangPemantau: (onPerubahan) {
          picuPerubahan = onPerubahan;
          return () => dilepas = true;
        },
      );
      expect(picuPerubahan, isNotNull);
      await state.periksaKoneksiAi();
      expect(state.statusKoneksi, StatusKoneksi.online);

      online = false;
      picuPerubahan!();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state.statusKoneksi, StatusKoneksi.offline);

      online = true;
      picuPerubahan!();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state.statusKoneksi, StatusKoneksi.online);

      await state.tutup();
      expect(dilepas, isTrue);
    });

    test('koneksi kembali online setelah diperiksa ulang', () async {
      var online = false;
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        cekKoneksi: (_, _) async => online,
      );
      expect(await state.periksaKoneksiAi(), isFalse);
      expect(state.statusKoneksi, StatusKoneksi.offline);

      online = true;
      expect(await state.periksaKoneksiAi(), isTrue);
      expect(state.statusKoneksi, StatusKoneksi.online);
      expect(state.aiOnline, isTrue);
      await state.tutup();
    });

    test('hapus riwayat AI', () async {
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        aiClient: MockClient(
            (_) async => http.Response(responsGeminiValid(), 200)),
      );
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
    const supaUrl = 'https://contoh.supabase.co';
    const supaKey = 'publishable-key';

    test('belum dikonfigurasi -> pesan jelas', () async {
      final state = await buatAppStateTes(
        supabaseUrl: '',
        supabasePublishableKey: '',
      );
      final err = await state.sinkronkanSekarang();
      expect(err, contains('belum dikonfigurasi'));
      expect(err, contains('app_config.dart'));
      expect(state.syncError, contains('belum dikonfigurasi'));
      await state.tutup();
    });

    test('Project URL dari tautan dashboard dinormalkan saat dibaca',
        () async {
      final paths = <String>[];
      final client = MockClient((req) async {
        paths.add(req.url.toString());
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        supabaseUrl:
            'https://supabase.com/dashboard/project/bvlnsdacxuumgsshozdu',
        supabasePublishableKey: 'publishable-key',
        supabaseClient: client,
      );
      expect(state.supabaseUrl, 'https://bvlnsdacxuumgsshozdu.supabase.co');

      final err = await state.sinkronkanSekarang();
      expect(err, isNull);
      expect(paths.first,
          'https://bvlnsdacxuumgsshozdu.supabase.co/rest/v1/hk_courses?on_conflict=id');
      await state.tutup();
    });

    test('sukses: unggah 3 tabel, tandai tersinkron', () async {
      final paths = <String>[];
      final client = MockClient((req) async {
        paths.add(req.url.path);
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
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

      // Perubahan baru otomatis diunggah ulang ke Supabase.
      final sebelumPerubahan = paths.length;
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: DateTime(2026, 1, 6),
        status: AttendanceStatus.hadirOnline,
      );
      await state.tungguSinkronOtomatis();
      expect(paths.length, sebelumPerubahan + 3);
      expect(state.jumlahBelumSinkron, 0);
      expect(state.kehadiranPada('c2', DateTime(2026, 1, 6))!.synced, isTrue);
      expect(state.statusSinkronCloud, StatusSinkronCloud.siap);
      await state.tutup();
    });

    test('ID baris cloud unik per perangkat dan referensi course_id tetap cocok',
        () async {
      final bodyPerTabel = <String, List<dynamic>>{};
      final client = MockClient((req) async {
        bodyPerTabel[req.url.path] = jsonDecode(req.body) as List<dynamic>;
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
      );
      await state.periksaKoneksiAi();
      final now = DateTime.now();
      await state.simpanMataKuliah(
        Course(
          id: 'mk-baru',
          name: 'MK Baru',
          code: 'IF399',
          day: 1,
          startTime: '08:00',
          endTime: '10:00',
          createdAt: now.toIso8601String(),
        ),
        baru: true,
      );
      await state.tungguSinkronOtomatis();

      final dev = state.deviceId;
      expect(dev, isNotEmpty);
      final courses =
          bodyPerTabel['/rest/v1/hk_courses']!.cast<Map<String, dynamic>>();
      final attendance =
          bodyPerTabel['/rest/v1/hk_attendance']!.cast<Map<String, dynamic>>();
      final tasks =
          bodyPerTabel['/rest/v1/hk_tasks']!.cast<Map<String, dynamic>>();
      expect(courses.length, 5);
      expect(courses.every((c) => c['id'] == '$dev:${c['id'].toString().split(':').last}'),
          isTrue);
      expect(courses.any((c) => c['id'] == '$dev:mk-baru'), isTrue);
      expect(courses.any((c) => c['id'] == '$dev:c1'), isTrue);
      expect(attendance.every((a) => a['id'].startsWith('$dev:')), isTrue);
      expect(attendance.every((a) => a['course_id'].startsWith('$dev:')), isTrue);
      expect(tasks.every((t) => t['id'].startsWith('$dev:')), isTrue);
      expect(
        tasks
            .where((t) => t['course_id'] != null)
            .every((t) => t['course_id'].startsWith('$dev:')),
        isTrue,
      );
      await state.tutup();
    });

    test('tambah tugas otomatis diunggah ke Supabase saat online', () async {
      final paths = <String>[];
      final client = MockClient((req) async {
        paths.add(req.url.path);
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
      );
      await state.periksaKoneksiAi();
      expect(state.statusSinkronCloud, StatusSinkronCloud.siap);

      final now = DateTime.now();
      final tugas = TaskItem(
        id: 'task-otomatis',
        courseId: 'c2',
        title: 'Tugas otomatis sinkron',
        deadline: now.add(const Duration(days: 3)),
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );
      expect(await state.simpanTugas(tugas, baru: true), isNull);
      expect(state.tasks.firstWhere((t) => t.id == 'task-otomatis').synced,
          isFalse);
      await state.tungguSinkronOtomatis();

      expect(paths, [
        '/rest/v1/hk_courses',
        '/rest/v1/hk_attendance',
        '/rest/v1/hk_tasks',
      ]);
      expect(state.tasks.firstWhere((t) => t.id == 'task-otomatis').synced,
          isTrue);
      expect(state.lastSyncTime, isNotNull);
      await state.tutup();
    });

    test('offline: perubahan tertunda lalu terunggah otomatis saat online',
        () async {
      var online = false;
      var panggilan = 0;
      final client = MockClient((_) async {
        panggilan++;
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
        cekKoneksi: (_, _) async => online,
      );
      await state.periksaKoneksiAi();
      expect(state.statusSinkronCloud, StatusSinkronCloud.offline);

      final tanggal = DateTime(2026, 2, 2);
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: tanggal,
        status: AttendanceStatus.hadirOffline,
      );
      await state.tungguSinkronOtomatis();
      expect(panggilan, 0);
      expect(state.kehadiranPada('c2', tanggal)!.synced, isFalse);
      expect(state.statusSinkronCloud, StatusSinkronCloud.offline);

      online = true;
      expect(await state.periksaKoneksiAi(), isTrue);
      await state.tungguSinkronOtomatis();
      expect(panggilan, 3);
      expect(state.kehadiranPada('c2', tanggal)!.synced, isTrue);
      expect(state.jumlahBelumSinkron, 0);
      expect(state.statusSinkronCloud, StatusSinkronCloud.siap);
      await state.tutup();
    });

    test('gagal server saat sinkron otomatis -> status cloud gagal', () async {
      final client = MockClient((_) async => http.Response('error', 500));
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
      );
      await state.periksaKoneksiAi();
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: DateTime(2026, 2, 3),
        status: AttendanceStatus.izin,
      );
      await state.tungguSinkronOtomatis();
      expect(state.statusSinkronCloud, StatusSinkronCloud.gagal);
      expect(state.syncError, contains('bermasalah'));
      expect(state.offlineTerdeteksi, isFalse);
      expect(state.lastSyncTime, isNull);
      expect(state.kehadiranPada('c2', DateTime(2026, 2, 3))!.synced, isFalse);
      await state.tutup();
    });

    test('belum dikonfigurasi: perubahan tidak memicu jaringan, status belum siap',
        () async {
      var panggilan = 0;
      final client = MockClient((_) async {
        panggilan++;
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(supabaseClient: client);
      expect(state.statusSinkronCloud, StatusSinkronCloud.belumSiap);
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: DateTime(2026, 2, 4),
        status: AttendanceStatus.hadirOnline,
      );
      await state.tungguSinkronOtomatis();
      expect(panggilan, 0);
      expect(state.statusSinkronCloud, StatusSinkronCloud.belumSiap);
      await state.tutup();
    });

    test('mode simulasi offline: status offline, lalu tertunda sampai mode mati',
        () async {
      var panggilan = 0;
      final client = MockClient((_) async {
        panggilan++;
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
      );
      await state.aturModeOfflineSimulasi(true);
      expect(state.statusSinkronCloud, StatusSinkronCloud.offline);
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: DateTime(2026, 2, 5),
        status: AttendanceStatus.hadirOnline,
      );
      await state.tungguSinkronOtomatis();
      expect(panggilan, 0);

      await state.aturModeOfflineSimulasi(false);
      await state.tungguSinkronOtomatis();
      expect(panggilan, 3);
      expect(state.statusSinkronCloud, StatusSinkronCloud.siap);
      await state.tutup();
    });

    test('perubahan tertunda diingat setelah aplikasi dibuka ulang', () async {
      var panggilan = 0;
      final client = MockClient((_) async {
        panggilan++;
        return http.Response('', 201);
      });
      final state = await buatAppStateTes(
        prefs: {'sync_pending': true},
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
      );
      expect(await state.periksaKoneksiAi(), isTrue);
      await state.tungguSinkronOtomatis();
      expect(panggilan, 3);
      expect(state.statusSinkronCloud, StatusSinkronCloud.siap);
      await state.tutup();
    });

    test('pemantauan koneksi berkala memeriksa ulang secara otomatis', () async {
      var pemeriksaan = 0;
      final state = await buatAppStateTes(
        cekKoneksi: (_, _) async {
          pemeriksaan++;
          return true;
        },
        intervalCekKoneksi: const Duration(milliseconds: 20),
      );
      await state.periksaKoneksiAi();
      final awal = pemeriksaan;
      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(pemeriksaan, greaterThan(awal));
      await state.tutup();
    });

    test('gagal 404 -> tetap belum tersinkron & pesan panduan SQL', () async {
      final client = MockClient((_) async => http.Response('no table', 404));
      final state = await buatAppStateTes(
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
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
        supabaseUrl: supaUrl,
        supabasePublishableKey: supaKey,
        supabaseClient: client,
      );
      final err = await state.sinkronkanSekarang();
      expect(err, contains('Tidak dapat terhubung ke API Cloud'));
      expect(state.offlineTerdeteksi, isTrue);
      expect(state.jumlahBelumSinkron, 26);
      await state.tutup();
    });
  });

  group('Data & privasi', () {
    test('ekspor JSON berisi data lokal tanpa kunci API', () async {
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'AKU-JANGAN-BOCOR',
        supabaseUrl: 'https://contoh.supabase.co',
        supabasePublishableKey: 'anon-rahasia',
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
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
      );
      expect(state.courses, isNotEmpty);
      final err = await state.hapusSemuaData();
      expect(err, isNull);
      expect(state.courses, isEmpty);
      expect(state.tasks, isEmpty);
      expect(state.attendance, isEmpty);
      expect(state.aiHistory, isEmpty);
      expect(state.aiConsent, isFalse);
      // Konfigurasi statis di app_config.dart bukan data pengguna.
      expect(state.geminiKey, 'kunci-tes');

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
    test('provider DeepSeek lewat konfigurasi statis memanggil endpoint chat completions',
        () async {
      var panggilan = 0;
      late http.Request tertangkap;
      final aiClient = MockClient((req) async {
        panggilan++;
        tertangkap = req;
        return http.Response(responsOpenAiValid(alokasiMenit: 25), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        aiProvider: 'openai',
        openaiApiKey: 'kunci-ds',
        openaiBaseUrl: 'https://api.deepseek.com',
        openaiModel: 'deepseek-chat',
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

    test('konfigurasi statis provider OpenAI-compatible dipakai tanpa pengaturan aplikasi',
        () async {
      late http.Request tertangkap;
      final aiClient = MockClient((req) async {
        tertangkap = req;
        return http.Response(responsOpenAiValid(alokasiMenit: 30), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        aiProvider: 'openai',
        openaiBaseUrl: 'https://api.openai.com/v1',
        openaiApiKey: 'sk-tes',
        openaiModel: 'gpt-4o-mini',
        aiClient: aiClient,
      );
      expect(state.aiProvider, AiProvider.openaiCompatible);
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

    test('provider OpenAI-compatible tanpa kunci tidak dapat digunakan', () async {
      var panggilanAi = 0;
      final aiClient = MockClient((_) async {
        panggilanAi++;
        return http.Response(responsOpenAiValid(), 200);
      });
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        aiProvider: 'openai',
        aiClient: aiClient,
      );
      final err = await state.buatRencanaBelajar(
        tugasPilihan: state.tugasBelumSelesai.take(1).toList(),
        menitTersedia: 60,
      );
      expect(err, contains('belum dikonfigurasi'));
      expect(err, contains('openaiApiKey'));
      expect(panggilanAi, 0);
      expect(state.aiPlan, isNull);
      expect(state.aiHistory, isEmpty);
      await state.tutup();
    });

    test('kegagalan provider OpenAI (401) mengisi aiError tanpa fallback',
        () async {
      final aiClient = MockClient(
          (_) async => http.Response('{"error":"unauthorized"}', 401));
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        aiProvider: 'openai',
        openaiApiKey: 'kunci-salah',
        aiClient: aiClient,
      );
      final tugas = state.tugasBelumSelesai.take(2).toList();
      final err = await state.buatRencanaBelajar(
        tugasPilihan: tugas,
        menitTersedia: 90,
      );
      expect(err, contains('Kunci API tidak valid'));
      expect(state.aiError, contains('Kunci API tidak valid'));
      expect(state.aiPlan, isNull);
      expect(state.aiHistory, isEmpty);
      await state.tutup();
    });

    test('provider Gemini tetap bawaan dan mencatat penyedia serta model', () async {
      final aiClient = MockClient(
          (_) async => http.Response(responsGeminiValid(alokasiMenit: 20), 200));
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-g',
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

    test('hapus semua data tidak mengubah konfigurasi statis AI', () async {
      final state = await buatAppStateTes(
        prefs: {'ai_consent': true},
        aiProvider: 'openai',
        openaiApiKey: 'kunci-ds',
        openaiBaseUrl: 'https://api.openai.com/v1',
        openaiModel: 'gpt-4o-mini',
      );
      expect(state.aiProvider, AiProvider.openaiCompatible);
      expect(state.openaiKey, 'kunci-ds');
      final err = await state.hapusSemuaData();
      expect(err, isNull);
      expect(state.aiConsent, isFalse);
      // Konfigurasi statis di app_config.dart tetap sama setelah data dihapus.
      expect(state.aiProvider, AiProvider.openaiCompatible);
      expect(state.openaiKey, 'kunci-ds');
      expect(state.aiTerkonfigurasi, isTrue);
      expect(state.openaiBaseUrl, 'https://api.openai.com/v1');
      expect(state.openaiModel, 'gpt-4o-mini');
      await state.tutup();
    });
  });
}
