/// Kumpulan fungsi format tanggal & teks berbahasa Indonesia.
/// Sengaja ditulis manual (tanpa locale database) agar sederhana dan
/// hasilnya sama di Android maupun web.
library;

const List<String> kHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> kBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const List<String> kBulanSingkat = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String duaDigit(int n) => n.toString().padLeft(2, '0');

/// 1 = Senin ... 7 = Minggu
String namaHari(int weekday) => kHari[(weekday - 1).clamp(0, 6)];

/// Contoh: "Senin, 15 Desember 2026"
String tanggalPanjang(DateTime d) =>
    '${namaHari(d.weekday)}, ${d.day} ${kBulan[d.month - 1]} ${d.year}';

/// Contoh: "15 Des 2026"
String tanggalPendek(DateTime d) =>
    '${d.day} ${kBulanSingkat[d.month - 1]} ${d.year}';

/// Contoh: "15 Des 2026, 14:05"
String tanggalJam(DateTime d) => '${tanggalPendek(d)}, ${jam(d)}';

/// Contoh: "14:05"
String jam(DateTime d) => '${duaDigit(d.hour)}:${duaDigit(d.minute)}';

/// Kunci tanggal untuk SQLite: "YYYY-MM-DD".
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${duaDigit(d.month)}-${duaDigit(d.day)}';

/// Contoh: 90 -> "1 jam 30 menit"
String formatMenit(int total) {
  if (total < 60) return '$total menit';
  final j = total ~/ 60;
  final m = total % 60;
  return m == 0 ? '$j jam' : '$j jam $m menit';
}

String persen(double nilai) => '${nilai.toStringAsFixed(1)}%';

/// Teks hitung mundur relatif terhadap [now].
/// Contoh: "Terlambat 2 hari", "Hari ini, 14:00", "Besok, 09:00", "5 hari lagi".
String hitungMundur(DateTime deadline, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = deadline.difference(n);

  if (diff.isNegative) {
    final d = diff.abs();
    if (d.inDays >= 1) return 'Terlambat ${d.inDays} hari';
    if (d.inHours >= 1) return 'Terlambat ${d.inHours} jam';
    return 'Terlambat ${d.inMinutes < 1 ? 1 : d.inMinutes} menit';
  }

  final today = DateTime(n.year, n.month, n.day);
  final deadlineDay = DateTime(deadline.year, deadline.month, deadline.day);
  final selisihHari = deadlineDay.difference(today).inDays;

  if (selisihHari == 0) return 'Hari ini, ${jam(deadline)}';
  if (selisihHari == 1) return 'Besok, ${jam(deadline)}';
  if (selisihHari < 7) return '$selisihHari hari lagi';
  if (selisihHari < 14) return '1 minggu lagi';
  return '${(selisihHari / 7).floor()} minggu lagi';
}

/// Jumlah hari tersisa menuju [deadline].
/// Positif = masih ada sisa hari, 0 = jatuh tempo dalam < 24 jam ke depan,
/// negatif = sudah terlambat (minimal -1).
int hariTersisa(DateTime deadline, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = deadline.difference(n);
  if (diff.isNegative) {
    final hari = (diff.abs().inMinutes / 1440).ceil();
    return hari == 0 ? -1 : -hari;
  }
  return diff.inMinutes ~/ 1440;
}

/// Contoh: "baru saja", "5 menit lalu", "2 jam lalu", "3 hari lalu".
String waktuLalu(DateTime waktu, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(waktu);
  if (diff.inSeconds < 60) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}
