import '../core/sync_ids.dart';

/// Mode penyelenggaraan mata kuliah.
enum CourseMode {
  tatapMuka('offline', 'Tatap Muka'),
  online('online', 'Online'),
  hybrid('hybrid', 'Hybrid');

  const CourseMode(this.code, this.label);
  final String code;
  final String label;

  static CourseMode fromCode(String? code) => values.firstWhere(
        (e) => e.code == code,
        orElse: () => CourseMode.hybrid,
      );
}

/// Data mata kuliah yang disimpan di tabel `courses` (SQLite lokal).
class Course {
  final String id;
  final String name;
  final String code;
  final String lecturer;
  final int credits; // SKS
  final int day; // 1 = Senin ... 7 = Minggu
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final CourseMode mode;
  final String location; // ruang kelas atau tautan kelas online
  final int totalMeetings; // rencana total pertemuan, default 14
  final int minAttendancePercent; // target minimal kehadiran, default 75
  final String createdAt; // ISO-8601

  const Course({
    required this.id,
    required this.name,
    required this.code,
    this.lecturer = '',
    this.credits = 2,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.mode = CourseMode.hybrid,
    this.location = '',
    this.totalMeetings = 14,
    this.minAttendancePercent = 75,
    required this.createdAt,
  });

  Course copyWith({
    String? id,
    String? name,
    String? code,
    String? lecturer,
    int? credits,
    int? day,
    String? startTime,
    String? endTime,
    CourseMode? mode,
    String? location,
    int? totalMeetings,
    int? minAttendancePercent,
    String? createdAt,
  }) {
    return Course(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      lecturer: lecturer ?? this.lecturer,
      credits: credits ?? this.credits,
      day: day ?? this.day,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      mode: mode ?? this.mode,
      location: location ?? this.location,
      totalMeetings: totalMeetings ?? this.totalMeetings,
      minAttendancePercent: minAttendancePercent ?? this.minAttendancePercent,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'code': code,
        'lecturer': lecturer,
        'credits': credits,
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
        'mode': mode.code,
        'location': location,
        'total_meetings': totalMeetings,
        'min_attendance_percent': minAttendancePercent,
        'created_at': createdAt,
      };

  factory Course.fromMap(Map<String, Object?> m) => Course(
        id: m['id'] as String,
        name: m['name'] as String,
        code: m['code'] as String,
        lecturer: (m['lecturer'] as String?) ?? '',
        credits: (m['credits'] as int?) ?? 2,
        day: (m['day'] as int?) ?? 1,
        startTime: m['start_time'] as String,
        endTime: m['end_time'] as String,
        mode: CourseMode.fromCode(m['mode'] as String?),
        location: (m['location'] as String?) ?? '',
        totalMeetings: (m['total_meetings'] as int?) ?? 14,
        minAttendancePercent: (m['min_attendance_percent'] as int?) ?? 75,
        createdAt: m['created_at'] as String,
      );

  /// Representasi untuk sinkronisasi Supabase. `id` diberi awalan `device_id`
  /// agar tidak bentrok dengan baris perangkat lain di tabel cloud.
  Map<String, Object?> toSyncMap(String deviceId) => {
        ...toMap(),
        'id': idSinkron(deviceId, id),
        'device_id': deviceId,
      };
}
