import 'child.dart';
import 'skill.dart';

typedef TeacherReview = ({String name, String? avatarUrl, int rating, String? text});

/// Shadow teacher yang dilihat orang tua.
class Teacher {
  const Teacher({
    required this.id,
    required this.name,
    required this.city,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.experience,
    required this.responseRate,
    required this.sessions,
    required this.about,
    required this.skills,
    this.avatarUrl,
    this.reasons = const [],
    this.caution,
  });

  /// Dari daftar pencocokan (`GET /matching/teachers`).
  factory Teacher.fromMatch(Map<String, dynamic> json) => Teacher(
    id: json['id'] as String,
    name: json['name'] as String,
    city: json['city'] as String? ?? '-',
    price: json['price'] as int,
    rating: (json['rating'] as num).toDouble(),
    reviews: json['reviews'] as int,
    experience: json['experience'] as int,
    // belum pernah menerima chat = 0%
    responseRate: json['responseRate'] as int? ?? 0,
    sessions: json['sessions'] as int,
    about: json['about'] as String? ?? '',
    skills: Skill.levelsFromJson(json['skills']),
    avatarUrl: json['avatarUrl'] as String?,
    reasons: (json['reasons'] as List? ?? const []).cast(),
    caution: json['caution'] as String?,
  );

  /// Dari profil publik (`GET /teachers/:id`), yang tidak memuat tingkat respons.
  factory Teacher.fromProfile(Map<String, dynamic> json) => Teacher(
    id: json['id'] as String,
    name: json['fullName'] as String,
    city: (json['area'] as String? ?? '-').split(',').last.trim(),
    price: json['pricePerSession'] as int,
    rating: (json['rating'] as num).toDouble(),
    reviews: json['reviewCount'] as int,
    experience: json['experienceYears'] as int? ?? 0,
    responseRate: null,
    sessions: json['sessionsDone'] as int,
    about: json['about'] as String? ?? '',
    skills: Skill.levelsFromJson(json['skills']),
    avatarUrl: json['avatarUrl'] as String?,
  );

  final String id;

  /// Dengan gelar.
  final String name;
  final String city;

  /// Per jam.
  final int price;
  final double rating;
  final int reviews;
  final int experience;

  /// Persen; `null` = tidak diketahui.
  final int? responseRate;
  final int sessions;
  final String about;

  /// 0–100, selalu lengkap untuk semua [Skill].
  final Map<Skill, int> skills;
  final String? avatarUrl;

  /// Kenapa cocok untuk anak yang sedang dicarikan.
  final List<String> reasons;
  final String? caution;

  /// Satu angka di belakang koma, misalnya "4.8".
  String get ratingText => rating.toStringAsFixed(1);

  /// Keahlian dari yang paling kuat.
  List<Skill> get rankedSkills =>
      [...Skill.values]..sort((a, b) => skills[b]!.compareTo(skills[a]!));

  Teacher withReasons(List<String> reasons) => Teacher(
    id: id,
    name: name,
    city: city,
    price: price,
    rating: rating,
    reviews: reviews,
    experience: experience,
    responseRate: responseRate,
    sessions: sessions,
    about: about,
    skills: skills,
    avatarUrl: avatarUrl,
    reasons: reasons,
    caution: caution,
  );
}

/// Perkiraan kecocokan 0–99, dipakai kalau skor dari server belum ada.
int estimateMatch(Teacher teacher, Child child) {
  final need =
      child.needs.map((skill) => teacher.skills[skill]!).reduce((a, b) => a + b) /
      child.needs.length;
  final location = teacher.city == child.city ? 100 : 60;
  final score = need * 0.75 + teacher.rating / 5 * 100 * 0.15 + location * 0.1;
  return score.round().clamp(0, 99);
}
