/// Sumber rencana belajar: hasil layanan AI (Gemini atau penyedia
/// OpenAI-compatible). Nilai `simulation` dipertahankan untuk membaca riwayat
/// lama dan baseline alat evaluasi; alur pengguna hanya memakai provider AI.
enum PlanSource {
  gemini('gemini', 'Gemini AI'),
  openaiCompatible('openai', 'Model AI (OpenAI-compatible)'),
  simulation('simulasi', 'Mode Simulasi (aturan lokal)');

  const PlanSource(this.code, this.label);
  final String code;
  final String label;

  static PlanSource fromCode(String? code) {
    switch (code) {
      case 'gemini':
        return PlanSource.gemini;
      case 'openai':
        return PlanSource.openaiCompatible;
      default:
        return PlanSource.simulation;
    }
  }
}

/// Satu blok alokasi waktu belajar untuk sebuah tugas.
class StudyPlanItem {
  final String taskId; // "T1", "T2", ... (bukan ID asli di database)
  final String title;
  final int minutes;
  final String reason;

  const StudyPlanItem({
    required this.taskId,
    required this.title,
    required this.minutes,
    required this.reason,
  });

  Map<String, Object?> toJson() => {
        'taskId': taskId,
        'title': title,
        'minutes': minutes,
        'reason': reason,
      };

  factory StudyPlanItem.fromJson(Map<String, dynamic> j) => StudyPlanItem(
        taskId: (j['taskId'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        minutes: (j['minutes'] as num?)?.toInt() ?? 0,
        reason: (j['reason'] ?? '').toString(),
      );
}

/// Rencana belajar lengkap yang ditampilkan ke pengguna.
class StudyPlan {
  final String summary;
  final List<StudyPlanItem> items;
  final List<String> tips;
  final String warning;
  final PlanSource source;
  final int availableMinutes;
  final DateTime createdAt;

  /// Nama pendek penyedia AI (mis. "Gemini", "DeepSeek", "OpenAI").
  /// Kosong untuk rencana simulasi.
  final String providerName;

  /// Nama model yang dipakai (mis. "gemini-2.5-flash", "deepseek-chat").
  final String modelName;

  /// Catatan penyesuaian yang dilakukan guardrail (mis. item dibuang/dipotong).
  final List<String> adjustments;

  const StudyPlan({
    required this.summary,
    required this.items,
    required this.tips,
    required this.warning,
    required this.source,
    required this.availableMinutes,
    required this.createdAt,
    this.providerName = '',
    this.modelName = '',
    this.adjustments = const [],
  });

  int get totalMinutes => items.fold(0, (a, b) => a + b.minutes);

  Map<String, Object?> toJson() => {
        'summary': summary,
        'items': items.map((e) => e.toJson()).toList(),
        'tips': tips,
        'warning': warning,
        'source': source.code,
        'providerName': providerName,
        'modelName': modelName,
        'availableMinutes': availableMinutes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StudyPlan.fromJson(Map<String, dynamic> j) => StudyPlan(
        summary: (j['summary'] ?? '').toString(),
        items: (j['items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(StudyPlanItem.fromJson)
            .toList(),
        tips: (j['tips'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        warning: (j['warning'] ?? '').toString(),
        source: PlanSource.fromCode(j['source'] as String?),
        providerName: (j['providerName'] ?? '').toString(),
        modelName: (j['modelName'] ?? '').toString(),
        availableMinutes: (j['availableMinutes'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ??
            DateTime.now(),
      );
}
