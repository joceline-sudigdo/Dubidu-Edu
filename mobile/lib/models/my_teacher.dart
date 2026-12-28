import 'engagement.dart';
import 'skill.dart';
import 'teacher.dart';
import 'tone.dart';

/// Profil shadow teacher milik sendiri.
class MyTeacher {
  /// [me] dari `/auth/me`, [profile] dari profil publiknya.
  MyTeacher.fromJson(Map<String, dynamic> me, Map<String, dynamic> profile)
    : name = profile['fullName'] as String,
      headline = _text(profile['specialty']) ?? 'Shadow Teacher',
      verified = profile['verified'] as bool,
      city = (me['user']['domicile'] as String? ?? '').split(',').last.trim(),
      about = _text(profile['about']) ?? '',
      rating = (profile['rating'] as num).toDouble(),
      reviewCount = profile['reviewCount'] as int,
      sessionsDone = me['stats']['sessionsDone'] as int,
      joined = DateTime.parse(me['stats']['joined'] as String).toLocal(),
      responseRate = me['stats']['responseRate'] as int?,
      price = profile['pricePerSession'] as int,
      availability = _text(profile['availability']),
      specializations = [
        for (final item in profile['specializations'] as List)
          (label: item['label'] as String, tone: Tone.fromJson(item['tone'])),
      ],
      skills = Skill.levelsFromJson(profile['skills']),
      reviews = [
        for (final review in profile['reviews'] as List)
          (
            name: review['name'] as String,
            avatarUrl: review['avatarUrl'] as String?,
            rating: review['rating'] as int,
            text: _text(review['quote']),
          ),
      ];

  /// Dengan gelar.
  final String name;

  /// "Spesialis ADHD & Speech Delay"
  final String headline;
  final bool verified;
  final String city;
  final String about;
  final double rating;
  final int reviewCount;
  final int sessionsDone;
  final DateTime joined;

  /// Persen chat yang dibalas; `null` = belum pernah menerima chat.
  final int? responseRate;

  /// Per jam.
  final int price;
  final String? availability;
  final List<Tag> specializations;

  /// 0–100, selalu lengkap untuk semua [Skill].
  final Map<Skill, int> skills;

  /// Terbaru lebih dulu, paling banyak 10.
  final List<TeacherReview> reviews;

  /// "4.9"
  String get ratingText => rating.toStringAsFixed(1);

  static String? _text(Object? json) => json is String && json.trim().isNotEmpty ? json : null;
}
