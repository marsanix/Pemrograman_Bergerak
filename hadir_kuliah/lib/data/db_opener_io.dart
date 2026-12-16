import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Membuka database SQLite di Android/iOS (plugin sqflite).
Future<Database> bukaDatabasePlatform(
  String namaFile, {
  required int versi,
  required OnDatabaseCreateFn onCreate,
}) async {
  final folder = await getDatabasesPath();
  final path = p.join(folder, namaFile);
  return openDatabase(
    path,
    version: versi,
    onCreate: onCreate,
    onConfigure: (db) async {
      // Aktifkan foreign key agar hapus mata kuliah ikut merapikan data terkait.
      await db.execute('PRAGMA foreign_keys = ON');
    },
  );
}
