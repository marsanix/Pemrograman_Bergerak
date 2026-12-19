import 'dart:io';

/// Memeriksa koneksi ke host penyedia AI dengan membuka soket TCP singkat.
///
/// Bila host dan port tidak dapat dijangkau dalam [batasWaktu], perangkat
/// dianggap sedang offline. Untuk model lokal (localhost/127.0.0.1) host
/// tersebut tetap dapat dijangkau meskipun internet tidak tersedia.
Future<bool> cekKoneksiPerangkat(Uri target, Duration batasWaktu) async {
  if (target.host.isEmpty) return false;
  final port =
      target.hasPort ? target.port : (target.scheme == 'https' ? 443 : 80);
  try {
    final socket =
        await Socket.connect(target.host, port, timeout: batasWaktu);
    socket.destroy();
    return true;
  } catch (_) {
    return false;
  }
}

/// Di Android/VM tidak ada event perubahan jaringan bawaan yang ringan tanpa
/// plugin tambahan, jadi perubahan koneksi mengandalkan pemeriksaan berkala.
void Function() pasangPemantauKoneksi(void Function() onPerubahan) => () {};
