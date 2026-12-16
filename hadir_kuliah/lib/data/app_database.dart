import 'package:sqflite/sqflite.dart';

import 'database_schema.dart';
import 'db_opener.dart';

/// Membuka database aplikasi (SQLite lokal) sesuai platform.
Future<Database> bukaDatabaseAplikasi() {
  return bukaDatabasePlatform(
    kDbFileName,
    versi: kDbVersion,
    onCreate: createSchema,
  );
}
