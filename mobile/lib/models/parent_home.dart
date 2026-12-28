import 'child.dart';

typedef QuickQuestion = ({String id, String from, String? avatarUrl, String text});

typedef ActiveTeacher = ({
  String id,
  String name,
  String? avatarUrl,
  String next,

  /// `null` = belum ada percakapan.
  String? chatId,
});

/// Laporan observasi dari psikolog, ringkas.
typedef ObservationSummary = ({String id, String psychologist, String child});

typedef CheckinDay = ({String day, int reward, bool done, bool today, bool bonus});

/// Kartu check-in minggu ini, Senin sampai Minggu.
class CheckinWeek {
  const CheckinWeek({required this.days, required this.claimed});

  factory CheckinWeek.fromJson(Map<String, dynamic> json) {
    final days = json['days'] as List;
    return CheckinWeek(
      claimed: json['todayDone'] as bool,
      days: [
        for (final (i, day) in days.indexed)
          (
            day: day['day'] as String,
            reward: day['reward'] as int,
            done: day['status'] == 'done',
            today: i == _todayIndex,
            bonus: i == days.length - 1,
          ),
      ],
    );
  }

  /// Sebelum ada anak: kartu tetap tampil, tapi belum bisa diklaim.
  factory CheckinWeek.empty() {
    const names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const rewards = [10, 15, 20, 25, 30, 40, 100];
    return CheckinWeek(
      claimed: false,
      days: [
        for (final (i, name) in names.indexed)
          (day: name, reward: rewards[i], done: false, today: i == _todayIndex, bonus: i == 6),
      ],
    );
  }

  final List<CheckinDay> days;
  final bool claimed;

  static int get _todayIndex => DateTime.now().weekday - 1;
}

/// Semua data beranda orang tua.
class ParentHome {
  const ParentHome({
    required this.name,
    required this.points,
    required this.unread,
    required this.plus,
    required this.children,
    required this.question,
    required this.teachers,
    required this.checkin,
    required this.observations,
  });

  final String name;
  final int points;

  /// Jumlah notifikasi yang belum dibaca.
  final int unread;

  /// Berlangganan Dubidu Plus.
  final bool plus;
  final List<Child> children;
  final QuickQuestion? question;
  final List<ActiveTeacher> teachers;
  final CheckinWeek checkin;

  /// Terbaru lebih dulu.
  final List<ObservationSummary> observations;

  ParentHome copyWith({
    int? points,
    int? unread,
    List<Child>? children,
    CheckinWeek? checkin,
    bool clearQuestion = false,
  }) => ParentHome(
    name: name,
    points: points ?? this.points,
    unread: unread ?? this.unread,
    plus: plus,
    children: children ?? this.children,
    question: clearQuestion ? null : question,
    teachers: teachers,
    checkin: checkin ?? this.checkin,
    observations: observations,
  );
}
