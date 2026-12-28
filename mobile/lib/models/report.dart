import '../utils/format.dart';
import 'tone.dart';

typedef AspectScore = ({String label, double value, String status, Tone tone});

/// Report card satu sesi, ringkas.
class SessionReport {
  SessionReport.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      date = DateTime.parse(json['date'] as String),
      number = json['number'] as int,
      teacher = json['teacher'] as String,
      time = json['time'] as String,
      scores = [
        for (final score in json['scores'] as List)
          (
            label: score['label'] as String,
            value: (score['value'] as num).toDouble(),
            status: score['status'] as String,
            tone: Tone.fromJson(score['tone']),
          ),
      ],
      dailyNote = json['dailyNote'] as String,
      achievement = _text(json['achievement']),
      sensoryNote = _text(json['sensoryNote']),
      needsAttention = json['needsAttention'] as bool? ?? false;

  final String id;
  final DateTime date;

  /// Sesi keberapa.
  final int number;
  final String teacher;

  /// "08:00 - 11:00"
  final String time;
  final List<AspectScore> scores;
  final String dailyNote;
  final String? achievement;
  final String? sensoryNote;
  final bool needsAttention;

  /// Rata-rata semua aspek.
  double get average => averageOf(scores.map((score) => score.value));

  static String? _text(Object? json) => json is String && json.trim().isNotEmpty ? json : null;
}

typedef AspectTrend = ({String label, double value, String trend, String delta, Tone tone});

typedef ReportPhoto = ({String url, String caption});

/// Report card lengkap.
class ReportDetail {
  ReportDetail.fromJson(Map<String, dynamic> json)
    : summary = SessionReport.fromJson(json),
      childName = json['childName'] as String,
      sentAt = wibTime(json['verifiedAt'] as String),
      notes = [
        for (final note in json['teacherNote'] as List)
          if ((note as String).trim().isNotEmpty) note,
      ],
      improved = (json['improved'] as List).cast<String>(),
      attention = (json['attention'] as List).cast<String>(),
      homeTip = SessionReport._text(json['homeTip']),
      aspects = [
        for (final aspect in json['aspects'] as List)
          (
            label: aspect['label'] as String,
            value: (aspect['value'] as num).toDouble(),
            trend: aspect['trend'] as String,
            delta: aspect['delta'] as String,
            tone: Tone.fromJson(aspect['tone']),
          ),
      ],
      growthScore = (json['growthScore'] as num).toDouble(),
      growthDelta = json['growthDelta'] as String,
      photos = [
        for (final (i, photo) in (json['photos'] as List).indexed)
          (
            url: photo['url'] as String,
            caption: SessionReport._text(photo['caption']) ?? 'Foto ${i + 1}',
          ),
      ];

  final SessionReport summary;
  final String childName;

  /// Waktu dikirim teacher, WIB.
  final DateTime sentAt;

  /// Paragraf catatan teacher; `**kata**` ditebalkan.
  final List<String> notes;
  final List<String> improved;
  final List<String> attention;
  final String? homeTip;
  final List<AspectTrend> aspects;

  /// Rata-rata semua aspek, skala 5.
  final double growthScore;

  /// Dibanding laporan sebelumnya, misalnya "+12%". Kosong untuk laporan pertama.
  final String growthDelta;
  final List<ReportPhoto> photos;

  String get progressLabel => switch (growthScore) {
    >= 4.5 => 'Sangat Baik',
    >= 4 => 'Baik',
    >= 3 => 'Cukup',
    _ => 'Perlu Perhatian',
  };
}

typedef WeeklyScore = ({String label, double value});

typedef AspectGrowth = ({String label, double start, double now, Tone tone});

typedef Milestone = ({String date, String title, String text, Tone tone});

/// Perkembangan anak, dihitung dari semua report card-nya.
class Growth {
  const Growth._({required this.weeks, required this.aspects, required this.milestones});

  factory Growth.from(List<SessionReport> reports) {
    if (reports.isEmpty) return const Growth._(weeks: [], aspects: [], milestones: []);
    final oldestFirst = [...reports]..sort((a, b) => a.date.compareTo(b.date));

    // rata-rata semua sesi dalam satu minggu, Senin sampai Minggu
    final byWeek = <DateTime, List<double>>{};
    for (final report in oldestFirst) {
      final DateTime(:year, :month, :day, :weekday) = report.date;
      (byWeek[DateTime(year, month, day - weekday + 1)] ??= []).add(report.average);
    }
    final weeks = [
      for (final MapEntry(:key, :value) in byWeek.entries)
        (label: formatDayMonth(key), value: _round(averageOf(value))),
    ];

    final first = {for (final score in oldestFirst.first.scores) score.label: score.value};
    const tones = [Tone.green, Tone.blue, Tone.yellow, Tone.red];
    return Growth._(
      weeks: weeks.skip(weeks.length > _maxWeeks ? weeks.length - _maxWeeks : 0).toList(),
      aspects: [
        for (final score in oldestFirst.last.scores)
          () {
            final start = first[score.label] ?? score.value;
            return (
              label: score.label,
              start: start,
              now: score.value,
              tone: score.value > start
                  ? Tone.green
                  : score.value < start
                  ? Tone.red
                  : Tone.blue,
            );
          }(),
      ],
      milestones: [
        for (final (i, report)
            in oldestFirst.reversed.where((r) => r.achievement != null).take(4).indexed)
          (
            date: formatShortDate(report.date),
            title: report.achievement!,
            text: 'Sesi ke-${report.number} bersama ${withoutTitle(report.teacher)}',
            tone: tones[i],
          ),
      ],
    );
  }

  static const _maxWeeks = 6;

  /// Skor rata-rata per minggu, terlama lebih dulu.
  final List<WeeklyScore> weeks;

  /// Sesi pertama dibanding sesi terbaru.
  final List<AspectGrowth> aspects;

  /// Pencapaian yang dicatat teacher, terbaru lebih dulu.
  final List<Milestone> milestones;

  /// Kenaikan dari minggu pertama ke minggu terakhir, dalam persen.
  int get percent {
    final first = weeks.first.value;
    return first == 0 ? 0 : ((weeks.last.value - first) / first * 100).round();
  }

  static double _round(double value) => (value * 10).round() / 10;
}

double averageOf(Iterable<double> values) =>
    values.isEmpty ? 0 : values.reduce((a, b) => a + b) / values.length;
