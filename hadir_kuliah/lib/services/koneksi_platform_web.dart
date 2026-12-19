import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator(JSObject _) implements JSObject {
  external bool get onLine;
}

@JS('window')
external _Window get _window;

@JS('document')
external _Window get _document;

extension type _Window(JSObject _) implements JSObject {
  external void addEventListener(String type, JSAny? listener);
  external void removeEventListener(String type, JSAny? listener);
}

@JS('fetch')
external JSPromise<JSAny?> _jsFetch(JSString resource, JSObject options);

/// Memeriksa koneksi internet di browser.
///
/// `navigator.onLine` saja tidak cukup karena di sebagian sistem Chrome tetap
/// melaporkan `true` walau WiFi sudah dimatikan (misalnya karena adapter
/// virtual masih aktif). Karena itu, bila `navigator.onLine` true, aplikasi
/// mengirim permintaan `GET` mode `no-cors` ke host penyedia; permintaan yang
/// gagal karena jaringan berarti perangkat offline. Respons opaque tetap
/// dianggap online karena yang dinilai hanya keterjangkauan jaringan.
Future<bool> cekKoneksiPerangkat(Uri target, Duration batasWaktu) async {
  try {
    if (!_navigator.onLine) return false;
  } catch (_) {
    // Jika flag browser tidak bisa dibaca, lanjutkan ke uji permintaan.
  }
  if (target.host.isEmpty) return false;
  try {
    final options = JSObject();
    options['method'] = 'GET'.toJS;
    options['mode'] = 'no-cors'.toJS;
    options['cache'] = 'no-store'.toJS;
    final permintaan = _jsFetch(target.toString().toJS, options).toDart;
    await permintaan.timeout(batasWaktu);
    return true;
  } catch (_) {
    return false;
  }
}

/// Mendengarkan event `online`, `offline`, `focus`, dan `visibilitychange`
/// dari browser agar status aplikasi berubah seketika saat internet putus atau
/// tersambung kembali.
void Function() pasangPemantauKoneksi(void Function() onPerubahan) {
  final listener = ((JSAny? _) {
    onPerubahan();
  }).toJS;
  _window.addEventListener('online', listener);
  _window.addEventListener('offline', listener);
  _window.addEventListener('focus', listener);
  _document.addEventListener('visibilitychange', listener);
  return () {
    _window.removeEventListener('online', listener);
    _window.removeEventListener('offline', listener);
    _window.removeEventListener('focus', listener);
    _document.removeEventListener('visibilitychange', listener);
  };
}
