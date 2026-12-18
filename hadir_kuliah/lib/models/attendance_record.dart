import '../core/formatters.dart';
import '../core/sync_ids.dart';

/// Status kehadiran satu pertemuan.
enum AttendanceStatus {
  hadirOffline('hadir_offline', 'Hadir (Tatap Muka)', true),
  hadirOnline('hadir_online', 'Hadir (Online)', true),
  izin('izin', 'Izin', false),
  sakit('sakit', 'Sakit', false),
  alpha('alpha', 'Tanpa Keterangan', false);

  const AttendanceStatus(this.code, this.label, this.isPresent);
  final String code;
  final String label;
  final bool isPresent;

  static AttendanceStatus fromCode(String? code) => values.firstWhere(
        (e) => e.code == code,
        orElse: () => AttendanceStatus.alpha,
      );
}

/// Catatan kehadiran satu mahasiswa pada satu pertemuan (tabel `attendance`).
class AttendanceRecord {
  final String id;
  final String courseId;
  final String date; // "YYYY-MM-DD"
  final AttendanceStatus status;
  final String note;
  final String createdAt; // ISO-8601
  final String updatedAt; // ISO-8601
  final bool synced;

  const AttendanceRecord({
    required this.id,
    required this.courseId,
    required this.date,
    required this.status,
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  DateTime get dateTime => DateTime.parse(date);

  AttendanceRecord copyWith({
    String? id,
    String? courseId,
    String? date,
    AttendanceStatus? status,
    String? note,
    String? createdAt,
    String? updatedAt,
    bool? synced,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      date: date ?? this.date,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'course_id': courseId,
        'date': date,
        'status': status.code,
        'note': note,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'synced': synced ? 1 : 0,
      };

  factory AttendanceRecord.fromMap(Map<String, Object?> m) => AttendanceRecord(
        id: m['id'] as String,
        courseId: m['course_id'] as String,
        date: m['date'] as String,
        status: AttendanceStatus.fromCode(m['status'] as String?),
        note: (m['note'] as String?) ?? '',
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        synced: (m['synced'] as int? ?? 0) == 1,
      );

  Map<String, Object?> toSyncMap(String deviceId) => {
        'id': idSinkron(deviceId, id),
        'course_id': idSinkron(deviceId, courseId),
        'date': date,
        'status': status.code,
        'note': note,
        'updated_at': updatedAt,
        'device_id': deviceId,
      };
}

/// Helper kecil untuk membuat catatan kehadiran baru.
AttendanceRecord buatCatatanKehadiran({
  required String id,
  required String courseId,
  required DateTime tanggal,
  required AttendanceStatus status,
  String note = '',
}) {
  final now = DateTime.now().toIso8601String();
  return AttendanceRecord(
    id: id,
    courseId: courseId,
    date: dateKey(tanggal),
    status: status,
    note: note.trim(),
    createdAt: now,
    updatedAt: now,
  );
}
