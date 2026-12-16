// Memilih implementasi pembuka database sesuai platform saat kompilasi:
// - Android/iOS  -> db_opener_io.dart  (plugin sqflite)
// - Web (Chrome) -> db_opener_web.dart (sqflite_common_ffi_web)
export 'db_opener_io.dart' if (dart.library.js_interop) 'db_opener_web.dart';
