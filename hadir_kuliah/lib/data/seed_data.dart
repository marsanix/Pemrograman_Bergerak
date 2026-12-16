import '../core/formatters.dart';
import '../models/attendance_record.dart';
import '../models/course.dart';
import '../models/task_item.dart';

/// Data contoh (dummy) untuk eksplorasi aplikasi & pengujian.
/// Semua nama, mata kuliah, dan jadwal bersifat fiktif, bukan data pribadi asli.
class DataContoh {
  final List<Course> courses;
  final List<AttendanceRecord> attendance;
  final List<TaskItem> tasks;

  const DataContoh({
    required this.courses,
    required this.attendance,
    required this.tasks,
  });

  static int _hariBergeser(int hariIni, int offset) =>
      ((hariIni - 1 + offset) % 7) + 1;

  /// Tanggal sesi ke-[mingguLalu] (1 = sesi terakhir) untuk mata kuliah
  /// yang berjadwal pada [weekday]. Tidak pernah jatuh pada hari ini.
  static DateTime _tanggalSesi(DateTime now, int weekday, int mingguLalu) {
    final today = DateTime(now.year, now.month, now.day);
    var selisih = (today.weekday - weekday) % 7;
    if (selisih == 0) selisih = 7;
    return today.subtract(Duration(days: selisih + (mingguLalu - 1) * 7));
  }

  static DataContoh buat({DateTime? now}) {
    final n = now ?? DateTime.now();
    final iso = n.toIso8601String();

    final c1 = Course(
      id: 'c1',
      name: 'Algoritma dan Pemrograman',
      code: 'IF101',
      lecturer: 'Tim Pengajar A',
      credits: 3,
      day: n.weekday,
      startTime: '08:00',
      endTime: '10:30',
      mode: CourseMode.hybrid,
      location: 'Ruang 2.1 / Zoom',
      totalMeetings: 14,
      minAttendancePercent: 75,
      createdAt: iso,
    );
    final c2 = Course(
      id: 'c2',
      name: 'Basis Data',
      code: 'IF102',
      lecturer: 'Tim Pengajar B',
      credits: 2,
      day: _hariBergeser(n.weekday, 1),
      startTime: '10:00',
      endTime: '12:00',
      mode: CourseMode.tatapMuka,
      location: 'Lab Komputer 3',
      totalMeetings: 14,
      minAttendancePercent: 75,
      createdAt: iso,
    );
    final c3 = Course(
      id: 'c3',
      name: 'Pemrograman Bergerak',
      code: 'IF201',
      lecturer: 'Tim Pengajar C',
      credits: 3,
      day: _hariBergeser(n.weekday, 2),
      startTime: '13:00',
      endTime: '15:00',
      mode: CourseMode.hybrid,
      location: 'Ruang 3.4 / Google Meet',
      totalMeetings: 14,
      minAttendancePercent: 75,
      createdAt: iso,
    );
    final c4 = Course(
      id: 'c4',
      name: 'Jaringan Komputer',
      code: 'IF202',
      lecturer: 'Tim Pengajar D',
      credits: 2,
      day: _hariBergeser(n.weekday, 4),
      startTime: '16:00',
      endTime: '17:30',
      mode: CourseMode.online,
      location: 'Microsoft Teams',
      totalMeetings: 14,
      minAttendancePercent: 80,
      createdAt: iso,
    );
    final courses = [c1, c2, c3, c4];

    final attendance = <AttendanceRecord>[];
    void tambahSesi(
      Course c,
      int mingguLalu,
      AttendanceStatus status, [
      String note = '',
    ]) {
      final tanggal = _tanggalSesi(n, c.day, mingguLalu);
      final key = dateKey(tanggal);
      attendance.add(AttendanceRecord(
        id: 'a-${c.id}-$mingguLalu',
        courseId: c.id,
        date: key,
        status: status,
        note: note,
        createdAt: iso,
        updatedAt: iso,
      ));
    }

    // c1: 4 hadir dari 5 sesi (80%) -> aman.
    tambahSesi(c1, 1, AttendanceStatus.hadirOffline);
    tambahSesi(c1, 2, AttendanceStatus.hadirOnline, 'Kelas hybrid via Zoom');
    tambahSesi(c1, 3, AttendanceStatus.hadirOffline);
    tambahSesi(c1, 4, AttendanceStatus.izin, 'Kegiatan keluarga');
    tambahSesi(c1, 5, AttendanceStatus.hadirOffline);

    // c2: 4 hadir dari 5 sesi (80%) -> sisa toleransi 2.
    tambahSesi(c2, 1, AttendanceStatus.hadirOffline);
    tambahSesi(c2, 2, AttendanceStatus.hadirOffline);
    tambahSesi(c2, 3, AttendanceStatus.alpha);
    tambahSesi(c2, 4, AttendanceStatus.hadirOffline);
    tambahSesi(c2, 5, AttendanceStatus.hadirOffline);

    // c3: 2 hadir dari 4 sesi (50%) -> masih aman tetapi mendekati batas.
    tambahSesi(c3, 1, AttendanceStatus.hadirOnline);
    tambahSesi(c3, 2, AttendanceStatus.alpha);
    tambahSesi(c3, 3, AttendanceStatus.alpha);
    tambahSesi(c3, 4, AttendanceStatus.hadirOnline, 'Presentasi kelompok');

    // c4: 2 hadir dari 6 sesi, 4 tidak hadir (batas 80% hanya 2) -> melebihi batas.
    tambahSesi(c4, 1, AttendanceStatus.hadirOnline);
    tambahSesi(c4, 2, AttendanceStatus.alpha);
    tambahSesi(c4, 3, AttendanceStatus.alpha);
    tambahSesi(c4, 4, AttendanceStatus.izin);
    tambahSesi(c4, 5, AttendanceStatus.alpha);
    tambahSesi(c4, 6, AttendanceStatus.hadirOnline, 'Kelas online via Teams');

    TaskItem tugas(
      String id,
      String? courseId,
      String title,
      String notes,
      Duration offset,
      int estimasi,
      TaskPriority prioritas,
      TaskStatus status,
    ) {
      final deadline = n.add(offset);
      return TaskItem(
        id: id,
        courseId: courseId,
        title: title,
        notes: notes,
        deadline: deadline,
        estimatedMinutes: estimasi,
        priority: prioritas,
        status: status,
        createdAt: iso,
        updatedAt: iso,
      );
    }

    final tasks = [
      tugas(
        't1',
        'c3',
        'Laporan UTS: rancangan aplikasi presensi hybrid',
        'Susun analisis masalah, wireframe, dan pembagian fitur inti.',
        const Duration(days: 1, hours: 3),
        120,
        TaskPriority.high,
        TaskStatus.todo,
      ),
      tugas(
        't2',
        'c3',
        'Kuis online Flutter Widget',
        'Pelajari StatefulWidget, ListView, dan Form.',
        const Duration(days: 2, hours: 2),
        40,
        TaskPriority.medium,
        TaskStatus.todo,
      ),
      tugas(
        't3',
        'c2',
        'Latihan normalisasi basis data',
        'Kerjakan studi kasus perpustakaan (1NF sampai 3NF).',
        const Duration(days: 3, hours: 5),
        90,
        TaskPriority.medium,
        TaskStatus.doing,
      ),
      tugas(
        't4',
        'c1',
        'Tugas praktikum: algoritma pengurutan',
        'Implementasikan bubble sort dan merge sort, lalu bandingkan.',
        const Duration(days: 5, hours: 1),
        60,
        TaskPriority.low,
        TaskStatus.todo,
      ),
      tugas(
        't5',
        'c4',
        'Rangkuman materi subnetting',
        'Buat catatan rumus CIDR dan contoh perhitungan.',
        const Duration(hours: -20),
        45,
        TaskPriority.high,
        TaskStatus.todo,
      ),
      tugas(
        't6',
        'c1',
        'Membaca modul rekursi',
        'Modul 4 halaman 1-20.',
        const Duration(days: -3),
        30,
        TaskPriority.low,
        TaskStatus.done,
      ),
    ];

    return DataContoh(
      courses: courses,
      attendance: attendance,
      tasks: tasks,
    );
  }
}
