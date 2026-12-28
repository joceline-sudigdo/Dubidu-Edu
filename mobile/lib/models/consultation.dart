import '../data/recommendations.dart';

/// Potongan harga konsultasi untuk pengguna Dubidu Plus, dalam persen.
const plusConsultationDiscount = 20;
const _maxDiscount = 50;

class Psychologist {
  Psychologist.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      avatarUrl = json['avatarUrl'] as String?,
      title = json['title'] as String,
      badge = json['badge'] as String?,
      rating = (json['rating'] as num).toDouble(),
      reviews = json['reviews'] as int,
      experience = json['experience'] as String,
      place = json['place'] as String?,
      tags = (json['tags'] as List).cast<String>(),
      categories = (json['categories'] as List).cast<String>(),
      basePrice = json['basePrice'] as int,
      discountPercent = json['discountPercent'] as int,
      duration = json['duration'] as int;

  final String id;
  final String name;
  final String? avatarUrl;
  final String title;
  final String? badge;
  final double rating;
  final int reviews;

  /// "8 tahun pengalaman"
  final String experience;
  final String? place;
  final List<String> tags;
  final List<String> categories;
  final int basePrice;
  final int discountPercent;

  /// Lama sesi dalam menit.
  final int duration;

  /// Dihitung sama seperti di server.
  ConsultationPrice price({required bool plus}) {
    final percent = (discountPercent + (plus ? plusConsultationDiscount : 0)).clamp(
      0,
      _maxDiscount,
    );
    return (
      base: basePrice,
      percent: percent,
      total: basePrice - (basePrice * percent / 100).round(),
    );
  }
}

typedef ConsultationPrice = ({int base, int percent, int total});

enum SlotStatus { open, last, full }

typedef ConsultationSlot = ({String id, String time, SlotStatus status});

enum DayStatus { open, few, full }

/// Jam praktik psikolog dalam satu hari.
class ConsultationDay {
  ConsultationDay.fromJson(Map<String, dynamic> json)
    : date = DateTime.parse(json['date'] as String),
      name = json['day'] as String,
      status = DayStatus.values.byName(json['status'] as String),
      slots = [
        for (final slot in json['times'] as List)
          (
            id: slot['slotId'] as String,
            time: slot['time'] as String,
            status: SlotStatus.values.byName(slot['status'] as String),
          ),
      ];

  final DateTime date;

  /// Nama hari singkat, misalnya "Sen".
  final String name;
  final DayStatus status;
  final List<ConsultationSlot> slots;
}

enum ConsultationType {
  video('VIDEO', 'Video Call', 'Paling Populer'),
  call('CALL', 'Panggilan', 'Suara Jernih'),
  chat('CHAT', 'Chat', 'Fleksibel');

  const ConsultationType(this.code, this.label, this.hint);

  final String code;
  final String label;
  final String hint;
}

/// Hasil konsultasi yang ditulis psikolog.
class Observation {
  const Observation._({
    required this.id,
    required this.psychologist,
    required this.psychologistTitle,
    required this.avatarUrl,
    required this.child,
    required this.date,
    required this.time,
    required this.minutes,
    required this.type,
    required this.complaint,
    required this.summary,
    required this.recommendations,
    required this.nextStep,
  });

  /// `null` kalau psikolog belum menulis hasilnya.
  static Observation? fromConsultation(Map<String, dynamic> json) {
    final result = json['result'];
    final summary = result?['observation'] as String?;
    if (summary == null) return null;
    return Observation._(
      id: json['id'] as String,
      psychologist: json['psychologist']['name'] as String,
      psychologistTitle: json['psychologist']['title'] as String,
      avatarUrl: json['psychologist']['avatarUrl'] as String?,
      child: json['child']?['name'] as String?,
      date: json['date'] as String,
      time: json['time'] as String,
      minutes: json['durationMin'] as int,
      type: ConsultationType.values.firstWhere((type) => type.code == json['type']),
      complaint: _text(json['complaint']),
      summary: summary,
      recommendations: [
        for (final part in (result['recommendation'] as String? ?? '').split(','))
          if (_text(part) case final title?) Recommendation.of(title),
      ],
      nextStep: _text(result['followUp']),
    );
  }

  static String? _text(Object? value) => switch (value) {
    final String text when text.trim().isNotEmpty && text.trim() != '-' => text.trim(),
    _ => null,
  };

  final String id;
  final String psychologist;
  final String psychologistTitle;
  final String? avatarUrl;
  final String? child;
  final String date;
  final String time;
  final int minutes;
  final ConsultationType type;

  /// Yang ditulis orang tua saat memesan.
  final String? complaint;
  final String summary;
  final List<Recommendation> recommendations;
  final String? nextStep;
}
