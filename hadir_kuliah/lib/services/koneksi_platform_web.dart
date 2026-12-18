import 'dart:js_interop';

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator(JSObject _) implements JSObject {
  external bool get onLine;
}

/// Di browser, status online/offline dibaca dari `navigator.onLine` yang
/// disediakan browser dan diperbarui saat jaringan perangkat berubah.
Future<bool> cekKoneksiPerangkat(Uri target, Duration batasWaktu) async {
  try {
    return _navigator.onLine;
  } catch (_) {
    return true;
  }
}
