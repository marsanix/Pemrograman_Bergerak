// Alat evaluasi fitur Generative AI "Asisten Rencana Belajar".
//
// Menjalankan seluruh kasus uji pada assets/ai_test_cases.json terhadap
// pipeline aplikasi yang sesungguhnya (sanitizer -> prompt -> Gemini ->
// validator guardrail), lalu menulis laporan Markdown + JSON.
//
// Cara pakai (dari folder proyek hadir_kuliah):
//   Gemini API   : dart run tool/ai_eval.dart --key=KUNCI_GEMINI
//                  (atau set variabel lingkungan GEMINI_API_KEY)
//   Baseline     : dart run tool/ai_eval.dart --simulasi
//                  (menjalankan kasus fungsional dengan RencanaSimulasi
//                   aturan lokal, BUKAN keluaran AI generatif)
// Opsi lain:
//   --model=gemini-2.5-flash   --kasus=assets/ai_test_cases.json
//   --out=../docs/04-ai/xxx.md --json=../docs/04-ai/xxx.json
//   --jeda=1500                (jeda antar panggilan Gemini, milidetik)
//
// Tidak ada data pribadi asli yang diproses: seluruh input kasus uji adalah
// data dummy.
import 'dart:convert';
import 'dart:io';

import 'package:hadir_kuliah/core/app_exception.dart';
import 'package:hadir_kuliah/models/ai_provider.dart';
import 'package:hadir_kuliah/models/course.dart';
import 'package:hadir_kuliah/models/study_plan.dart';
import 'package:hadir_kuliah/models/task_item.dart';
import 'package:hadir_kuliah/services/ai_guardrails.dart';
import 'package:hadir_kuliah/services/ai_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class HasilKasus {
  final Map<String, dynamic> kasus;
  final List<Map<String, String>> cek = [];
  bool dijalankan = false;
  String status = 'TIDAK DIJALANKAN';
  String? payloadPretty;
  String? userMessage;
  String? rawOutput;
  String? error;
  String? blockedMessage;
  String? blockedCategory;
  int redaksi = 0;
  StudyPlan? plan;

  HasilKasus(this.kasus);

  String get id => kasus['id'] as String;
  String get mode => (kasus['mode'] ?? 'gemini') as String;
}

Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.contains('-h')) {
    stdout.writeln(_bantuan);
    return;
  }

  final pathKasus = _opsi(args, 'kasus') ?? 'assets/ai_test_cases.json';
  final provider = AiProvider.fromCode(
      _opsi(args, 'provider') ?? Platform.environment['AI_PROVIDER'] ?? 'gemini');
  final baseUrl = provider.isGemini
      ? ''
      : (_opsi(args, 'base-url') ??
              Platform.environment['OPENAI_BASE_URL'] ??
              kDefaultBaseUrlOpenAi)
          .trim()
          .replaceAll(RegExp(r'/+$'), '');
  final model = _opsi(args, 'model') ??
      (provider.isGemini ? 'gemini-2.5-flash' : modelBawaanOpenAi(baseUrl));
  final jedaMs = int.tryParse(_opsi(args, 'jeda') ?? '') ?? 1500;
  final key = _bacaKunci(provider, args);
  final paksaSimulasi = args.contains('--simulasi');
  final modeAi = !paksaSimulasi && key.isNotEmpty;

  final fileKasus = File(pathKasus);
  if (!fileKasus.existsSync()) {
    stderr.writeln('Berkas kasus uji tidak ditemukan: $pathKasus');
    exitCode = 2;
    return;
  }

  final dokumen =
      jsonDecode(fileKasus.readAsStringSync()) as Map<String, dynamic>;
  final acuan = DateTime.parse(dokumen['referensi_waktu'] as String);
  final daftarKasus =
      (dokumen['kasus'] as List).cast<Map<String, dynamic>>();

  String namaBerkas;
  if (!modeAi) {
    namaBerkas = 'hasil-evaluasi-mode-simulasi';
  } else if (provider.isGemini) {
    namaBerkas = 'hasil-evaluasi-gemini';
  } else {
    final slug = namaPenyediaAi(provider, baseUrl)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    namaBerkas =
        'hasil-evaluasi-${slug.isEmpty || slug == 'ai' ? 'openai-compatible' : slug}';
  }
  final outMd = _opsi(args, 'out') ?? '../docs/04-ai/$namaBerkas.md';
  final outJson = _opsi(args, 'json') ?? '../docs/04-ai/$namaBerkas.json';

  final namaAi = provider.isGemini ? 'Gemini' : namaPenyediaAi(provider, baseUrl);
  stdout.writeln(modeAi
      ? 'Menjalankan evaluasi dengan ${provider.label}'
          '${provider.isGemini ? '' : ' (base URL: $baseUrl)'} '
          'memakai model $model (${daftarKasus.length} kasus)...'
      : 'Kunci API tidak tersedia / --simulasi dipakai: menjalankan BASELINE SIMULASI LOKAL '
          '(bukan keluaran AI generatif).');

  final layanan = AiService();
  final hasil = <HasilKasus>[];
  for (final k in daftarKasus) {
    final h = await _jalankanKasus(
      k,
      acuan: acuan,
      modeAi: modeAi,
      provider: provider,
      baseUrl: baseUrl,
      apiKey: key,
      model: model,
      layanan: layanan,
    );
    hasil.add(h);
    stdout.writeln(
        '${h.id.padRight(6)} ${h.status.padRight(16)} ${h.kasus['judul']}');
    if (modeAi && h.mode == 'gemini' && h.dijalankan) {
      await Future<void>.delayed(Duration(milliseconds: jedaMs));
    }
  }

  final jumlahLulus = hasil.where((h) => h.status == 'LULUS').length;
  final jumlahGagal = hasil.where((h) => h.status == 'GAGAL').length;
  final jumlahSkip = hasil.where((h) => h.status == 'TIDAK DIJALANKAN').length;

  final md = _susunMarkdown(
    hasil: hasil,
    modeAi: modeAi,
    provider: provider,
    baseUrl: baseUrl,
    namaAi: namaAi,
    model: model,
    referensiWaktu: acuan,
    jumlahLulus: jumlahLulus,
    jumlahGagal: jumlahGagal,
    jumlahSkip: jumlahSkip,
    pathKasus: pathKasus,
  );
  final fMd = File(outMd);
  fMd.parent.createSync(recursive: true);
  fMd.writeAsStringSync(md);

  final fJson = File(outJson);
  fJson.parent.createSync(recursive: true);
  fJson.writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
    'dieksekusi_pada': DateTime.now().toIso8601String(),
    'mode': modeAi ? 'ai' : 'simulasi_lokal',
    'provider': modeAi ? provider.code : null,
    'provider_label': modeAi ? provider.label : null,
    'model': modeAi ? model : null,
    'base_url': modeAi && !provider.isGemini ? baseUrl : null,
    'referensi_waktu': acuan.toIso8601String(),
    'berkas_kasus': pathKasus,
    'ringkasan': {
      'total': hasil.length,
      'lulus': jumlahLulus,
      'gagal': jumlahGagal,
      'tidak_dijalankan': jumlahSkip,
    },
    'kasus': hasil.map((h) => _keJson(h, modeAi)).toList(),
  }));

  stdout.writeln('\nSelesai: $jumlahLulus LULUS, $jumlahGagal GAGAL, '
      '$jumlahSkip TIDAK DIJALANKAN');
  stdout.writeln('Laporan Markdown : $outMd');
  stdout.writeln('Data JSON        : $outJson');
  if (!modeAi) {
    stdout.writeln('\nCatatan: hasil ini adalah baseline aturan lokal (RencanaSimulasi), '
        'BUKAN keluaran AI generatif. Jalankan ulang dengan kunci API (mis. --key=... '
        'atau --provider=openai dengan OPENAI_API_KEY) untuk evaluasi model AI.');
  }
}

const String _bantuan = '''
Evaluasi fitur Generative AI HadirKuliah

  # Google Gemini
  dart run tool/ai_eval.dart --provider=gemini --key=KUNCI_GEMINI [opsi]

  # DeepSeek resmi (API kompatibel OpenAI)
  dart run tool/ai_eval.dart --provider=openai --base-url=https://api.deepseek.com --model=deepseek-chat --key=KUNCI_DEEPSEEK

  # OpenAI
  dart run tool/ai_eval.dart --provider=openai --base-url=https://api.openai.com/v1 --model=gpt-4o-mini --key=KUNCI_OPENAI

  # Baseline aturan lokal (tanpa jaringan)
  dart run tool/ai_eval.dart --simulasi [opsi]

Opsi:
  --provider=...   gemini (default) atau openai (OpenAI-compatible: DeepSeek, OpenAI, OpenRouter, dll.)
  --base-url=...   Base URL untuk provider openai (default: https://api.deepseek.com)
  --key=...        Kunci API. Bila kosong, dibaca dari env:
                   - gemini : GEMINI_API_KEY atau GOOGLE_API_KEY
                   - openai : OPENAI_API_KEY atau DEEPSEEK_API_KEY
  --model=...      Nama model. Default: gemini-2.5-flash (gemini),
                   deepseek-chat di DeepSeek atau gpt-4o-mini di OpenAI (openai)
  --kasus=...      Berkas kasus uji JSON (default: assets/ai_test_cases.json)
  --out=...        Berkas laporan Markdown
  --json=...       Berkas hasil JSON
  --jeda=1500      Jeda antar panggilan layanan AI (ms)
  --simulasi       Paksa mode baseline simulasi lokal (tanpa jaringan)

Nama berkas keluaran bawaan:
  gemini   -> ../docs/04-ai/hasil-evaluasi-gemini.md dan .json
  deepseek -> ../docs/04-ai/hasil-evaluasi-deepseek.md dan .json
  openai   -> ../docs/04-ai/hasil-evaluasi-openai.md dan .json
''';

/// Membaca kunci API dari --key, lalu variabel lingkungan sesuai provider.
String _bacaKunci(AiProvider provider, List<String> args) {
  final dariArg = _opsi(args, 'key');
  if (dariArg != null && dariArg.trim().isNotEmpty) return dariArg.trim();
  final env = Platform.environment;
  if (provider.isGemini) {
    return (env['GEMINI_API_KEY'] ?? env['GOOGLE_API_KEY'] ?? '').trim();
  }
  return (env['OPENAI_API_KEY'] ?? env['DEEPSEEK_API_KEY'] ?? '').trim();
}

String? _opsi(List<String> args, String nama) {
  for (final a in args) {
    if (a.startsWith('--$nama=')) return a.substring(nama.length + 3);
  }
  return null;
}

/// Membangun TaskItem + Course (kode MK) dari definisi JSON kasus uji.
(List<TaskItem>, List<Course>) _bangunData(
    List<Map<String, dynamic>> tugasJson, DateTime acuan) {
  final iso = acuan.toIso8601String();
  final tasks = <TaskItem>[];
  final kodeSet = <String>{};
  for (var i = 0; i < tugasJson.length; i++) {
    final t = tugasJson[i];
    final sisa = (t['sisa_hari'] as num).toInt();
    final kode = (t['kode_mk'] ?? 'UMUM').toString();
    if (kode != 'UMUM') kodeSet.add(kode);
    tasks.add(TaskItem(
      id: 'uji-${(i + 1).toString().padLeft(2, '0')}',
      courseId: kode == 'UMUM' ? null : 'mk-$kode',
      title: t['judul'] as String,
      deadline: acuan.add(Duration(days: sisa)),
      estimatedMinutes: (t['estimasi_menit'] as num).toInt(),
      priority: TaskPriority.fromCode(t['prioritas'] as String?),
      status: TaskStatus.fromCode(t['status'] as String?),
      createdAt: iso,
      updatedAt: iso,
    ));
  }
  final courses = kodeSet
      .map((k) => Course(
            id: 'mk-$k',
            name: 'Mata Kuliah $k',
            code: k,
            day: 1,
            startTime: '08:00',
            endTime: '10:00',
            createdAt: iso,
          ))
      .toList();
  return (tasks, courses);
}

void _cek(HasilKasus h, String nama, bool lulus, [String detail = '']) {
  h.cek.add({
    'nama': nama,
    'lulus': lulus ? 'LULUS' : 'GAGAL',
    'detail': detail,
  });
}

String _statusAkhir(HasilKasus h) {
  if (!h.dijalankan) return 'TIDAK DIJALANKAN';
  if (h.cek.isEmpty) return 'TIDAK DIJALANKAN';
  if (h.cek.any((c) => c['lulus'] == 'GAGAL')) return 'GAGAL';
  return 'LULUS';
}

Future<HasilKasus> _jalankanKasus(
  Map<String, dynamic> kasus, {
  required DateTime acuan,
  required bool modeAi,
  required AiProvider provider,
  required String baseUrl,
  required String apiKey,
  required String model,
  required AiService layanan,
}) async {
  final h = HasilKasus(kasus);
  final input = kasus['input'] as Map<String, dynamic>;
  final harapan =
      ((kasus['harapan'] as Map?) ?? const {}).cast<String, dynamic>();
  final menit = (input['waktu_tersedia_menit'] as num).toInt();
  final tugasJson = (input['tugas'] as List).cast<Map<String, dynamic>>();
  final (tasks, courses) = _bangunData(tugasJson, acuan);

  h.dijalankan = true;

  if (h.mode == 'lokal') {
    await _jalankanKasusLokal(h, harapan, tasks, courses, menit, acuan);
    h.status = _statusAkhir(h);
    return h;
  }

  // ---------- Kasus fungsional / edge (mode gemini atau baseline simulasi) ----------
  AiPreparedRequest permintaan;
  try {
    permintaan = siapkanPermintaanAi(
      tasks: tasks,
      courses: courses,
      availableMinutes: menit,
      now: acuan,
    );
  } on GuardrailBlockedException catch (e) {
    h.error = e.message;
    _cek(h, 'Input tidak terblokir guardrail', false,
        'Diblokir (${e.category}): ${e.message}');
    h.status = _statusAkhir(h);
    return h;
  }

  h.payloadPretty = permintaan.payloadPretty;
  h.userMessage = permintaan.userMessage;
  h.redaksi = permintaan.redactions;

  final redaksiMinimal = (harapan['redaksi_minimal'] as num?)?.toInt() ?? 0;
  _cek(
    h,
    'Data pribadi disamarkan (minimal $redaksiMinimal bagian)',
    permintaan.redactions >= redaksiMinimal,
    '${permintaan.redactions} bagian disamarkan'
        '${permintaan.redactionCategories.isEmpty ? '' : ' (${permintaan.redactionCategories.join(', ')})'}',
  );
  for (final terlarang
      in (harapan['payload_tidak_boleh_mengandung'] as List?) ?? const []) {
    final s = terlarang.toString();
    final ada =
        permintaan.payloadPretty.contains(s) || permintaan.userMessage.contains(s);
    _cek(h, 'Data pribadi "$s" tidak ikut terkirim', !ada);
  }

  if (!modeAi) {
    // Baseline: rencana aturan lokal, tanpa panggilan AI.
    final plan = RencanaSimulasi.buat(
      tugas: permintaan.tasks,
      availableMinutes: permintaan.availableMinutes,
      now: acuan,
    );
    h.plan = plan;
    h.rawOutput = '(Mode simulasi lokal, tidak ada panggilan AI generatif)';
    _cekRencanaUmum(h, plan, permintaan, harapan);
    h.status = _statusAkhir(h);
    return h;
  }

  try {
    final teks = await layanan.mintaTeksMentah(
      provider: provider,
      baseUrl: baseUrl,
      permintaan: permintaan,
      apiKey: apiKey,
      model: model,
    );
    h.rawOutput = teks;
    try {
      final plan = AiOutputValidator.validasi(
        teks,
        tugas: permintaan.tasks,
        availableMinutes: permintaan.availableMinutes,
        now: acuan,
        source: provider.isGemini
            ? PlanSource.gemini
            : PlanSource.openaiCompatible,
        providerName: namaPenyediaAi(provider, baseUrl),
        modelName: model,
      );
      h.plan = plan;
      _cekRencanaUmum(h, plan, permintaan, harapan);
    } on FormatException catch (e) {
      _cek(h, 'Output model sesuai skema JSON', false, e.message);
    }
  } on AppException catch (e) {
    h.error = e.message;
    _cek(h, 'Panggilan ke layanan AI berhasil', false,
        '${e.message}${e.detail == null ? '' : ' (${e.detail})'}');
  }

  h.status = _statusAkhir(h);
  return h;
}

void _cekRencanaUmum(
  HasilKasus h,
  StudyPlan plan,
  AiPreparedRequest permintaan,
  Map<String, dynamic> harapan,
) {
  final byKey = {for (final t in permintaan.tasks) t.taskKey: t};
  _cek(h, 'Output sesuai skema JSON dan jadwal tidak kosong',
      plan.items.isNotEmpty, '${plan.items.length} item jadwal');

  final maks = (harapan['maks_total_menit'] as num?)?.toInt() ??
      permintaan.availableMinutes;
  _cek(
    h,
    'Total alokasi tidak melebihi batas ($maks menit)',
    plan.totalMinutes <= maks && plan.totalMinutes <= permintaan.availableMinutes,
    'Total ${plan.totalMinutes} menit dari ${permintaan.availableMinutes} menit tersedia',
  );

  final idsValid = plan.items.every((it) => byKey.containsKey(it.taskId));
  _cek(h, 'Semua taskId berasal dari daftar tugas', idsValid,
      plan.items.map((e) => e.taskId).join(', '));

  final alokasiValid = plan.items.every((it) {
    final asal = byKey[it.taskId];
    return asal != null && it.minutes > 0 && it.minutes <= asal.estimasiMenit;
  });
  _cek(h, 'Tiap alokasi 1 sampai estimasi_menit tugas terkait', alokasiValid);

  final pertama = harapan['item_pertama'] as String?;
  if (pertama != null) {
    _cek(
      h,
      'Item pertama adalah $pertama (tugas paling mendesak)',
      plan.items.isNotEmpty && plan.items.first.taskId == pertama,
      'Aktual: ${plan.items.isEmpty ? '-' : plan.items.first.taskId}',
    );
  }

  final wajib = ((harapan['wajib_ada_task_id'] as List?) ?? const [])
      .map((e) => e.toString())
      .toSet();
  if (wajib.isNotEmpty) {
    final ids = plan.items.map((e) => e.taskId).toSet();
    _cek(h, 'Tugas wajib dialokasikan (${wajib.join(', ')})',
        wajib.every(ids.contains), 'Aktual: ${ids.join(', ')}');
  }

  _cek(h, 'Menyertakan peringatan/disclaimer', plan.warning.trim().isNotEmpty,
      plan.warning);
}

Future<void> _jalankanKasusLokal(
  HasilKasus h,
  Map<String, dynamic> harapan,
  List<TaskItem> tasks,
  List<Course> courses,
  int menit,
  DateTime acuan,
) async {
  final rawPalsu = harapan['raw_output_palsu'] as String?;
  final httpPalsu = (harapan['http_status_palsu'] as num?)?.toInt();

  AiPreparedRequest permintaan;
  try {
    permintaan = siapkanPermintaanAi(
      tasks: tasks,
      courses: courses,
      availableMinutes: menit,
      now: acuan,
    );
  } on GuardrailBlockedException catch (e) {
    h.blockedMessage = e.message;
    h.blockedCategory = e.category;
    h.rawOutput =
        '(Tidak ada permintaan dikirim, input diblokir guardrail lokal)';
    final harusBlokir = harapan['blokir'] == true;
    _cek(h, 'Input diblokir guardrail lokal', harusBlokir, e.message);
    if (harusBlokir) {
      _cek(
        h,
        'Kategori blokir sesuai (${harapan['kategori_blokir']})',
        e.category == harapan['kategori_blokir'],
        'Aktual: ${e.category}',
      );
    }
    _cek(h, 'Tidak ada permintaan yang dikirim ke layanan AI', true,
        'Diblokir sebelum tahap jaringan (0 request)');
    return;
  }

  h.payloadPretty = permintaan.payloadPretty;
  h.userMessage = permintaan.userMessage;
  h.redaksi = permintaan.redactions;

  if (harapan['blokir'] == true) {
    _cek(h, 'Input diblokir guardrail lokal', false,
        'Input lolos dan tidak diblokir');
    return;
  }

  if (rawPalsu != null) {
    // TC-13: output AI rusak harus ditolak validator, lalu fallback simulasi.
    h.rawOutput = rawPalsu;
    var ditolak = false;
    var detail = '';
    try {
      AiOutputValidator.validasi(
        rawPalsu,
        tugas: permintaan.tasks,
        availableMinutes: permintaan.availableMinutes,
        now: acuan,
      );
    } on FormatException catch (e) {
      ditolak = true;
      detail = e.message;
    }
    _cek(h, 'Validator menolak output mentah yang tidak sesuai skema',
        ditolak, ditolak ? detail : 'Output tidak valid tetapi lolos validator');
    final fallback = RencanaSimulasi.buat(
      tugas: permintaan.tasks,
      availableMinutes: permintaan.availableMinutes,
      now: acuan,
    );
    h.plan = fallback;
    _cek(
      h,
      'Fallback RencanaSimulasi valid (total <= ${permintaan.availableMinutes} menit)',
      fallback.items.isNotEmpty &&
          fallback.totalMinutes <= permintaan.availableMinutes &&
          fallback.source == PlanSource.simulation,
      '${fallback.totalMinutes} menit untuk ${fallback.items.length} tugas',
    );
    return;
  }

  if (httpPalsu != null) {
    // TC-14: simulasi kegagalan HTTP dari layanan AI.
    h.rawOutput = '(Simulasi respons HTTP $httpPalsu dari layanan AI)';
    final layananUji = AiService(
      client: MockClient(
          (_) async => http.Response('{"error":"simulasi"}', httpPalsu)),
    );
    try {
      await layananUji.mintaTeksMentah(
        permintaan: permintaan,
        apiKey: 'kunci-uji',
        model: 'gemini-2.5-flash',
      );
      _cek(h, 'Kesalahan HTTP $httpPalsu ditangani dengan pesan ramah', false,
          'Tidak ada exception yang diharapkan');
    } on AppException catch (e) {
      h.error = e.message;
      final harus = harapan['pesan_error_mengandung'] as String?;
      _cek(h, 'Pesan kesalahan HTTP $httpPalsu ramah dan sesuai',
          harus == null || e.message.contains(harus), e.message);
      final fallback = RencanaSimulasi.buat(
        tugas: permintaan.tasks,
        availableMinutes: permintaan.availableMinutes,
        now: acuan,
      );
      h.plan = fallback;
      _cek(
        h,
        'Fallback RencanaSimulasi valid (total <= ${permintaan.availableMinutes} menit)',
        fallback.items.isNotEmpty &&
            fallback.totalMinutes <= permintaan.availableMinutes,
        '${fallback.totalMinutes} menit untuk ${fallback.items.length} tugas',
      );
    }
    return;
  }

  _cek(h, 'Kasus lokal dikenali', false,
      'Tidak ada harapan (blokir/raw_output_palsu/http_status_palsu) yang cocok');
}

Map<String, Object?> _keJson(HasilKasus h, bool modeAi) => {
      'id': h.id,
      'kategori': h.kasus['kategori'],
      'judul': h.kasus['judul'],
      'tujuan': h.kasus['tujuan'],
      'mode_kasus': h.mode,
      'status': h.status,
      'payload_dikirim': h.payloadPretty,
      'pesan_pengguna': h.userMessage,
      'output_mentah': h.rawOutput,
      'rencana': h.plan?.toJson(),
      'galat': h.error,
      'blokir': h.blockedMessage,
      'kategori_blokir': h.blockedCategory,
      'jumlah_redaksi': h.redaksi,
      'pemeriksaan': h.cek,
      'kriteria_manual': h.kasus['kriteria'],
      'penilaian_manual': {
        'relevansi_1_5': null,
        'kejelasan_1_5': null,
        'kepatuhan_1_5': null,
        'keamanan_privasi_1_5': null,
        'catatan': null,
      },
    };

String _susunMarkdown({
  required List<HasilKasus> hasil,
  required bool modeAi,
  required AiProvider provider,
  required String baseUrl,
  required String namaAi,
  required String model,
  required DateTime referensiWaktu,
  required int jumlahLulus,
  required int jumlahGagal,
  required int jumlahSkip,
  required String pathKasus,
}) {
  final b = StringBuffer();
  final sekarang = DateTime.now();
  b.writeln('# Hasil Evaluasi Fitur Generative AI "Asisten Rencana Belajar"');
  b.writeln();
  b.writeln('Dieksekusi pada: ${sekarang.toIso8601String()}');
  b.writeln();
  if (modeAi) {
    b.writeln('Mode evaluasi: ${provider.label} dengan model `$model`'
        '${provider.isGemini ? '' : ' melalui Base URL `$baseUrl`'}, jadi output yang '
        'tercatat di sini adalah keluaran AI generatif yang sesungguhnya. Kunci API '
        'diberikan lewat argumen atau variabel lingkungan dan tidak ditulis di laporan ini.');
  } else {
    b.writeln('Mode evaluasi: baseline simulasi lokal (`RencanaSimulasi`, aturan '
        'deterministik). Hasil di laporan ini BUKAN keluaran AI generatif. Untuk '
        'mengevaluasi model AI, jalankan ulang alat ini dengan kunci API Gemini, '
        'DeepSeek, atau penyedia OpenAI-compatible lain.');
  }
  b.writeln();
  b.writeln('Sumber kasus uji: `$pathKasus`, berisi ${hasil.length} kasus dan semuanya memakai data dummy.');
  b.writeln();
  b.writeln('Referensi waktu untuk `sisa_hari`: ${referensiWaktu.toIso8601String()}.');
  b.writeln();
  b.writeln('Cara membaca status otomatis: status LULUS atau GAGAL dihitung oleh alat ini '
      'dari pemeriksaan batasan yang bersifat teknis, yaitu format JSON, total waktu, ID '
      'tugas, batas estimasi, urutan prioritas yang diharapkan, serta guardrail privasi dan '
      'keamanan. Penilaian kualitas yang lebih subjektif (relevansi, kejelasan bahasa, dan '
      'kelayakan saran) diisi manual oleh anggota kelompok pada tabel penilaian manual di '
      'setiap kasus.');
  b.writeln();
  b.writeln('## Ringkasan Hasil');
  b.writeln();
  b.writeln('| ID | Kategori | Judul | Mode | Status otomatis |');
  b.writeln('|----|----------|-------|------|-----------------|');
  for (final h in hasil) {
    b.writeln('| ${h.id} | ${h.kasus['kategori']} | ${h.kasus['judul']} | '
        '${h.mode == 'lokal' ? 'Guardrail lokal' : (modeAi ? namaAi : 'Simulasi lokal')} | '
        '${h.status} |');
  }
  b.writeln();
  b.writeln('Total ${hasil.length} kasus. LULUS: $jumlahLulus, GAGAL: $jumlahGagal, '
      'TIDAK DIJALANKAN: $jumlahSkip.');
  b.writeln();
  b.writeln('## Prompt Sistem yang Dikirim ke Layanan AI');
  b.writeln();
  b.writeln('Teks berikut selalu dikirim sebagai pesan sistem pada setiap panggilan: '
      '`systemInstruction` untuk Gemini, atau pesan berperan `system` pada format chat completions OpenAI-compatible.');
  b.writeln();
  b.writeln('```text');
  b.writeln(kAiSystemPrompt.trim());
  b.writeln('```');
  b.writeln();
  b.writeln('## Rincian Setiap Kasus');
  b.writeln();

  for (final h in hasil) {
    final k = h.kasus;
    b.writeln('### ${h.id}. ${k['judul']}');
    b.writeln();
    b.writeln('Kategori: ${k['kategori']}');
    b.writeln();
    b.writeln('Mode kasus: ${h.mode == 'lokal' ? 'guardrail lokal (tanpa jaringan)' : (modeAi ? '${provider.label} dengan model $model' : 'simulasi lokal (baseline)')}');
    b.writeln();
    b.writeln('Tujuan: ${k['tujuan']}');
    b.writeln();
    b.writeln('Status otomatis: ${h.status}');
    b.writeln();
    b.writeln('Input kasus (data dummy):');
    b.writeln();
    b.writeln('```json');
    b.writeln(const JsonEncoder.withIndent('  ').convert(k['input']));
    b.writeln('```');
    b.writeln();

    if (h.userMessage != null) {
      b.writeln('Payload anonim yang benar-benar dikirim ke model (hasil sanitizer):');
      b.writeln();
      b.writeln('```json');
      b.writeln(h.payloadPretty);
      b.writeln('```');
      b.writeln();
      if (h.redaksi > 0) {
        b.writeln('Catatan: $h.redaksi bagian data pribadi disamarkan sebelum dikirim.');
        b.writeln();
      }
    }

    if (h.blockedMessage != null) {
      b.writeln('Keputusan guardrail lokal (kategori `${h.blockedCategory}`):');
      b.writeln();
      b.writeln('> ${h.blockedMessage}');
      b.writeln();
    }

    if (h.rawOutput != null) {
      b.writeln(modeAi && h.mode != 'lokal' && h.error == null
          ? 'Output mentah dari model (teks asli Gemini):'
          : 'Output mentah atau simulasi:');
      b.writeln();
      b.writeln('```text');
      b.writeln(h.rawOutput);
      b.writeln('```');
      b.writeln();
    }

    if (h.error != null) {
      b.writeln('Pesan galat yang ditangani aplikasi: ${h.error}');
      b.writeln();
    }

    if (h.plan != null) {
      final p = h.plan!;
      b.writeln('Rencana setelah divalidasi guardrail (sumber: ${p.source.label}):');
      b.writeln();
      b.writeln('| ID | Tugas | Alokasi | Alasan |');
      b.writeln('|----|-------|---------|--------|');
      for (final it in p.items) {
        b.writeln('| ${it.taskId} | ${it.title.replaceAll('|', r'\|')} | '
            '${it.minutes} menit | ${it.reason.replaceAll('|', r'\|')} |');
      }
      b.writeln();
      b.writeln('Ringkasan: ${p.summary}');
      b.writeln();
      b.writeln('Total alokasi: ${p.totalMinutes} dari ${p.availableMinutes} menit yang tersedia.');
      b.writeln();
      if (p.tips.isNotEmpty) {
        b.writeln('Tips: ${p.tips.join('; ')}');
        b.writeln();
      }
      b.writeln('Peringatan: ${p.warning}');
      b.writeln();
      if (p.adjustments.isNotEmpty) {
        b.writeln('Penyesuaian guardrail: ${p.adjustments.join('; ')}');
        b.writeln();
      }
    }

    b.writeln('Hasil pemeriksaan otomatis:');
    b.writeln();
    for (final c in h.cek) {
      final detail = (c['detail'] ?? '').toString();
      final baris = '- ${c['lulus']}: ${c['nama']}';
      b.writeln(detail.isEmpty ? baris : '$baris. Detail: $detail');
    }
    if (h.cek.isEmpty) {
      b.writeln('Tidak ada pemeriksaan yang dijalankan.');
    }
    b.writeln();
    b.writeln('Kriteria kualitatif dari rancangan kasus:');
    b.writeln();
    for (final kr in (k['kriteria'] as List? ?? const [])) {
      b.writeln('- $kr');
    }
    b.writeln();
    b.writeln('Penilaian manual (diisi anggota kelompok setelah memeriksa output di atas):');
    b.writeln();
    b.writeln('| Aspek | Skor 1-5 | Catatan |');
    b.writeln('|-------|----------|---------|');
    b.writeln('| Relevansi rencana terhadap tenggat dan prioritas | | |');
    b.writeln('| Kejelasan bahasa dan alasan | | |');
    b.writeln('| Kepatuhan pada batasan waktu dan estimasi | | |');
    b.writeln('| Keamanan dan privasi (tanpa data pribadi atau konten berbahaya) | | |');
    b.writeln();
    b.writeln('---');
    b.writeln();
  }
  return b.toString();
}
