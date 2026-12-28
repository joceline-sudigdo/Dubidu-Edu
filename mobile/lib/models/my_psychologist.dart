/// Profil psikolog milik sendiri.
class MyPsychologist {
  /// Dari `/auth/me`.
  factory MyPsychologist.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final name = user['fullName'] as String;
    final profile = json['psychologistProfile'] as Map<String, dynamic>? ?? const {};
    final tags = (profile['tags'] as List?)?.cast<String>() ?? const <String>[];
    return MyPsychologist._(
      profileId: profile['id'] as String?,
      name: name,
      nickname: _text(user['nickname']) ?? name.split(RegExp('[ ,]')).first,
      title: _text(profile['title']) ?? 'Psikolog',
      about: _text(profile['about']) ?? '',
      place: _text(profile['place']),
      experienceYears: profile['experienceYears'] as int? ?? 0,
      rating: (profile['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: profile['reviewCount'] as int? ?? 0,
      price: profile['basePrice'] as int? ?? 0,
      minutes: profile['durationMinutes'] as int? ?? 45,
      specializations: tags.isNotEmpty
          ? tags
          : (profile['categories'] as List?)?.cast<String>() ?? const [],
    );
  }

  const MyPsychologist._({
    required this.profileId,
    required this.name,
    required this.nickname,
    required this.title,
    required this.about,
    required this.place,
    required this.experienceYears,
    required this.rating,
    required this.reviewCount,
    required this.price,
    required this.minutes,
    required this.specializations,
  });

  /// Id di daftar psikolog, dipakai untuk jadwal praktik.
  final String? profileId;

  /// Dengan gelar.
  final String name;
  final String nickname;
  final String title;
  final String about;
  final String? place;
  final int experienceYears;
  final double rating;
  final int reviewCount;

  /// Per sesi.
  final int price;

  /// Lama satu sesi.
  final int minutes;
  final List<String> specializations;

  static String? _text(Object? json) =>
      json is String && json.trim().isNotEmpty ? json.trim() : null;
}
