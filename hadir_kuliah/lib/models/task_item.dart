import '../core/sync_ids.dart';

/// Prioritas tugas.
enum TaskPriority {
  low('low', 'Rendah', 1),
  medium('medium', 'Sedang', 2),
  high('high', 'Tinggi', 3);

  const TaskPriority(this.code, this.label, this.weight);
  final String code;
  final String label;
  final int weight;

  static TaskPriority fromCode(String? code) => values.firstWhere(
        (e) => e.code == code,
        orElse: () => TaskPriority.medium,
      );
}

/// Status pengerjaan tugas.
enum TaskStatus {
  todo('todo', 'Belum dikerjakan'),
  doing('doing', 'Sedang dikerjakan'),
  done('done', 'Selesai');

  const TaskStatus(this.code, this.label);
  final String code;
  final String label;

  static TaskStatus fromCode(String? code) => values.firstWhere(
        (e) => e.code == code,
        orElse: () => TaskStatus.todo,
      );
}

/// Data tugas (tabel `tasks`). [courseId] null berarti tugas umum.
class TaskItem {
  final String id;
  final String? courseId;
  final String title;
  final String notes;
  final DateTime deadline;
  final int estimatedMinutes;
  final TaskPriority priority;
  final TaskStatus status;
  final String createdAt;
  final String updatedAt;
  final bool synced;

  const TaskItem({
    required this.id,
    this.courseId,
    required this.title,
    this.notes = '',
    required this.deadline,
    this.estimatedMinutes = 60,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.todo,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  bool get isDone => status == TaskStatus.done;

  bool terlambat([DateTime? now]) {
    final n = now ?? DateTime.now();
    return !isDone && deadline.isBefore(n);
  }

  TaskItem copyWith({
    String? id,
    Object? courseId = _sentinel,
    String? title,
    String? notes,
    DateTime? deadline,
    int? estimatedMinutes,
    TaskPriority? priority,
    TaskStatus? status,
    String? createdAt,
    String? updatedAt,
    bool? synced,
  }) {
    return TaskItem(
      id: id ?? this.id,
      courseId: courseId == _sentinel ? this.courseId : courseId as String?,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      deadline: deadline ?? this.deadline,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'course_id': courseId,
        'title': title,
        'notes': notes,
        'deadline': deadline.toIso8601String(),
        'estimated_minutes': estimatedMinutes,
        'priority': priority.code,
        'status': status.code,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'synced': synced ? 1 : 0,
      };

  factory TaskItem.fromMap(Map<String, Object?> m) => TaskItem(
        id: m['id'] as String,
        courseId: m['course_id'] as String?,
        title: m['title'] as String,
        notes: (m['notes'] as String?) ?? '',
        deadline: DateTime.parse(m['deadline'] as String),
        estimatedMinutes: (m['estimated_minutes'] as int?) ?? 60,
        priority: TaskPriority.fromCode(m['priority'] as String?),
        status: TaskStatus.fromCode(m['status'] as String?),
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        synced: (m['synced'] as int? ?? 0) == 1,
      );

  Map<String, Object?> toSyncMap(String deviceId) => {
        'id': idSinkron(deviceId, id),
        'course_id': courseId == null ? null : idSinkron(deviceId, courseId!),
        'title': title,
        'notes': notes,
        'deadline': deadline.toIso8601String(),
        'estimated_minutes': estimatedMinutes,
        'priority': priority.code,
        'status': status.code,
        'updated_at': updatedAt,
        'device_id': deviceId,
      };
}

const Object _sentinel = Object();
