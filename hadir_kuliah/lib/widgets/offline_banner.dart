import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

/// Pita status di atas konten utama. Muncul saat:
/// - mode simulasi offline aktif, atau
/// - panggilan jaringan terakhir gagal karena koneksi.
/// Menegaskan bahwa data tetap tersimpan di perangkat.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.modeOfflineSimulasi && !state.offlineTerdeteksi) {
      return const SizedBox.shrink();
    }
    final teks = state.modeOfflineSimulasi
        ? 'Mode simulasi offline aktif. Fitur jaringan dimatikan, data tetap tersimpan di perangkat.'
        : 'Koneksi bermasalah. Anda tetap bisa mencatat kehadiran dan tugas, data tersimpan di perangkat.';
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
