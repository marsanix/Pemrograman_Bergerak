import 'package:flutter_test/flutter_test.dart';
import 'package:hadir_kuliah/core/attendance_calculator.dart';
import 'package:hadir_kuliah/core/formatters.dart';
import 'package:hadir_kuliah/core/validators.dart';
import 'package:hadir_kuliah/models/attendance_record.dart';

AttendanceRecord _rec(int i, AttendanceStatus status) => AttendanceRecord(
      id: 'a$i',
      courseId: 'c1',
      date: '2026-11-0${(i % 9) + 1}',
      status: status,
      createdAt: '',
      updatedAt: '',
    );

void main() {
  group('AttendanceStats', () {
    test('tanpa catatan: persen 0, toleransi penuh 3, status aman', () {
      final s = AttendanceStats.fromRecords(
        const [],
        totalMeetings: 14,
        minPercent: 75,
      );
      expect(s.totalRecorded, 0);
      expect(s.percent, 0);
      expect(s.maxAllowedAbsent, 3); // floor(14 * 25%)
      expect(s.remainingAbsentQuota, 3);
      expect(s.risk, AttendanceRisk.aman);
    });

    test('4 hadir dari 5 (termasuk hadir online) = 80%, sisa toleransi 2', () {
      final records = [
        _rec(1, AttendanceStatus.hadirOffline),
        _rec(2, AttendanceStatus.hadirOnline),
        _rec(3, AttendanceStatus.hadirOffline),
        _rec(4, AttendanceStatus.izin),
        _rec(5, AttendanceStatus.hadirOffline),
      ];
      final s = AttendanceStats.fromRecords(records,
          totalMeetings: 14, minPercent: 75);
      expect(s.present, 4);
      expect(s.excused, 1);
      expect(s.absent, 0);
      expect(s.percent, 80);
      expect(s.notPresent, 1);
      expect(s.remainingAbsentQuota, 2);
      expect(s.risk, AttendanceRisk.aman);
    });

    test('tidak hadir tepat sebanyak batas -> di ambang batas', () {
      final records = [
        _rec(1, AttendanceStatus.alpha),
        _rec(2, AttendanceStatus.sakit),
        _rec(3, AttendanceStatus.izin),
        _rec(4, AttendanceStatus.hadirOffline),
      ];
      final s = AttendanceStats.fromRecords(records,
          totalMeetings: 14, minPercent: 75);
      expect(s.notPresent, 3);
      expect(s.remainingAbsentQuota, 0);
      expect(s.risk, AttendanceRisk.ambangBatas);
      expect(s.riskLabel, 'Di ambang batas');
    });

    test('tidak hadir melebihi batas -> melebihi batas (negatif)', () {
      final records = [
        _rec(1, AttendanceStatus.alpha),
        _rec(2, AttendanceStatus.alpha),
        _rec(3, AttendanceStatus.alpha),
        _rec(4, AttendanceStatus.izin),
        _rec(5, AttendanceStatus.hadirOnline),
      ];
      final s = AttendanceStats.fromRecords(records,
          totalMeetings: 14, minPercent: 75);
      expect(s.remainingAbsentQuota, -1);
      expect(s.risk, AttendanceRisk.melebihiBatas);
      expect(s.percent, 20);
    });

    test('target 80% dengan 14 pertemuan -> batas 2 kali tidak hadir', () {
      final s = AttendanceStats.fromRecords(
        const [],
        totalMeetings: 14,
        minPercent: 80,
      );
      expect(s.maxAllowedAbsent, 2); // floor(14 * 20%) = floor(2.8)
    });

    test('semua hadir -> 100%', () {
      final records = List.generate(5, (i) => _rec(i, AttendanceStatus.hadirOffline));
      final s = AttendanceStats.fromRecords(records,
          totalMeetings: 14, minPercent: 75);
      expect(s.percent, 100);
      expect(s.risk, AttendanceRisk.aman);
    });
  });

  group('Formatters & Validators', () {
    test('hitungMundur: terlambat, hari ini, besok, beberapa hari', () {
      final now = DateTime(2026, 12, 15, 10, 0);
      expect(hitungMundur(DateTime(2026, 12, 14, 10, 0), now: now),
          'Terlambat 1 hari');
      expect(hitungMundur(DateTime(2026, 12, 15, 14, 30), now: now),
          'Hari ini, 14:30');
      expect(hitungMundur(DateTime(2026, 12, 16, 9, 0), now: now),
          'Besok, 09:00');
      expect(hitungMundur(DateTime(2026, 12, 20, 9, 0), now: now),
          '5 hari lagi');
    });

    test('hariTersisa: negatif saat terlambat, 0 saat < 24 jam', () {
      final now = DateTime(2026, 12, 15, 10, 0);
      expect(hariTersisa(now.subtract(const Duration(hours: 5)), now: now), -1);
      expect(hariTersisa(now.add(const Duration(hours: 5)), now: now), 0);
      expect(hariTersisa(now.add(const Duration(days: 2, hours: 1)), now: now), 2);
      expect(hariTersisa(now.subtract(const Duration(days: 2)), now: now), -2);
    });

    test('formatMenit & tanggal', () {
      expect(formatMenit(45), '45 menit');
      expect(formatMenit(60), '1 jam');
      expect(formatMenit(90), '1 jam 30 menit');
      expect(dateKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(tanggalPendek(DateTime(2026, 12, 15)), '15 Des 2026');
      expect(tanggalPanjang(DateTime(2026, 12, 15)), 'Selasa, 15 Desember 2026');
    });

    test('validators: wajib, kode, rentang angka, jam', () {
      expect(Validators.namaMataKuliah(''), isNotNull);
      expect(Validators.namaMataKuliah('AI'), isNotNull); // < 3 karakter
      expect(Validators.namaMataKuliah('Kecerdasan Buatan'), isNull);
      expect(Validators.kodeMataKuliah('IF-201'), isNull);
      expect(Validators.kodeMataKuliah('!@#'), isNotNull);
      expect(Validators.angkaRentang('0', label: 'SKS', min: 1, max: 6), isNotNull);
      expect(Validators.angkaRentang('abc', label: 'SKS', min: 1, max: 6), isNotNull);
      expect(Validators.angkaRentang('3', label: 'SKS', min: 1, max: 6), isNull);
      expect(Validators.jam('25:00'), isNotNull);
      expect(Validators.jam('08:30'), isNull);
    });

    test('normalkanSupabaseUrl mengubah tautan dashboard menjadi Project URL API', () {
      expect(
          normalkanSupabaseUrl(
              'https://supabase.com/dashboard/project/bvlnsdacxuumgsshozdu'),
          'https://bvlnsdacxuumgsshozdu.supabase.co');
      expect(
          normalkanSupabaseUrl(
              'https://supabase.com/dashboard/project/bvlnsdacxuumgsshozdu/editor'),
          'https://bvlnsdacxuumgsshozdu.supabase.co');
      expect(normalkanSupabaseUrl('https://abc123xyz.supabase.co/'),
          'https://abc123xyz.supabase.co');
      expect(normalkanSupabaseUrl('abc123xyz.supabase.co'),
          'https://abc123xyz.supabase.co');
      expect(normalkanSupabaseUrl(''), '');
    });

    test('Validators.urlSupabase menolak tautan dashboard dan menerima Project URL', () {
      expect(Validators.urlSupabase(''), isNull);
      expect(Validators.urlSupabase('https://bvlnsdacxuumgsshozdu.supabase.co'),
          isNull);
      expect(
          Validators.urlSupabase(
              'https://supabase.com/dashboard/project/bvlnsdacxuumgsshozdu'),
          isNull); // dinormalkan otomatis sebelum divalidasi
      expect(Validators.urlSupabase('https://supabase.com/dashboard'),
          contains('dashboard'));
      expect(Validators.urlSupabase('bukan url'), isNotNull);
    });
  });
}
