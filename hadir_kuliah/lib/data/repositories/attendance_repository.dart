import 'package:sqflite/sqflite.dart';

import '../../models/attendance_record.dart';

/// Akses data tabel `attendance` (SQLite).
class AttendanceRepository {
  final Database db;
  AttendanceRepository(this.db);

  Future<List<AttendanceRecord>> getAll() async {
    final rows = await db.query('attendance', orderBy: 'date DESC');
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<AttendanceRecord?> getByCourseAndDate(String courseId, String date) async {
    final rows = await db.query(
      'attendance',
      where: 'course_id = ? AND date = ?',
      whereArgs: [courseId, date],
      limit: 1,
    );
    return rows.isEmpty ? null : AttendanceRecord.fromMap(rows.first);
  }

  Future<void> insert(AttendanceRecord record) async {
    await db.insert('attendance', record.toMap());
  }

  Future<void> update(AttendanceRecord record) async {
    await db.update(
      'attendance',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> delete(String id) async {
    await db.delete('attendance', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<AttendanceRecord>> getUnsynced() async {
    final rows = await db.query('attendance', where: 'synced = 0');
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE attendance SET synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  Future<void> resetSynced() async {
    await db.update('attendance', {'synced': 0});
  }

  Future<void> deleteAll() async {
    await db.delete('attendance');
  }
}
