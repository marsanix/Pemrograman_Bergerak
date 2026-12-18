import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_exception.dart';
import '../core/attendance_calculator.dart';
import '../core/formatters.dart';
import '../data/app_database.dart';
import '../data/repositories/ai_history_repository.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/course_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/seed_data.dart';
import '../data/settings_repository.dart';
import '../models/ai_provider.dart';
import '../models/attendance_record.dart';
import '../models/course.dart';
import '../models/status_sinkron.dart';
import '../models/study_plan.dart';
import '../models/task_item.dart';
import '../services/ai_guardrails.dart';
import '../services/ai_service.dart';
import '../services/koneksi_service.dart';
import '../services/supabase_service.dart';

/// Sumber kebenaran (single source of truth) aplikasi.
///
/// Semua data inti (mata kuliah, kehadiran, tugas) disimpan di SQLite lokal
/// lebih dulu (offline-first). Layanan jaringan (layanan AI dan Supabase)
/// hanya bersifat pelengkap dan selalu punya jalur fallback.
class AppState extends ChangeNotifier {
  final SettingsRepository settings;
  final AiService aiService;
  final SupabaseService supabaseService;
  final KoneksiService koneksiService;

  /// Jeda pemeriksaan koneksi internet berkala. Nilai null menonaktifkan
  /// pemeriksaan berkala (dipakai pengujian).
  final Duration? intervalCekKoneksi;

  final Future<Database> Function() _openDatabase;
  final DateTime Function() _now;

  AppState({
    SettingsRepository? settings,
    Future<Database> Function()? openDatabaseFn,
    AiService? aiService,
    SupabaseService? supabaseService,
    KoneksiService? koneksiService,
    DateTime Function()? now,
    this.intervalCekKoneksi = const Duration(seconds: 30),
  })  : settings = settings ?? SettingsRepository(),
        aiService = aiService ?? AiService(),
        supabaseService = supabaseService ?? SupabaseService(),
        koneksiService = koneksiService ?? KoneksiService(),
        _openDatabase = openDatabaseFn ?? bukaDatabaseAplikasi,
        _now = now ?? DateTime.now;

  Database? _db;
  CourseRepository? _courseRepo;
  AttendanceRepository? _attendanceRepo;
  TaskRepository? _taskRepo;
  AiHistoryRepository? _aiRepo;

  // ---------- Status umum ----------
  bool _memuat = true;
  String? _errorInisialisasi;
  bool get memuat => _memuat;
  String? get errorInisialisasi => _errorInisialisasi;

  // ---------- Data lokal ----------
  List<Course> _courses = [];
  List<AttendanceRecord> _attendance = [];
  List<TaskItem> _tasks = [];
  List<AiHistoryEntry> _aiHistory = [];

  List<Course> get courses => List.unmodifiable(_courses);
  List<AttendanceRecord> get attendance => List.unmodifiable(_attendance);
  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  List<AiHistoryEntry> get aiHistory => List.unmodifiable(_aiHistory);

  // ---------- Pengaturan ----------
  bool _aiConsent = false;
  AiProvider _aiProvider = AiProvider.gemini;
  String _geminiKey = '';
  String _geminiModel = SettingsRepository.kDefaultGeminiModel;
  String _openaiKey = '';
  String _openaiBaseUrl = kDefaultBaseUrlOpenAi;
  String _openaiModel = 'deepseek-chat';
  String _supabaseUrl = '';
  String _supabasePublishableKey = '';
  String _deviceId = '';
  bool _modeOfflineSimulasi = false;
  DateTime? _lastSyncTime;

  bool get aiConsent => _aiConsent;

  /// Provider AI yang sedang dipilih lewat konfigurasi statis AppConfig
  /// (Gemini atau OpenAI-compatible).
  AiProvider get aiProvider => _aiProvider;

  // ----- Gemini -----
  String get geminiKey => _geminiKey;
  bool get geminiTerkonfigurasi => _geminiKey.isNotEmpty;
  String get geminiModel => _geminiModel;

  // ----- OpenAI-compatible (DeepSeek, OpenAI, OpenRouter, model lokal, dll.) -----
  String get openaiKey => _openaiKey;
  String get openaiBaseUrl => _openaiBaseUrl;
  String get openaiModel => _openaiModel;

  // ----- Ringkasan provider aktif -----
  String get aiKey => _aiProvider.isGemini ? _geminiKey : _openaiKey;
  bool get aiTerkonfigurasi => aiKey.isNotEmpty;
  String get aiModel => _aiProvider.isGemini ? _geminiModel : _openaiModel;
  String get aiBaseUrl => _aiProvider.isGemini ? '' : _openaiBaseUrl;

  /// Nama pendek penyedia aktif untuk label UI, misalnya "Gemini",
  /// "DeepSeek", atau "OpenAI".
  String get namaPenyediaAiAktif => namaPenyediaAi(_aiProvider, _openaiBaseUrl);

  String get supabaseUrl => _supabaseUrl;
  String get supabasePublishableKey => _supabasePublishableKey;
  bool get supabaseTerkonfigurasi =>
      _supabaseUrl.isNotEmpty && _supabasePublishableKey.isNotEmpty;
  String get deviceId => _deviceId;
  bool get modeOfflineSimulasi => _modeOfflineSimulasi;
  DateTime? get lastSyncTime => _lastSyncTime;

  /// True bila panggilan jaringan terakhir gagal karena masalah koneksi.
  bool _offlineTerdeteksi = false;
  bool get offlineTerdeteksi => _offlineTerdeteksi;

  // ---------- Koneksi ke penyedia AI ----------
  StatusKoneksi _statusKoneksi = StatusKoneksi.memeriksa;
  Future<bool>? _cekKoneksiAktif;

  /// Status koneksi ke penyedia AI. Saat mode simulasi offline aktif,
  /// status selalu dianggap offline.
  StatusKoneksi get statusKoneksi =>
      _modeOfflineSimulasi ? StatusKoneksi.offline : _statusKoneksi;

  /// True bila koneksi ke penyedia AI sedang online.
  bool get aiOnline => statusKoneksi == StatusKoneksi.online;

  /// True bila pemeriksaan koneksi sedang berjalan.
  bool get sedangMemeriksaKoneksi =>
      statusKoneksi == StatusKoneksi.memeriksa;

  Timer? _timerKoneksi;
  bool _ditutup = false;

  /// Memulai pemeriksaan koneksi internet berkala agar status selalu segar.
  void _mulaiPemantauanKoneksi() {
    final interval = intervalCekKoneksi;
    if (interval == null || _timerKoneksi != null) return;
    _timerKoneksi = Timer.periodic(interval, (_) {
      if (_ditutup) return;
      unawaited(periksaKoneksiAi());
    });
  }

  /// Memeriksa ulang koneksi ke host penyedia AI dan memperbarui status.
  Future<bool> periksaKoneksiAi() async {
    if (_modeOfflineSimulasi) {
      _statusKoneksi = StatusKoneksi.offline;
      _offlineTerdeteksi = true;
      notifyListeners();
      return false;
    }
    final aktif = _cekKoneksiAktif;
    if (aktif != null) return aktif;

    _statusKoneksi = StatusKoneksi.memeriksa;
    notifyListeners();
    final future = _lakukanCekKoneksi();
    _cekKoneksiAktif = future;
    try {
      return await future;
    } finally {
      _cekKoneksiAktif = null;
    }
  }

  Future<bool> _lakukanCekKoneksi() async {
    final target = KoneksiService.targetProvider(_aiProvider, aiBaseUrl);
    final hasil = await koneksiService.cekKoneksi(target);
    if (_ditutup) return hasil;
    _statusKoneksi = hasil ? StatusKoneksi.online : StatusKoneksi.offline;
    _offlineTerdeteksi = !hasil;
    // Saat koneksi kembali tersedia, kirim perubahan lokal yang tertunda.
    if (hasil && _perluSinkronOtomatis) {
      _jadwalkanSinkronOtomatis();
    }
    notifyListeners();
    return hasil;
  }

  // ---------- Sinkronisasi ----------
  bool _syncing = false;
  String? _syncError;
  String? _syncMessage;
  bool _perluSinkronOtomatis = false;
  Future<void>? _antreanSinkron;
  bool get syncing => _syncing;
  String? get syncError => _syncError;
  String? get syncMessage => _syncMessage;

  /// Status sinkronisasi cloud yang ditampilkan di layar Pengaturan.
  StatusSinkronCloud get statusSinkronCloud {
    if (!supabaseTerkonfigurasi) return StatusSinkronCloud.belumSiap;
    if (_modeOfflineSimulasi) return StatusSinkronCloud.offline;
    if (_syncing) return StatusSinkronCloud.menyinkronkan;
    if (statusKoneksi == StatusKoneksi.offline || _offlineTerdeteksi) {
      return StatusSinkronCloud.offline;
    }
    if (_syncError != null) return StatusSinkronCloud.gagal;
    if (statusKoneksi == StatusKoneksi.memeriksa) {
      return StatusSinkronCloud.memeriksa;
    }
    return StatusSinkronCloud.siap;
  }

  /// Jumlah catatan lokal yang belum pernah berhasil diunggah ke Supabase.
  int get jumlahBelumSinkron =>
      _attendance.where((a) => !a.synced).length + _tasks.where((t) => !t.synced).length;

  // ---------- AI ----------
  bool _aiLoading = false;
  StudyPlan? _aiPlan;
  String? _aiError;
  bool _aiBisaSimulasi = false;
  String? _aiNotice;
  String _aiPayloadPretty = '';
  int _aiRedactions = 0;
  List<String> _aiRedactionCategories = const [];

  bool get aiLoading => _aiLoading;
  StudyPlan? get aiPlan => _aiPlan;
  String? get aiError => _aiError;
  bool get aiBisaSimulasi => _aiBisaSimulasi;
  String? get aiNotice => _aiNotice;
  String get aiPayloadPretty => _aiPayloadPretty;
  int get aiRedactions => _aiRedactions;
  List<String> get aiRedactionCategories => _aiRedactionCategories;

  // =====================================================================
  // INISIALISASI
  // =====================================================================

  Future<void> init() async {
    if (_db != null) return;
    _memuat = true;
    _errorInisialisasi = null;
    try {
      await settings.init();
      _db = await _openDatabase();
      _courseRepo = CourseRepository(_db!);
      _attendanceRepo = AttendanceRepository(_db!);
      _taskRepo = TaskRepository(_db!);
      _aiRepo = AiHistoryRepository(_db!);

      _bacaPengaturan();
      await _muatData();

      // Seed data contoh (dummy) hanya sekali saat pertama kali dipakai.
      if (!settings.seeded && _courses.isEmpty && _tasks.isEmpty) {
        await _isiDataContohInternal();
        await settings.setSeeded(true);
        await _muatData();
      }

      _memuat = false;
      notifyListeners();
      _mulaiPemantauanKoneksi();
      unawaited(periksaKoneksiAi());
    } catch (e) {
      _memuat = false;
      _errorInisialisasi =
          'Gagal memuat penyimpanan lokal aplikasi. Coba muat ulang.\nDetail: $e';
      notifyListeners();
    }
  }

  void _bacaPengaturan() {
    _aiConsent = settings.aiConsent;
    _aiProvider = settings.aiProvider;
    _geminiKey = settings.geminiApiKey;
    _geminiModel = settings.geminiModel;
    _openaiKey = settings.openaiApiKey;
    _openaiBaseUrl = settings.openaiBaseUrl;
    _openaiModel = settings.openaiModel;
    _supabaseUrl = settings.supabaseUrl;
    _supabasePublishableKey = settings.supabasePublishableKey;
    _modeOfflineSimulasi = settings.offlineSimulation;
    _lastSyncTime = settings.lastSyncTime;
    _perluSinkronOtomatis = settings.syncPending;
    _deviceId = '';
    unawaited(settings.getOrCreateDeviceId().then((id) {
      _deviceId = id;
      notifyListeners();
    }));
  }

  Future<void> _muatData() async {
    _courses = await _courseRepo!.getAll();
    _attendance = await _attendanceRepo!.getAll();
    _tasks = await _taskRepo!.getAll();
    _aiHistory = await _aiRepo!.getRecent(limit: 5);
  }

  Future<void> _muatUlangDanBeriTahu() async {
    await _muatData();
    notifyListeners();
  }

  /// Dipanggil setelah perubahan data lokal tersimpan. Bila Supabase siap dan
  /// perangkat online, data langsung diunggah di latar belakang.
  Future<void> _muatUlangBeriTahuDanSinkron() async {
    await _muatUlangDanBeriTahu();
    _jadwalkanSinkronOtomatis();
  }

  String _idBaru(String prefix) =>
      '$prefix-${_now().microsecondsSinceEpoch}-${Random().nextInt(0xFFFF).toRadixString(16)}';

  // =====================================================================
  // QUERY / TURUNAN DATA
  // =====================================================================

  Course? courseById(String? id) {
    if (id == null) return null;
    for (final c in _courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<AttendanceRecord> kehadiranUntuk(String courseId) =>
      _attendance.where((a) => a.courseId == courseId).toList();

  AttendanceStats statistik(Course course) => AttendanceStats.fromRecords(
        kehadiranUntuk(course.id),
        totalMeetings: course.totalMeetings,
        minPercent: course.minAttendancePercent,
      );

  AttendanceRecord? kehadiranPada(String courseId, DateTime tanggal) {
    final key = dateKey(tanggal);
    for (final a in _attendance) {
      if (a.courseId == courseId && a.date == key) return a;
    }
    return null;
  }

  List<TaskItem> get tugasBelumSelesai =>
      _tasks.where((t) => !t.isDone).toList()
        ..sort((a, b) => a.deadline.compareTo(b.deadline));

  // =====================================================================
  // CRUD MATA KULIAH
  // =====================================================================

  Future<String?> simpanMataKuliah(Course course, {bool baru = false}) async {
    try {
      if (baru) {
        await _courseRepo!.insert(course);
      } else {
        await _courseRepo!.update(course);
      }
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal menyimpan mata kuliah. Periksa kembali data Anda.';
    }
  }

  Future<String?> hapusMataKuliah(String id) async {
    try {
      await _courseRepo!.delete(id);
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal menghapus mata kuliah.';
    }
  }

  // =====================================================================
  // CRUD KEHADIRAN
  // =====================================================================

  /// Mencatat kehadiran. Bila tanggal yang sama sudah tercatat untuk mata
  /// kuliah tersebut, catatan lama diperbarui (tidak membuat duplikat).
  Future<String?> catatKehadiran({
    required String courseId,
    required DateTime tanggal,
    required AttendanceStatus status,
    String note = '',
  }) async {
    try {
      final key = dateKey(tanggal);
      final existing =
          await _attendanceRepo!.getByCourseAndDate(courseId, key);
      final sekarang = _now().toIso8601String();
      final catatan = note.trim();
      if (existing != null) {
        await _attendanceRepo!.update(existing.copyWith(
          status: status,
          note: catatan,
          updatedAt: sekarang,
          synced: false,
        ));
      } else {
        await _attendanceRepo!.insert(buatCatatanKehadiran(
          id: _idBaru('att'),
          courseId: courseId,
          tanggal: tanggal,
          status: status,
          note: catatan,
        ));
      }
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal menyimpan catatan kehadiran.';
    }
  }

  Future<String?> hapusKehadiran(String id) async {
    try {
      await _attendanceRepo!.delete(id);
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal menghapus catatan kehadiran.';
    }
  }

  // =====================================================================
  // CRUD TUGAS
  // =====================================================================

  Future<String?> simpanTugas(TaskItem task, {bool baru = false}) async {
    try {
      if (baru) {
        await _taskRepo!.insert(task);
      } else {
        await _taskRepo!.update(task);
      }
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal menyimpan tugas. Periksa kembali data Anda.';
    }
  }

  Future<String?> ubahStatusTugas(TaskItem task, TaskStatus status) async {
    try {
      await _taskRepo!.update(task.copyWith(
        status: status,
        updatedAt: _now().toIso8601String(),
        synced: false,
      ));
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal mengubah status tugas.';
    }
  }

  Future<String?> hapusTugas(String id) async {
    try {
      await _taskRepo!.delete(id);
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal menghapus tugas.';
    }
  }

  // =====================================================================
  // PENGATURAN
  // =====================================================================

  Future<void> aturAiConsent(bool value) async {
    _aiConsent = value;
    await settings.setAiConsent(value);
    notifyListeners();
  }

  Future<void> aturModeOfflineSimulasi(bool value) async {
    _modeOfflineSimulasi = value;
    await settings.setOfflineSimulation(value);
    if (value) {
      _statusKoneksi = StatusKoneksi.offline;
      _offlineTerdeteksi = true;
    } else {
      _offlineTerdeteksi = false;
      _statusKoneksi = StatusKoneksi.memeriksa;
    }
    notifyListeners();
    if (!value) await periksaKoneksiAi();
  }

  // =====================================================================
  // ASISTEN AI (Generative AI + guardrail + fallback simulasi)
  // =====================================================================

  /// Membuat rencana belajar.
  ///
  /// - Bila perangkat offline atau mode simulasi offline aktif -> Asisten AI
  ///   tidak dapat digunakan; [aiError] diisi pesan status offline.
  /// - Bila [paksaSimulasi] true, belum setuju, atau kunci API kosong ->
  ///   memakai [RencanaSimulasi] (tanpa jaringan, hanya saat online).
  /// - Bila provider AI (Gemini atau OpenAI-compatible) gagal dengan kesalahan
  ///   server -> mengisi [aiError] dan [aiBisaSimulasi]. Kegagalan jaringan
  ///   mengubah status menjadi offline dan tidak menawarkan simulasi.
  Future<String?> buatRencanaBelajar({
    required List<TaskItem> tugasPilihan,
    required int menitTersedia,
    bool paksaSimulasi = false,
  }) async {
    _aiLoading = true;
    _aiError = null;
    _aiBisaSimulasi = false;
    _aiNotice = null;
    _aiPlan = null;
    notifyListeners();

    // Asisten AI hanya dapat digunakan saat perangkat memiliki koneksi ke
    // penyedia AI. Saat offline, hentikan lebih awal dengan status offline.
    final online = await periksaKoneksiAi();
    if (!online) {
      _aiLoading = false;
      _aiError = _modeOfflineSimulasi
          ? 'Mode simulasi offline aktif. Asisten AI tidak dapat digunakan saat offline.'
          : 'Status offline: tidak ada koneksi internet. Asisten AI tidak dapat digunakan sampai koneksi kembali.';
      _aiBisaSimulasi = false;
      notifyListeners();
      return _aiError;
    }

    AiPreparedRequest permintaan;
    try {
      permintaan = siapkanPermintaanAi(
        tasks: tugasPilihan,
        courses: _courses,
        availableMinutes: menitTersedia,
        now: _now(),
      );
    } on GuardrailBlockedException catch (e) {
      _aiLoading = false;
      _aiError = e.message;
      _aiBisaSimulasi = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _aiLoading = false;
      _aiError = 'Data tugas tidak dapat diproses: $e';
      notifyListeners();
      return _aiError;
    }

    // Simpan pratinjau payload yang benar-benar dikirim (untuk transparansi).
    _aiPayloadPretty = permintaan.payloadPretty;
    _aiRedactions = permintaan.redactions;
    _aiRedactionCategories = List.unmodifiable(permintaan.redactionCategories);

    final alasanSimulasi = <String>[];
    if (paksaSimulasi) {
      alasanSimulasi.add('Mode simulasi dipilih atas permintaan Anda.');
    }
    if (!_aiConsent) {
      alasanSimulasi.add(
          'Anda belum memberi persetujuan pengiriman data anonim ke AI.');
    }
    if (aiKey.isEmpty) {
      final nama = namaPenyediaAiAktif;
      final caraIsi = _aiProvider.isGemini
          ? 'geminiApiKey di lib/core/app_config.dart atau --dart-define=GEMINI_API_KEY=... saat build'
          : 'openaiApiKey di lib/core/app_config.dart atau --dart-define=OPENAI_API_KEY=... '
              '(dengan AI_PROVIDER=openai) saat build';
      alasanSimulasi.add(
          'Kunci API $nama belum dikonfigurasi. Isi $caraIsi.');
    }

    if (alasanSimulasi.isNotEmpty) {
      final plan = RencanaSimulasi.buat(
        tugas: permintaan.tasks,
        availableMinutes: permintaan.availableMinutes,
        now: _now(),
      );
      await _simpanHasilAi(
        permintaan,
        plan,
        notice: 'Mode simulasi lokal dipakai karena: ${alasanSimulasi.join(' ')}',
      );
      _aiLoading = false;
      notifyListeners();
      return null;
    }

    try {
      final plan = await aiService.mintaRencana(
        provider: _aiProvider,
        baseUrl: aiBaseUrl,
        permintaan: permintaan,
        apiKey: aiKey,
        model: aiModel,
        now: _now(),
      );
      _offlineTerdeteksi = false;
      final notice = permintaan.redactions > 0
          ? '${permintaan.redactions} bagian data pribadi disamarkan otomatis sebelum dikirim ke AI.'
          : null;
      await _simpanHasilAi(permintaan, plan, notice: notice);
      return null;
    } on AppException catch (e) {
      if (e.isNetwork) {
        _offlineTerdeteksi = true;
        _statusKoneksi = StatusKoneksi.offline;
        _aiBisaSimulasi = false;
      } else {
        _aiBisaSimulasi = true;
      }
      _aiError = e.message;
      return e.message;
    } on FormatException catch (e) {
      _aiError =
          'Jawaban AI tidak sesuai format yang diminta (${e.message}). '
          'Anda dapat mencoba lagi atau memakai rencana simulasi.';
      _aiBisaSimulasi = true;
      return _aiError;
    } catch (e) {
      _aiError =
          'Terjadi kesalahan tak terduga saat memproses jawaban AI. Coba lagi atau gunakan rencana simulasi.';
      _aiBisaSimulasi = true;
      return _aiError;
    } finally {
      _aiLoading = false;
      notifyListeners();
    }
  }

  Future<void> _simpanHasilAi(
    AiPreparedRequest permintaan,
    StudyPlan plan, {
    String? notice,
  }) async {
    _aiPlan = plan;
    _aiNotice = notice;
    _aiError = null;
    _aiBisaSimulasi = false;
    try {
      final entry = AiHistoryEntry(
        id: _idBaru('ai'),
        createdAt: plan.createdAt,
        source: plan.source,
        availableMinutes: plan.availableMinutes,
        taskCount: permintaan.tasks.length,
        redactionCount: permintaan.redactions,
        summary: plan.summary,
        plan: plan,
      );
      await _aiRepo!.insert(entry);
      _aiHistory = await _aiRepo!.getRecent(limit: 5);
    } catch (_) {
      // Kegagalan menyimpan riwayat tidak boleh menggagalkan rencana.
    }
  }

  void bersihkanHasilAi() {
    _aiPlan = null;
    _aiError = null;
    _aiNotice = null;
    _aiBisaSimulasi = false;
    notifyListeners();
  }

  Future<void> hapusRiwayatAi() async {
    await _aiRepo!.clear();
    _aiHistory = [];
    notifyListeners();
  }

  // =====================================================================
  // SINKRONISASI SUPABASE (opsional, unggah cadangan)
  // =====================================================================

  /// Menekan tombol Sinkronkan Sekarang di layar Pengaturan.
  Future<String?> sinkronkanSekarang() async {
    if (_syncing) return null;
    _syncError = null;
    _syncMessage = null;
    final err = await _unggahData();
    if (err == null) _perluSinkronOtomatis = false;
    return err;
  }

  /// Menjadwalkan sinkronisasi otomatis setelah ada perubahan data lokal.
  void _jadwalkanSinkronOtomatis() {
    if (_ditutup) return;
    _perluSinkronOtomatis = true;
    unawaited(settings.setSyncPending(true));
    if (_antreanSinkron != null) return;
    final future = _jalankanAntreanSinkron();
    _antreanSinkron = future;
    unawaited(future);
  }

  Future<void> _jalankanAntreanSinkron() async {
    try {
      await _prosesAntreanSinkronOtomatis();
    } finally {
      _antreanSinkron = null;
    }
  }

  Future<void> _prosesAntreanSinkronOtomatis() async {
    while (_perluSinkronOtomatis) {
      if (_ditutup) return;
      if (!supabaseTerkonfigurasi) {
        _perluSinkronOtomatis = false;
        return;
      }
      if (_modeOfflineSimulasi) return;
      if (statusKoneksi == StatusKoneksi.offline || _offlineTerdeteksi) {
        // Perubahan tetap tertunda dan dikirim saat koneksi kembali online.
        return;
      }
      if (_syncing) return;
      _perluSinkronOtomatis = false;
      final err = await _unggahData();
      if (err != null) {
        if (_offlineTerdeteksi) {
          // Gangguan jaringan: coba lagi otomatis saat koneksi kembali.
          _perluSinkronOtomatis = true;
        }
        return;
      }
    }
  }

  Future<String?> _unggahData() async {
    if (_syncing) return null;
    if (!supabaseTerkonfigurasi) {
      _syncError =
          'Supabase belum dikonfigurasi. Isi SUPABASE_PUBLISHABLE_KEY di '
          'lib/core/app_config.dart lalu build ulang aplikasi.';
      notifyListeners();
      return _syncError;
    }
    if (_modeOfflineSimulasi) {
      _syncError =
          'Mode simulasi offline aktif. Matikan terlebih dahulu untuk sinkronisasi.';
      notifyListeners();
      return _syncError;
    }

    _syncing = true;
    notifyListeners();
    try {
      final idPerangkat = await settings.getOrCreateDeviceId();
      _deviceId = idPerangkat;
      final hasil = await supabaseService.unggah(
        url: _supabaseUrl,
        publishableKey: _supabasePublishableKey,
        deviceId: idPerangkat,
        courses: _courses.map((c) => c.toSyncMap(idPerangkat)).toList(),
        attendance: _attendance.map((a) => a.toSyncMap(idPerangkat)).toList(),
        tasks: _tasks.map((t) => t.toSyncMap(idPerangkat)).toList(),
      );
      await _attendanceRepo!.markSynced(_attendance.map((a) => a.id).toList());
      await _taskRepo!.markSynced(_tasks.map((t) => t.id).toList());
      final waktu = _now();
      await settings.setLastSyncTime(waktu);
      await settings.setSyncPending(false);
      _lastSyncTime = waktu;
      _offlineTerdeteksi = false;
      _statusKoneksi = StatusKoneksi.online;
      _syncError = null;
      _syncMessage =
          'Sinkronisasi berhasil: ${hasil.courses} mata kuliah, ${hasil.attendance} catatan kehadiran, dan ${hasil.tasks} tugas diunggah.';
      await _muatData();
      return null;
    } on AppException catch (e) {
      if (e.isNetwork) {
        _offlineTerdeteksi = true;
        _statusKoneksi = StatusKoneksi.offline;
      }
      _syncError = e.message;
      _syncMessage = null;
      return e.message;
    } catch (e) {
      _syncError = 'Sinkronisasi gagal karena kesalahan tak terduga.';
      _syncMessage = null;
      return _syncError;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  /// Menunggu antrean sinkronisasi otomatis selesai (dipakai pengujian).
  @visibleForTesting
  Future<void> tungguSinkronOtomatis() async {
    while (_antreanSinkron != null) {
      final aktif = _antreanSinkron;
      if (aktif == null) break;
      await aktif;
    }
  }

  // =====================================================================
  // DATA CONTOH, EKSPOR, HAPUS DATA
  // =====================================================================

  Future<void> _isiDataContohInternal() async {
    final contoh = DataContoh.buat(now: _now());
    for (final c in contoh.courses) {
      await _courseRepo!.insert(c);
    }
    for (final a in contoh.attendance) {
      await _attendanceRepo!.insert(a);
    }
    for (final t in contoh.tasks) {
      await _taskRepo!.insert(t);
    }
  }

  /// Mengganti seluruh data mata kuliah/kehadiran/tugas dengan data contoh.
  Future<String?> muatUlangDataContoh() async {
    try {
      await _taskRepo!.deleteAll();
      await _attendanceRepo!.deleteAll();
      await _courseRepo!.deleteAll();
      await _isiDataContohInternal();
      _aiPlan = null;
      _aiError = null;
      _aiNotice = null;
      await settings.setSeeded(true);
      await _muatUlangBeriTahuDanSinkron();
      return null;
    } catch (e) {
      return 'Gagal memuat data contoh.';
    }
  }

  /// Menghapus semua data lokal + seluruh pengaturan (termasuk kunci API).
  Future<String?> hapusSemuaData() async {
    try {
      await _taskRepo!.deleteAll();
      await _attendanceRepo!.deleteAll();
      await _courseRepo!.deleteAll();
      await _aiRepo!.clear();
      await settings.resetAll();
      // Cegah seed otomatis setelah penghapusan atas permintaan pengguna.
      await settings.setSeeded(true);

      _courses = [];
      _attendance = [];
      _tasks = [];
      _aiHistory = [];
      _aiPlan = null;
      _aiError = null;
      _aiNotice = null;
      _aiPayloadPretty = '';
      _aiRedactions = 0;
      _aiRedactionCategories = const [];
      _syncError = null;
      _syncMessage = null;
      _perluSinkronOtomatis = false;
      _bacaPengaturan();
      await _muatData();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal menghapus data.';
    }
  }

  /// Ekspor data lokal (tanpa kunci API/pengaturan) ke JSON untuk portabilitas.
  String buatEksporJson() {
    final data = <String, Object?>{
      'aplikasi': 'HadirKuliah',
      'format': 1,
      'diekspor_pada': _now().toIso8601String(),
      'mata_kuliah': _courses.map((c) => c.toMap()).toList(),
      'kehadiran': _attendance
          .map((a) => {
                'id': a.id,
                'course_id': a.courseId,
                'date': a.date,
                'status': a.status.code,
                'note': a.note,
                'updated_at': a.updatedAt,
              })
          .toList(),
      'tugas': _tasks
          .map((t) => {
                'id': t.id,
                'course_id': t.courseId,
                'title': t.title,
                'notes': t.notes,
                'deadline': t.deadline.toIso8601String(),
                'estimated_minutes': t.estimatedMinutes,
                'priority': t.priority.code,
                'status': t.status.code,
                'updated_at': t.updatedAt,
              })
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> tutup() async {
    _ditutup = true;
    _timerKoneksi?.cancel();
    _timerKoneksi = null;
    await _db?.close();
  }

  @override
  void dispose() {
    _ditutup = true;
    _timerKoneksi?.cancel();
    _timerKoneksi = null;
    super.dispose();
  }
}
