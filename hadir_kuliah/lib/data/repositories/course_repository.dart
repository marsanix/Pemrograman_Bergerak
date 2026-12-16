import 'package:sqflite/sqflite.dart';

import '../../models/course.dart';

/// Akses data tabel `courses` (SQLite).
class CourseRepository {
  final Database db;
  CourseRepository(this.db);

  Future<List<Course>> getAll() async {
    final rows = await db.query('courses', orderBy: 'day ASC, start_time ASC');
    return rows.map(Course.fromMap).toList();
  }

  Future<void> insert(Course course) async {
    await db.insert('courses', course.toMap());
  }

  Future<void> update(Course course) async {
    await db.update(
      'courses',
      course.toMap(),
      where: 'id = ?',
      whereArgs: [course.id],
    );
  }

  Future<void> delete(String id) async {
    await db.delete('courses', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    await db.delete('courses');
  }
}
