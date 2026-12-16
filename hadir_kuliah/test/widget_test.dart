import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadir_kuliah/core/theme.dart';
import 'package:hadir_kuliah/models/ai_provider.dart';
import 'package:hadir_kuliah/models/study_plan.dart';
import 'package:hadir_kuliah/screens/ai_planner_screen.dart';
import 'package:hadir_kuliah/screens/home_shell.dart';
import 'package:hadir_kuliah/state/app_state.dart';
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

void main() {
  testWidgets('Beranda menampilkan ringkasan & mencatat kehadiran hari ini',
      (tester) async {
    _siapkanLayar(tester);
    late AppState state;
    await tester.runAsync(() async {
      state = await buatAppStateTes(tanpaIsolate: true);
    });
    addTearDown(() => tester.runAsync(state.tutup));

    await tester.pumpWidget(_aplikasi(state));
    await tester.pumpAndSettle();

    expect(find.text('HadirKuliah'), findsOneWidget);
    expect(find.text('Cuaca Kampus • Jakarta Selatan'), findsOneWidget);
    expect(find.text('Jadwal Hari Ini'), findsOneWidget);
    expect(find.text('Perhatian Kehadiran'), findsOneWidget);
    expect(find.text('Algoritma dan Pemrograman'), findsOneWidget);

    // Buka lembar catat kehadiran untuk mata kuliah hari ini (c1).
    final tombolCatat = find.text('Catat');
    await tester.ensureVisible(tombolCatat);
    await tester.pumpAndSettle();
    await tester.tap(tombolCatat);
    await tester.pumpAndSettle();

    expect(find.text('Catat Kehadiran'), findsOneWidget);
    expect(find.text('Status kehadiran'), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(state.kehadiranPada('c1', DateTime.now()), isNotNull);
    expect(find.text('Sudah dicatat'), findsOneWidget);
    expect(find.text('Kehadiran tersimpan di perangkat.'), findsOneWidget);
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

  testWidgets('Asisten AI: pilih semua tugas -> rencana mode simulasi tampil',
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
    expect(find.text('Asisten Rencana Belajar'), findsOneWidget);
    expect(find.text('Pilih tugas (0 dipilih)'), findsOneWidget);

    await tester.tap(find.text('Pilih semua'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih tugas (5 dipilih)'), findsOneWidget);

    // Tanpa persetujuan & kunci API -> tombol memakai mode simulasi.
    final tombol = find.text('Buat Rencana (Mode Simulasi)');
    await tester.scrollUntilVisible(tombol, 300, scrollable: _scrollAi());
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    expect(state.aiPlan, isNotNull);
    expect(state.aiPlan!.source, PlanSource.simulation);
    expect(state.aiHistory.length, 1);

    // Hasil rencana muncul di bawah tombol (ListView membangun item saat terlihat).
    await tester.scrollUntilVisible(
      find.text('Mode Simulasi (aturan lokal)'),
      250,
      scrollable: _scrollAi(),
    );
    expect(find.text('Mode Simulasi (aturan lokal)'), findsOneWidget);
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

    // Pita tetap tampil saat berpindah tab.
    await tester.tap(_navTab('Beranda'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Mode simulasi offline aktif'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Pengaturan: pilih OpenAI-compatible, simpan kunci DeepSeek, lalu pakai preset OpenAI',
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

    expect(find.text('Google Gemini'), findsOneWidget);
    final chipOpenAi = find.widgetWithText(ChoiceChip, 'OpenAI-compatible');
    await tester.ensureVisible(chipOpenAi);
    await tester.pumpAndSettle();
    await tester.tap(chipOpenAi);
    await tester.pumpAndSettle();

    expect(state.aiProvider, AiProvider.openaiCompatible);
    expect(state.aiModel, 'deepseek-chat');
    expect(find.text('Base URL API'), findsOneWidget);
    expect(find.text('Preset:'), findsOneWidget);

    // Field berurutan: Base URL, Kunci API, Nama model, lalu field Supabase.
    await tester.enterText(find.byType(TextField).at(1), 'kunci-uji-deepseek');
    final tombolSimpan = find.text('Simpan Pengaturan AI');
    await tester.ensureVisible(tombolSimpan);
    await tester.pumpAndSettle();
    await tester.tap(tombolSimpan);
    await tester.pumpAndSettle();

    expect(state.openaiKey, 'kunci-uji-deepseek');
    expect(state.openaiBaseUrl, 'https://api.deepseek.com');
    expect(state.openaiModel, 'deepseek-chat');
    expect(find.text('Hapus Kunci'), findsOneWidget);

    // Preset OpenAI mengisi Base URL dan model, lalu disimpan.
    final presetOpenAi = find.widgetWithText(ActionChip, 'OpenAI');
    await tester.ensureVisible(presetOpenAi);
    await tester.pumpAndSettle();
    await tester.tap(presetOpenAi);
    await tester.pumpAndSettle();
    await tester.ensureVisible(tombolSimpan);
    await tester.pumpAndSettle();
    await tester.tap(tombolSimpan);
    await tester.pumpAndSettle();

    expect(state.openaiBaseUrl, 'https://api.openai.com/v1');
    expect(state.openaiModel, 'gpt-4o-mini');
    expect(state.namaPenyediaAiAktif, 'OpenAI');
  });
}
