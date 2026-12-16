import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../models/study_plan.dart';

/// Satu entri riwayat rencana belajar AI (tanpa data pribadi).
class AiHistoryEntry {
  final String id;
  final DateTime createdAt;
  final PlanSource source;
  final int availableMinutes;
  final int taskCount;
  final int redactionCount;
  final String summary;
  final StudyPlan plan;

  const AiHistoryEntry({
    required this.id,
    required this.createdAt,
    required this.source,
    required this.availableMinutes,
    required this.taskCount,
    required this.redactionCount,
    required this.summary,
    required this.plan,
  });
}

/// Akses data tabel `ai_history` (SQLite).
class AiHistoryRepository {
  final Database db;
  AiHistoryRepository(this.db);

  Future<void> insert(AiHistoryEntry e) async {
    await db.insert('ai_history', {
      'id': e.id,
      'created_at': e.createdAt.toIso8601String(),
      'source': e.source.code,
      'available_minutes': e.availableMinutes,
      'task_count': e.taskCount,
      'redaction_count': e.redactionCount,
      'summary': e.summary,
      'plan_json': jsonEncode(e.plan.toJson()),
    });
  }

  Future<List<AiHistoryEntry>> getRecent({int limit = 5}) async {
    final rows = await db.query(
      'ai_history',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((m) {
      final planJson = jsonDecode(m['plan_json'] as String) as Map<String, dynamic>;
      return AiHistoryEntry(
        id: m['id'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        source: PlanSource.fromCode(m['source'] as String?),
        availableMinutes: (m['available_minutes'] as int?) ?? 0,
        taskCount: (m['task_count'] as int?) ?? 0,
        redactionCount: (m['redaction_count'] as int?) ?? 0,
        summary: (m['summary'] as String?) ?? '',
        plan: StudyPlan.fromJson(planJson),
      );
    }).toList();
  }

  Future<void> clear() async {
    await db.delete('ai_history');
  }
}
