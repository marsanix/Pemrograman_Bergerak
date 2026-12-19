import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/koneksi_service.dart';
import '../state/app_state.dart';

/// Indikator ringkas status internet di bagian atas layar Jadwal dan Tugas.
///
/// Status mengikuti pemeriksaan otomatis `AppState` (saat dibuka, berkala,
/// saat berpindah tab, dan sebelum memanggil layanan jaringan).
class StatusInternetBar extends StatelessWidget {
  const StatusInternetBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final status = state.statusKoneksi;
    final offline = status == StatusKoneksi.offline || state.offlineTerdeteksi;

    final IconData ikon;
    final Color warna;
    final String teks;
    final String keterangan;
    if (state.modeOfflineSimulasi) {
      ikon = Icons.wifi_off;
      warna = const Color(0xFFB45309);
      teks = 'Status internet: Offline (mode simulasi offline)';
      keterangan =
          'Mode simulasi offline aktif; fitur jaringan dan sinkronisasi cloud dinonaktifkan untuk pengujian.';
    } else if (offline) {
      ikon = Icons.wifi_off;
      warna = const Color(0xFFB45309);
      teks = 'Status internet: Offline';
      keterangan =
          'Internet terputus: aplikasi menjalani mode offline. Data tetap tersimpan di perangkat, Asisten AI dan sinkronisasi cloud nonaktif sampai internet tersambung kembali.';
    } else if (status == StatusKoneksi.online) {
      ikon = Icons.wifi;
      warna = const Color(0xFF15803D);
      teks = 'Status internet: Online';
      keterangan =
          'Internet tersambung: aplikasi berjalan dalam mode online. Asisten AI dan sinkronisasi cloud aktif.';
    } else {
      ikon = Icons.sync_outlined;
      warna = scheme.onSurfaceVariant;
      teks = 'Status internet: Memeriksa...';
      keterangan = 'Sedang memeriksa koneksi internet...';
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: warna),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teks,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: warna,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  keterangan,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
