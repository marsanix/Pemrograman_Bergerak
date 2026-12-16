import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Membuka database SQLite di browser (Chrome) memakai sqflite_common_ffi_web.
/// SQLite berjalan di SharedWorker dan datanya disimpan persisten di IndexedDB.
/// File pendukung ada di folder `web/`: `sqflite_sw.js` dan `sqlite3.wasm`.
Future<Database> bukaDatabasePlatform(
  String namaFile, {
  required int versi,
  required OnDatabaseCreateFn onCreate,
}) async {
  final factory = databaseFactoryFfiWeb;
  return factory.openDatabase(
    namaFile,
    options: OpenDatabaseOptions(
      version: versi,
      onCreate: onCreate,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    ),
  );
}
