import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/koneksi_service.dart';
import '../state/app_state.dart';

/// Pita status di atas konten utama. Muncul saat:
/// - mode simulasi offline aktif,
/// - perangkat tidak terhubung ke internet (status offline), atau
/// - panggilan jaringan terakhir gagal karena koneksi.
/// Menegaskan bahwa data tetap tersimpan di perangkat.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final offline = state.statusKoneksi == StatusKoneksi.offline ||
        state.offlineTerdeteksi;
    if (!state.modeOfflineSimulasi && !offline) {
      return const SizedBox.shrink();
    }
    final teks = state.modeOfflineSimulasi
        ? 'Mode simulasi offline aktif. Fitur jaringan dimatikan dan sinkronisasi cloud tertunda, data tetap tersimpan di perangkat.'
        : 'Status offline: tidak ada koneksi internet. Asisten AI tidak dapat digunakan dan sinkronisasi cloud tertunda, data tetap tersimpan di perangkat.';
    return Material(
      color: const Color(0xFFFFF4D6),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.cloud_off_outlined,
                  size: 18, color: Color(0xFF92400E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  teks,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
