import '../utils/format.dart';
import 'registration.dart';
import 'tone.dart';

enum EngagementStatus {
  active('Aktif', Tone.green),
  completed('Selesai', Tone.blue),
  cancelled('Dibatalkan', Tone.gray);

  const EngagementStatus(this.label, this.tone);

  static EngagementStatus fromJson(Object? json) => switch (json) {
    'COMPLETED' => completed,
    'CANCELLED' => cancelled,
    _ => active,
  };

  final String label;
  final Tone tone;
}

typedef Tag = ({String label, Tone tone});

/// Pendampingan satu anak oleh satu shadow teacher.
class Engagement {
  Engagement.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      status = EngagementStatus.fromJson(json['status']),
      teacherId = json['teacher']['id'] as String,
      teacherName = json['teacher']['name'] as String,
      teacherAvatarUrl = json['teacher']['avatarUrl'] as String?,
      parentName = json['parent']['name'] as String,
      childId = json['child']['id'] as String,
      childName = json['child']['name'] as String,
      childAge = json['child']['age'] as int?,
      childGender = json['child']['gender'] == 'MALE' ? Gender.male : Gender.female,
      chatId = json['chatId'] as String?,
      tags = [
        for (final tag in json['tags'] as List)
          (label: tag['label'] as String, tone: Tone.fromJson(tag['tone'])),
      ],
      nextSession = json['nextSession'] as String?,
      done = json['done'] as int,
      total = json['total'] as int,
      phase = json['phase'] as String? ?? '-',
      rate = json['ratePerSession'] as int,
      frequency = json['frequency'] as String?,
      location = json['location'] as String?,
      startDate = _date(json['startDate']),
      endDate = _date(json['endDate']);

  final String id;
  final EngagementStatus status;
  final String teacherId;
  final String teacherName;
  final String? teacherAvatarUrl;
  final String parentName;
  final String childId;
  final String childName;
  final int? childAge;
  final Gender childGender;

  /// `null` = belum ada percakapan.
  final String? chatId;
  final List<Tag> tags;

  /// "Jumat, 15:00", atau `null` kalau belum dijadwalkan.
  final String? nextSession;

  /// Jumlah sesi yang sudah selesai dari [total].
  final int done;
  final int total;
  final String phase;

  /// Tarif per sesi.
  final int rate;
  final String? frequency;
  final String? location;
  final DateTime? startDate;
  final DateTime? endDate;

  double get progress => total > 0 ? (done / total).clamp(0, 1) : 0;

  /// "66.7%"
  String get progressLabel {
    final percent = (progress * 1000).round() / 10;
    return '${percent % 1 == 0 ? percent.toInt() : percent}%';
  }

  static DateTime? _date(Object? json) => json is String ? DateTime.parse(json) : null;
}

/// Jam mulai dan selesai satu sesi, dalam WIB.
typedef SessionTime = ({DateTime start, DateTime end});

/// Pembayaran dibagi per beberapa sesi.
typedef Installment = ({String label, String sessions, int amount, bool done});

/// Rincian lengkap satu pendampingan.
class Contract {
  Contract.fromJson(Map<String, dynamic> json, {required this.platformFee, DateTime? now})
    : engagement = Engagement.fromJson(json),
      sessions = [
        for (final session in json['sessions'] as List)
          (start: wibTime(session['startAt'] as String), end: wibTime(session['endAt'] as String)),
      ],
      upcoming = [
        for (final session in json['sessions'] as List)
          if (session['status'] == 'SCHEDULED' &&
              !DateTime.parse(session['startAt'] as String).isBefore(now ?? DateTime.now()))
            (
              start: wibTime(session['startAt'] as String),
              end: wibTime(session['endAt'] as String),
            ),
      ]..sort((a, b) => a.start.compareTo(b.start));

  static const _sessionsPerInstallment = 4;

  final Engagement engagement;

  /// Potongan platform dari pendapatan teacher, misalnya 0.1.
  final double platformFee;
  final List<SessionTime> sessions;

  /// Sesi yang belum berlangsung, terdekat lebih dulu.
  final List<SessionTime> upcoming;

  String get period {
    final start = engagement.startDate;
    if (start == null) return '-';
    final end = engagement.endDate;
    return '${formatShortDate(start)} – ${end == null ? 'berjalan' : formatShortDate(end)}';
  }

  /// "2x seminggu (Jum, Sab)", dibaca dari jadwal sesinya.
  String get frequency {
    final weekdays = {for (final session in sessions) session.start.weekday}.toList()..sort();
    if (weekdays.isEmpty) return engagement.frequency ?? '-';
    final names = [
      for (final weekday in weekdays)
        dayName(sessions.firstWhere((session) => session.start.weekday == weekday).start)
            .substring(0, 3),
    ];
    return '${weekdays.length}x seminggu (${names.join(', ')})';
  }

  String get duration {
    final session = upcoming.firstOrNull ?? sessions.lastOrNull;
    if (session == null) return '-';
    return '${session.end.difference(session.start).inMinutes} menit per sesi';
  }

  List<Installment> get installments {
    final Engagement(:total, :rate, :done) = engagement;
    return [
      for (var from = 1; from <= total; from += _sessionsPerInstallment)
        () {
          final last = from + _sessionsPerInstallment - 1;
          final to = last < total ? last : total;
          return (
            label: 'Termin ${from ~/ _sessionsPerInstallment + 1}',
            sessions: from == to ? 'Sesi $from' : 'Sesi $from–$to',
            amount: (to - from + 1) * rate,
            done: to <= done,
          );
        }(),
    ];
  }
}

enum ApplicationStatus {
  accepted('Diterima', Tone.green),
  pending('Menunggu', Tone.gray),
  rejected('Ditolak', Tone.red),
  cancelled('Dibatalkan', Tone.gray);

  const ApplicationStatus(this.label, this.tone);

  static ApplicationStatus fromJson(Object? json) => switch (json) {
    'ACCEPTED' => accepted,
    'PENDING' => pending,
    'CANCELLED' => cancelled,
    _ => rejected,
  };

  final String label;
  final Tone tone;
}

/// Pengajuan pendampingan, dari orang tua maupun teacher.
class Application {
  Application.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      status = ApplicationStatus.fromJson(json['status']),
      date = json['date'] as String,
      fromParent = json['initiatedBy'] == 'PARENT',
      childId = json['child']['id'] as String,
      childName = json['child']['name'] as String,
      childAge = json['child']['age'] as int?,
      childGender = json['child']['gender'] == 'MALE' ? Gender.male : Gender.female,
      childGrade = _text(json['child']['grade']),
      childCondition = _text(json['child']['condition']),
      childNeeds = [
        for (final need in json['child']['needs'] as List? ?? const []) need['label'] as String,
      ],
      teacherId = json['teacher']['id'] as String,
      teacherName = json['teacher']['name'] as String,
      teacherAvatarUrl = json['teacher']['avatarUrl'] as String?,
      specialty = json['teacher']['specialty'] as String? ?? 'Shadow Teacher';

  final String id;
  final ApplicationStatus status;

  /// Tanggal diajukan, siap tampil.
  final String date;

  /// Diajukan orang tua; `false` = teacher yang menawarkan diri.
  final bool fromParent;
  final String childId;

  /// Untuk teacher hanya inisial sampai pengajuannya diterima.
  final String childName;
  final int? childAge;
  final Gender childGender;
  final String? childGrade;
  final String? childCondition;
  final List<String> childNeeds;
  final String teacherId;
  final String teacherName;
  final String? teacherAvatarUrl;
  final String specialty;

  /// Permintaan orang tua yang belum dijawab teacher.
  bool get awaitsTeacher => fromParent && status == ApplicationStatus.pending;

  static String? _text(Object? json) => json is String && json.trim().isNotEmpty ? json : null;
}
