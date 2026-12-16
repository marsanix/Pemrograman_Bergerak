import 'package:sqflite/sqflite.dart';

import '../../models/task_item.dart';

/// Akses data tabel `tasks` (SQLite).
class TaskRepository {
  final Database db;
  TaskRepository(this.db);

  Future<List<TaskItem>> getAll() async {
    final rows = await db.query('tasks', orderBy: 'deadline ASC');
    return rows.map(TaskItem.fromMap).toList();
  }

  Future<void> insert(TaskItem task) async {
    await db.insert('tasks', task.toMap());
  }

  Future<void> update(TaskItem task) async {
    await db.update('tasks', task.toMap(), where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> delete(String id) async {
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TaskItem>> getUnsynced() async {
    final rows = await db.query('tasks', where: 'synced = 0');
    return rows.map(TaskItem.fromMap).toList();
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE tasks SET synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  Future<void> resetSynced() async {
    await db.update('tasks', {'synced': 0});
  }

  Future<void> deleteAll() async {
    await db.delete('tasks');
  }
}
