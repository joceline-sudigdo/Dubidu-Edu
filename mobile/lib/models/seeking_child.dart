import 'engagement.dart';
import 'registration.dart';
import 'skill.dart';

/// Kebutuhan pendampingan yang sudah ditulis keluarga.
typedef CareRequest = ({
  String area,
  int timesPerWeek,
  String timeOfDay,
  String days,
  String hours,
  int minutes,
  String system,
  String goal,
  String note,
  double parentRating,
  int parentReviews,

  /// Per sesi.
  int budget,
});

/// Anak yang mencari pendamping, dilihat shadow teacher. Namanya hanya inisial sampai
/// pengajuannya diterima.
class SeekingChild {
  const SeekingChild({
    required this.id,
    required this.initials,
    required this.gender,
    required this.needs,
    this.age,
    this.grade,
    this.city,
    this.distanceKm,
    this.parent,
    this.needLabels = const [],
    this.requestId,
    this.request,
  });

  /// Dari daftar pencocokan (`GET /matching/children`).
  factory SeekingChild.fromMatch(Map<String, dynamic> json) => SeekingChild(
    id: json['id'] as String,
    initials: json['initials'] as String,
    gender: json['gender'] == 'MALE' ? Gender.male : Gender.female,
    needs: Skill.listFromJson(json['needs']),
    age: json['age'] as int?,
    grade: _text(json['grade']),
    city: _text(json['city']),
    distanceKm: json['distanceKm'] as num?,
    parent: _text(json['parent']),
    needLabels: (json['needLabels'] as List? ?? const []).cast(),
    requestId: json['requestId'] as String?,
  );

  /// Dari pengajuan, untuk anak yang tidak ada di daftar pencocokan.
  factory SeekingChild.fromApplication(Application application) => SeekingChild(
    id: application.childId,
    initials: application.childName,
    gender: application.childGender,
    needs: const [],
    age: application.childAge,
    grade: application.childGrade,
    needLabels: application.childNeeds,
    requestId: application.awaitsTeacher ? application.id : null,
  );

  final String id;
  final String initials;
  final Gender gender;

  /// Bidang yang dibutuhkan.
  final List<Skill> needs;
  final int? age;
  final String? grade;
  final String? city;
  final num? distanceKm;

  /// Nama panggilan orang tuanya.
  final String? parent;

  /// Kebutuhan seperti yang dipilih keluarga.
  final List<String> needLabels;

  /// Pengajuan dari orang tua yang menunggu jawaban.
  final String? requestId;

  /// `null` = keluarga belum menuliskannya; jadwal dan biaya dibahas lewat chat.
  final CareRequest? request;

  /// Setelah permintaan orang tuanya dijawab.
  SeekingChild answered() => SeekingChild(
    id: id,
    initials: initials,
    gender: gender,
    needs: needs,
    age: age,
    grade: grade,
    city: city,
    distanceKm: distanceKm,
    parent: parent,
    needLabels: needLabels,
    request: request,
  );

  /// "KAS (orang tua Lestari)"
  String get withParent => parent == null ? initials : '$initials (orang tua $parent)';

  /// "KAS · 7 tahun"
  String get title => age == null ? initials : '$initials · $age tahun';

  List<String> get tags => needs.isEmpty ? needLabels : [for (final need in needs) need.label];

  static String? _text(Object? json) => json is String && json.trim().isNotEmpty ? json : null;
}

/// Perkiraan kecocokan 0–99 dari keahlian teacher, dipakai kalau skor dari server belum ada.
int estimateChildMatch(SeekingChild child, Map<Skill, int> skills, String city) {
  if (child.needs.isEmpty) return 0;
  final skill =
      child.needs.map((need) => skills[need] ?? 0).reduce((a, b) => a + b) / child.needs.length;
  final location = child.city == city
      ? 100
      : (child.distanceKm ?? 100) < 30
      ? 75
      : 45;
  final rating = (child.request?.parentRating ?? 5) / 5 * 100;
  return (skill * 0.7 + location * 0.2 + rating * 0.1).round().clamp(0, 99);
}
