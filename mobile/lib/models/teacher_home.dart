import '../utils/format.dart';
import 'child.dart';
import 'parent_home.dart';

typedef TodaySession = ({String time, String childName});

/// Semua data beranda shadow teacher.
class TeacherHome {
  const TeacherHome({
    required this.name,
    required this.verified,
    required this.points,
    required this.unread,
    required this.plus,
    required this.children,
    required this.today,
    required this.earnings,
    required this.growthPercent,
    required this.done,
    required this.target,
    required this.checkin,
  });

  final String name;

  /// Sudah diverifikasi admin.
  final bool verified;
  final int points;

  /// Jumlah notifikasi yang belum dibaca.
  final int unread;

  /// Berlangganan Dubidu Plus.
  final bool plus;

  /// Anak yang sedang didampingi.
  final List<Child> children;

  /// Sesi hari ini, paling pagi lebih dulu.
  final List<TodaySession> today;

  /// Pendapatan bulan ini.
  final int earnings;

  /// Pendapatan minggu ini dibanding minggu lalu.
  final int growthPercent;

  /// Sesi selesai bulan ini, dari [target].
  final int done;
  final int target;
  final CheckinWeek checkin;

  double get progress => target > 0 ? (done / target).clamp(0, 1) : 0;

  TeacherHome copyWith({int? points, int? unread, CheckinWeek? checkin}) => TeacherHome(
    name: name,
    verified: verified,
    points: points ?? this.points,
    unread: unread ?? this.unread,
    plus: plus,
    children: children,
    today: today,
    earnings: earnings,
    growthPercent: growthPercent,
    done: done,
    target: target,
    checkin: checkin ?? this.checkin,
  );
}

/// Satu sesi pendampingan di jadwal teacher.
class TeacherSession {
  TeacherSession.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      childId = json['childId'] as String,
      number = json['number'] as int? ?? 0,
      date = DateTime.parse(json['date'] as String),
      time = json['time'] as String,
      reportId = json['reportId'] as String?,
      needsAttention = json['needsAttention'] as bool? ?? false;

  final String id;
  final String childId;

  /// Sesi keberapa.
  final int number;
  final DateTime date;

  /// "08:00 - 11:00"
  final String time;

  /// `null` = laporannya belum ditulis.
  final String? reportId;
  final bool needsAttention;

  bool get reported => reportId != null;

  /// Laporan baru bisa ditulis mulai hari sesinya.
  bool canReport(DateTime today) => !reported && !date.isAfter(today);
}

/// Tanggal hari ini di WIB, sama dengan hitungan server.
DateTime todayWib([DateTime? now]) {
  final DateTime(:year, :month, :day) = wibTime((now ?? DateTime.now()).toUtc().toIso8601String());
  return DateTime(year, month, day);
}
