import '../utils/format.dart';
import 'consultation.dart';
import 'registration.dart';

enum SessionPhase {
  upcoming,

  /// Sesinya sudah berlangsung, hasil observasinya belum ditulis.
  needsReport,
  done,
}

/// Satu sesi konsultasi yang sudah dibayar, dilihat psikolog maupun orang tua.
class ConsultSession {
  ConsultSession.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      completed = json['status'] == 'COMPLETED',
      type = ConsultationType.values.firstWhere((type) => type.code == json['type']),
      start = DateTime.parse(json['scheduledAt'] as String).toUtc(),
      minutes = json['durationMin'] as int,
      psychologist = json['psychologist']['name'] as String,
      psychologistAvatar = json['psychologist']['avatarUrl'] as String?,
      parentId = json['parent']['id'] as String,
      parent = json['parent']['name'] as String,
      childId = json['child']?['id'] as String?,
      child = json['child']?['name'] as String?,
      childGender = json['child']?['gender'] == 'MALE' ? Gender.male : Gender.female,
      complaint = switch (json['complaint']) {
        final String text when text.trim().isNotEmpty => text.trim(),
        _ => null,
      },
      observation = json['result']?['observation'] as String?,
      recommendations = [
        for (final part in (json['result']?['recommendation'] as String? ?? '').split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];

  final String id;
  final bool completed;
  final ConsultationType type;

  /// UTC.
  final DateTime start;
  final int minutes;
  final String psychologist;
  final String? psychologistAvatar;
  final String parentId;
  final String parent;

  /// `null` kalau orang tua memesan tanpa memilih anak.
  final String? childId;
  final String? child;
  final Gender childGender;

  /// Yang ditulis orang tua saat memesan.
  final String? complaint;
  final String? observation;
  final List<String> recommendations;

  String get childName => child ?? 'Anak';

  DateTime get end => start.add(Duration(minutes: minutes));

  /// Ruang panggilan dibuka 15 menit sebelum jadwal sampai 30 menit setelah selesai,
  /// sama dengan aturan server.
  DateTime get opensAt => start.subtract(const Duration(minutes: 15));
  DateTime get closesAt => end.add(const Duration(minutes: 30));

  /// Tanggal dan jam mulai di WIB.
  DateTime get startWib => _wib(start);

  /// "10:00 – 11:00"
  String get hours => '${formatTime(startWib)} – ${formatTime(_wib(end))}';

  bool started(DateTime now) => !now.isBefore(start);

  /// [finished]: sudah ditandai selesai sebelum waktunya habis.
  SessionPhase phase(DateTime now, {bool finished = false}) => completed
      ? SessionPhase.done
      : finished || now.isAfter(end)
      ? SessionPhase.needsReport
      : SessionPhase.upcoming;

  bool isToday(DateTime now) => _daysFrom(now) == 0;

  /// "Hari ini", "Besok", "Kemarin", atau "6 Nov".
  String day(DateTime now) => switch (_daysFrom(now)) {
    0 => 'Hari ini',
    1 => 'Besok',
    -1 => 'Kemarin',
    _ => formatDayMonth(startWib),
  };

  int _daysFrom(DateTime now) {
    final today = _wib(now);
    final date = startWib;
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  }

  static DateTime _wib(DateTime time) => wibTime(time.toUtc().toIso8601String());
}

/// Usia dan kebutuhan anak yang dikonsultasikan.
class ConsultChild {
  ConsultChild.fromJson(Map<String, dynamic> json)
    : age = json['age'] as int?,
      needs = [for (final need in json['needs'] as List) need['label'] as String];

  final int? age;
  final List<String> needs;
}
