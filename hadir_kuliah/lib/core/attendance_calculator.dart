import '../models/attendance_record.dart';

/// Tingkat risiko kehadiran sebuah mata kuliah.
enum AttendanceRisk {
  /// Masih ada sisa toleransi tidak hadir.
  aman,

  /// Toleransi tidak hadir sudah habis; sekali tidak hadir lagi akan melewati batas.
  ambangBatas,

  /// Jumlah tidak hadir sudah melebihi batas.
  melebihiBatas,
}

/// Hasil perhitungan kehadiran satu mata kuliah (fungsi murni, mudah diuji).
class AttendanceStats {
  final int totalRecorded; // pertemuan yang sudah dicatat
  final int present; // hadir offline + hadir online
  final int excused; // izin + sakit
  final int absent; // alpha
  final int totalMeetings; // rencana total pertemuan (mis. 14)
  final int minPercent; // target minimal kehadiran (mis. 75)

  const AttendanceStats({
    required this.totalRecorded,
    required this.present,
    required this.excused,
    required this.absent,
    required this.totalMeetings,
    required this.minPercent,
  });

  factory AttendanceStats.fromRecords(
    List<AttendanceRecord> records, {
    required int totalMeetings,
    required int minPercent,
  }) {
    var present = 0;
    var excused = 0;
    var absent = 0;
    for (final r in records) {
      switch (r.status) {
        case AttendanceStatus.hadirOffline:
        case AttendanceStatus.hadirOnline:
          present++;
        case AttendanceStatus.izin:
        case AttendanceStatus.sakit:
          excused++;
        case AttendanceStatus.alpha:
          absent++;
      }
    }
    return AttendanceStats(
      totalRecorded: records.length,
      present: present,
      excused: excused,
      absent: absent,
      totalMeetings: totalMeetings,
      minPercent: minPercent,
    );
  }

  int get notPresent => excused + absent;

  /// Persentase kehadiran dari pertemuan yang sudah tercatat.
  double get percent => totalRecorded == 0 ? 0 : present * 100 / totalRecorded;

  /// Batas maksimal tidak hadir dari total pertemuan.
  /// Contoh: 14 pertemuan, target 75% -> floor(14 * 25%) = 3.
  int get maxAllowedAbsent => ((totalMeetings * (100 - minPercent)) / 100).floor();

  /// Sisa toleransi tidak hadir (negatif berarti sudah melewati batas).
  int get remainingAbsentQuota => maxAllowedAbsent - notPresent;

  AttendanceRisk get risk {
    if (remainingAbsentQuota < 0) return AttendanceRisk.melebihiBatas;
    if (remainingAbsentQuota == 0) return AttendanceRisk.ambangBatas;
    return AttendanceRisk.aman;
  }

  String get riskLabel {
    switch (risk) {
      case AttendanceRisk.aman:
        return 'Aman';
      case AttendanceRisk.ambangBatas:
        return 'Di ambang batas';
      case AttendanceRisk.melebihiBatas:
        return 'Melebihi batas';
    }
  }
}
