import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/koneksi_service.dart';
import '../state/app_state.dart';
import '../widgets/offline_banner.dart';
import 'ai_planner_screen.dart';
import 'courses_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';

/// Kerangka utama: 4 tab bawah (Jadwal, Tugas, Asisten AI, Pengaturan) + pita status offline.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _pindah(int i) {
    setState(() => _index = i);
    // Saat membuka tab Asisten AI atau Pengaturan, periksa ulang koneksi
    // ke penyedia AI agar status offline/online selalu terbaru.
    if (i == 2 || i == 3) {
      unawaited(context.read<AppState>().periksaKoneksiAi());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.memuat) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.school_outlined,
                  size: 56, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              const Text(
                'HadirKuliah',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text('Menyiapkan data lokal...'),
              const SizedBox(height: 18),
              const CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }

    if (state.errorInisialisasi != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 48, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 12),
                const Text(
                  'Terjadi kendala saat memuat aplikasi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  state.errorInisialisasi!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => state.init(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat Ulang'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final tampilBanner = state.modeOfflineSimulasi ||
        state.offlineTerdeteksi ||
        state.statusKoneksi == StatusKoneksi.offline;

    final isi = IndexedStack(
      index: _index,
      children: [
        const CoursesScreen(),
        const TasksScreen(),
        const AiPlannerScreen(),
        const SettingsScreen(),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          if (tampilBanner) const OfflineBanner(),
          Expanded(
            // Saat pita offline tampil, pita sudah memakai SafeArea atas,
            // sehingga padding atas konten di bawahnya dihapus agar tidak ganda.
            child: tampilBanner
                ? MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: isi,
                  )
                : isi,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _pindah,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Jadwal',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Tugas',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Asisten AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
