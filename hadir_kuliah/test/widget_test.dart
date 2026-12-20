import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadir_kuliah/core/theme.dart';
import 'package:hadir_kuliah/models/attendance_record.dart';
import 'package:hadir_kuliah/models/study_plan.dart';
import 'package:hadir_kuliah/screens/ai_planner_screen.dart';
import 'package:hadir_kuliah/screens/home_shell.dart';
import 'package:hadir_kuliah/screens/settings_screen.dart';
import 'package:hadir_kuliah/state/app_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_helpers.dart';

Widget _aplikasi(AppState state) => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.terang(),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [
          Locale('id', 'ID'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const HomeShell(),
      ),
    );

/// Ukuran layar ponsel tinggi agar sebagian besar konten langsung terlihat.
void _siapkanLayar(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1500);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _navTab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

Finder _scrollAi() => find
    .descendant(
      of: find.byType(AiPlannerScreen),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _scrollSettings() => find
    .descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  testWidgets('Jadwal: layar awal, buka detail mata kuliah, dan catat kehadiran',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(tanpaIsolate: true);
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    // Aplikasi dibuka di tab Jadwal, tanpa beranda dan cuaca.
    expect(find.text('Jadwal Kuliah'), findsOneWidget);
    expect(find.text('Status internet: Online'), findsOneWidget);
    expect(
      find.textContaining('Internet tersambung: aplikasi berjalan dalam mode online'),
      findsOneWidget,
    );
    expect(find.text('Algoritma dan Pemrograman'), findsOneWidget);
    expect(find.text('Jaringan Komputer'), findsOneWidget);
    expect(find.text('Cuaca Kampus'), findsNothing);

    // Buka detail mata kuliah lalu lembar catat kehadiran.
    await tester.tap(find.text('Algoritma dan Pemrograman'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Kehadiran (5)'), findsOneWidget);

    await tester.tap(find.text('Catat Kehadiran'));
    await tester.pumpAndSettle();
    expect(find.text('Status kehadiran'), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(state.kehadiranPada('c1', DateTime.now()), isNotNull);
    expect(find.text('Kehadiran tersimpan di perangkat.'), findsOneWidget);
    expect(find.text('Riwayat Kehadiran (6)'), findsOneWidget);
  });

  testWidgets('Navigasi tab Tugas, filter, dan tandai tugas selesai',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(tanpaIsolate: true);
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    await tester.tap(_navTab('Tugas'));
    await tester.pumpAndSettle();
    expect(find.text('Status internet: Online'), findsOneWidget);
    expect(find.text('Belum selesai'), findsOneWidget);
    expect(find.text('Laporan UTS: rancangan aplikasi presensi hybrid'),
        findsOneWidget);

    // Filter terlambat -> hanya tugas t5.
    await tester.tap(find.text('Terlambat'));
    await tester.pumpAndSettle();
    expect(find.text('Rangkuman materi subnetting'), findsOneWidget);
    expect(find.text('Laporan UTS: rancangan aplikasi presensi hybrid'),
        findsNothing);

    // Kembali ke semua lalu tandai tugas terlambat (t5) sebagai selesai.
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    final kartuT5 = find.ancestor(
      of: find.text('Rangkuman materi subnetting'),
      matching: find.byType(Card),
    );
    await tester.tap(find.descendant(of: kartuT5, matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();
    expect(state.tasks.firstWhere((t) => t.id == 't5').isDone, isTrue);
  });

  testWidgets('Asisten AI: pilih semua tugas -> rencana dari Gemini tampil',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(
        tanpaIsolate: true,
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        aiClient: MockClient(
            (_) async => http.Response(responsGeminiValid(alokasiMenit: 40), 200)),
      );
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    await tester.tap(_navTab('Asisten AI'));
    await tester.pumpAndSettle();
    expect(find.text('Asisten Rencana Belajar'), findsOneWidget);
    expect(find.text('Pilih tugas (0 dipilih)'), findsOneWidget);

    await tester.tap(find.text('Pilih semua'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih tugas (5 dipilih)'), findsOneWidget);

    final tombol = find.text('Buat Rencana dengan AI');
    await tester.scrollUntilVisible(tombol, 300, scrollable: _scrollAi());
    await tester.pumpAndSettle();
    expect(find.text('Buat Rencana Tanpa Internet (Simulasi)'), findsNothing);
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    expect(state.aiPlan, isNotNull);
    expect(state.aiPlan!.source, PlanSource.gemini);
    expect(state.aiHistory.length, 1);

    // Hasil rencana muncul di bawah tombol (ListView membangun item saat terlihat).
    await tester.scrollUntilVisible(
      find.text('Gemini AI'),
      250,
      scrollable: _scrollAi(),
    );
    expect(find.text('Gemini AI'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Alokasi Waktu'),
      200,
      scrollable: _scrollAi(),
    );
    expect(find.text('Alokasi Waktu'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tips'),
      200,
      scrollable: _scrollAi(),
    );
    await tester.scrollUntilVisible(
      find.text(
          'HadirKuliah tidak mengirim nama, NIM, email, nomor telepon, atau kredensial ke layanan AI.'),
      200,
      scrollable: _scrollAi(),
    );
    expect(
      find.text(
          'HadirKuliah tidak mengirim nama, NIM, email, nomor telepon, atau kredensial ke layanan AI.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Asisten AI: tombol nonaktif tanpa persetujuan atau tanpa kunci API',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(tanpaIsolate: true);
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();
    await tester.tap(_navTab('Asisten AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih semua'));
    await tester.pumpAndSettle();

    final tombol = find.widgetWithText(FilledButton, 'Buat Rencana dengan AI');
    await tester.scrollUntilVisible(tombol, 300, scrollable: _scrollAi());
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.scrollUntilVisible(
      find.textContaining('Aktifkan persetujuan'),
      150,
      scrollable: _scrollAi(),
    );
    expect(find.textContaining('Aktifkan persetujuan'), findsOneWidget);

    // Persetujuan aktif tetapi kunci API belum dikonfigurasi -> tetap nonaktif.
    await tester.runAsync(() async {
      await state.aturAiConsent(true);
    });
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);
    await tester.scrollUntilVisible(
      find.textContaining('Kunci API penyedia AI belum dikonfigurasi'),
      150,
      scrollable: _scrollAi(),
    );
    expect(find.textContaining('Kunci API penyedia AI belum dikonfigurasi'),
        findsOneWidget);
  });

  testWidgets('Form mata kuliah: validasi input wajib lalu simpan',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(tanpaIsolate: true);
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    await tester.tap(_navTab('Jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal Kuliah'), findsOneWidget);

    await tester.tap(find.text('Mata Kuliah')); // FAB
    await tester.pumpAndSettle();
    expect(find.text('Tambah Mata Kuliah'), findsOneWidget);

    // Simpan tanpa mengisi -> pesan validasi muncul.
    await tester.tap(find.text('Simpan Mata Kuliah'));
    await tester.pumpAndSettle();
    expect(find.text('Nama mata kuliah wajib diisi.'), findsOneWidget);
    expect(find.text('Kode mata kuliah wajib diisi.'), findsOneWidget);
    expect(state.courses.length, 4);

    await tester.enterText(
        find.byType(TextFormField).at(0), 'Kecerdasan Buatan');
    await tester.enterText(find.byType(TextFormField).at(1), 'IF301');
    await tester.ensureVisible(find.text('Simpan Mata Kuliah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Mata Kuliah'));
    await tester.pumpAndSettle();

    expect(state.courses.length, 5);
    expect(state.courses.any((c) => c.name == 'Kecerdasan Buatan'), isTrue);
    expect(find.text('Jadwal Kuliah'), findsOneWidget);
  });

  testWidgets('Mode simulasi offline menampilkan pita status di semua tab',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(tanpaIsolate: true);
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    await tester.tap(_navTab('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Mode simulasi offline'), findsOneWidget);

    await tester.tap(find.text('Mode simulasi offline'));
    await tester.pumpAndSettle();

    expect(state.modeOfflineSimulasi, isTrue);
    expect(
      find.textContaining(
          'Mode simulasi offline aktif. Fitur jaringan dimatikan'),
      findsOneWidget,
    );

    // Pita tetap tampil saat berpindah tab; indikator internet ikut offline.
    await tester.tap(_navTab('Jadwal'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
          'Mode simulasi offline aktif. Fitur jaringan dimatikan dan sinkronisasi cloud tertunda'),
      findsOneWidget,
    );
    expect(find.text('Status internet: Offline (mode simulasi offline)'),
        findsOneWidget);
    expect(
      find.textContaining('Mode simulasi offline aktif; fitur jaringan dan sinkronisasi cloud dinonaktifkan'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Pengaturan: hanya menampilkan status koneksi AI tanpa isian konfigurasi',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(
        tanpaIsolate: true,
        supabaseUrl: 'https://contoh.supabase.co',
        supabasePublishableKey: '',
        geminiApiKey: '',
      );
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    await tester.tap(_navTab('Pengaturan'));
    await tester.pumpAndSettle();

    expect(find.text('Status Koneksi & Konfigurasi AI'), findsOneWidget);
    expect(find.textContaining('Koneksi internet tersedia'), findsOneWidget);
    expect(
        find.textContaining('belum dikonfigurasi di lib/core/app_config.dart'),
        findsOneWidget);
    expect(find.textContaining('sehingga Asisten AI belum dapat digunakan'),
        findsOneWidget);
    expect(find.text('Periksa Koneksi Jaringan'), findsOneWidget);

    // Tombol Periksa Koneksi Jaringan jujur menyebut bahwa kunci belum diisi.
    await tester.tap(find.text('Periksa Koneksi Jaringan'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
          'Koneksi jaringan tersedia, tetapi kunci API penyedia AI belum dikonfigurasi'),
      findsOneWidget,
    );

    // Konfigurasi AI statis di AppConfig: tidak ada field isian, pilihan
    // provider, maupun tombol simpan/hapus kunci di layar Pengaturan.
    expect(find.text('Provider AI'), findsNothing);
    expect(find.text('Base URL API'), findsNothing);
    expect(find.text('Simpan Pengaturan AI'), findsNothing);
    expect(find.text('Hapus Kunci'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);

    // Supabase memakai konfigurasi statis AppConfig: tidak ada field isian
    // maupun tombol simpan, hanya status dan tombol sinkronisasi.
    await tester.scrollUntilVisible(
      find.textContaining('Supabase belum dikonfigurasi'),
      300,
      scrollable: _scrollSettings(),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Supabase belum dikonfigurasi'), findsOneWidget);
    expect(find.text('Sinkronkan Sekarang'), findsOneWidget);
    expect(find.text('Simpan Konfigurasi'), findsNothing);
    expect(find.text('Project URL'), findsNothing);

    // Card Data & Privasi dihapus; Tentang hanya berisi informasi aplikasi.
    await tester.scrollUntilVisible(
      find.text('Tentang Aplikasi'),
      300,
      scrollable: _scrollSettings(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(find.text('Tentang & Sumber Data'), findsNothing);
    expect(find.text('Data & Privasi'), findsNothing);
    expect(find.text('Ekspor data (JSON)'), findsNothing);
    expect(find.text('Hapus semua data'), findsNothing);
  });

  testWidgets(
      'Pengaturan: status Supabase siap lalu gagal mengikuti hasil sinkron otomatis',
      (tester) async {
    _siapkanLayar(tester);
    var gagal = false;
    final client = MockClient((_) async =>
        http.Response(gagal ? 'error' : '', gagal ? 500 : 201));
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(
        tanpaIsolate: true,
        supabaseUrl: 'https://contoh.supabase.co',
        supabasePublishableKey: 'publishable-key',
        supabaseClient: client,
      );
      await state.periksaKoneksiAi();
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();
    await tester.tap(_navTab('Pengaturan'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('Supabase siap dipakai'),
      300,
      scrollable: _scrollSettings(),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Supabase siap dipakai'), findsOneWidget);
    expect(find.textContaining('diunggah otomatis ke cloud'), findsOneWidget);

    await tester.runAsync(() async {
      gagal = true;
      await state.catatKehadiran(
        courseId: 'c2',
        tanggal: DateTime(2026, 3, 3),
        status: AttendanceStatus.hadirOnline,
      );
      await state.tungguSinkronOtomatis();
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Sinkronisasi cloud gagal'), findsOneWidget);
    expect(find.textContaining('tidak siap dipakai'), findsWidgets);
    expect(find.textContaining('Server Supabase sedang bermasalah'),
        findsOneWidget);
  });

  testWidgets(
      'Status offline: pita, Pengaturan, dan Asisten AI menampilkan keterangan offline',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(
        tanpaIsolate: true,
        prefs: {'ai_consent': true},
        geminiApiKey: 'kunci-tes',
        online: false,
      );
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    // Pita status offline tampil di tab awal, begitu juga indikator internet.
    expect(
      find.textContaining('Status offline: tidak ada koneksi internet'),
      findsWidgets,
    );
    expect(find.text('Status internet: Offline'), findsOneWidget);
    expect(
      find.textContaining('Internet terputus: aplikasi menjalani mode offline'),
      findsOneWidget,
    );
    await tester.tap(_navTab('Tugas'));
    await tester.pumpAndSettle();
    expect(find.text('Status internet: Offline'), findsOneWidget);
    await tester.tap(_navTab('Jadwal'));
    await tester.pumpAndSettle();

    // Pengaturan menampilkan status offline dan tombol periksa koneksi.
    await tester.tap(_navTab('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Status Koneksi & Konfigurasi AI'), findsOneWidget);
    expect(
      find.textContaining(
          'Status offline: tidak ada koneksi internet. Asisten AI tidak dapat digunakan'),
      findsWidgets,
    );
    expect(find.text('Periksa Koneksi Jaringan'), findsOneWidget);

    // Asisten AI menonaktifkan tombol buat rencana saat offline.
    await tester.tap(_navTab('Asisten AI'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Fitur Asisten AI tidak dapat digunakan'),
      findsOneWidget,
    );
    final tombolOffline = find.widgetWithText(
        FilledButton, 'Buat Rencana (Offline)');
    await tester.scrollUntilVisible(tombolOffline, 300,
        scrollable: _scrollAi());
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(tombolOffline).onPressed, isNull);
  });
}
