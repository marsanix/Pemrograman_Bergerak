import 'package:sqflite/sqflite.dart';

/// Versi skema database lokal. Naikkan bila ada perubahan struktur tabel.
const int kDbVersion = 1;
const String kDbFileName = 'hadir_kuliah.db';

/// Membuat seluruh tabel & indeks. Dipanggil saat database pertama kali dibuat
/// (juga dipakai oleh unit test dengan database in-memory).
Future<void> createSchema(Database db, int version) async {
  await db.execute('''
    CREATE TABLE courses (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      code TEXT NOT NULL,
      lecturer TEXT NOT NULL DEFAULT '',
      credits INTEGER NOT NULL DEFAULT 2,
      day INTEGER NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      mode TEXT NOT NULL DEFAULT 'hybrid',
      location TEXT NOT NULL DEFAULT '',
      total_meetings INTEGER NOT NULL DEFAULT 14,
      min_attendance_percent INTEGER NOT NULL DEFAULT 75,
      created_at TEXT NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE attendance (
      id TEXT PRIMARY KEY,
      course_id TEXT NOT NULL,
      date TEXT NOT NULL,
      status TEXT NOT NULL,
      note TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      synced INTEGER NOT NULL DEFAULT 0,
      UNIQUE(course_id, date),
      FOREIGN KEY(course_id) REFERENCES courses(id) ON DELETE CASCADE
    )
  ''');

  await db.execute('''
    CREATE TABLE tasks (
      id TEXT PRIMARY KEY,
      course_id TEXT,
      title TEXT NOT NULL,
      notes TEXT NOT NULL DEFAULT '',
      deadline TEXT NOT NULL,
      estimated_minutes INTEGER NOT NULL DEFAULT 60,
      priority TEXT NOT NULL DEFAULT 'medium',
      status TEXT NOT NULL DEFAULT 'todo',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      synced INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY(course_id) REFERENCES courses(id) ON DELETE SET NULL
    )
  ''');

  // Riwayat rencana belajar AI: hanya metadata & hasil rencana (tanpa data pribadi).
  await db.execute('''
    CREATE TABLE ai_history (
      id TEXT PRIMARY KEY,
      created_at TEXT NOT NULL,
      source TEXT NOT NULL,
      available_minutes INTEGER NOT NULL,
      task_count INTEGER NOT NULL,
      redaction_count INTEGER NOT NULL DEFAULT 0,
      summary TEXT NOT NULL,
      plan_json TEXT NOT NULL
    )
  ''');

  await db.execute('CREATE INDEX idx_attendance_course ON attendance(course_id)');
  await db.execute('CREATE INDEX idx_tasks_deadline ON tasks(deadline)');
}
