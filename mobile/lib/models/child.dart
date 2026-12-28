import 'registration.dart';
import 'skill.dart';

/// Profil anak milik orang tua.
class Child {
  Child.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      fullName = json['fullName'] as String,
      grade = _text(json['grade'], '-'),
      condition = _text(json['condition'], 'Belum diketahui'),
      city = _text(json['city'], '-'),
      gender = json['gender'] == 'MALE' ? Gender.male : Gender.female,
      needs = switch (Skill.listFromJson(json['skills'])) {
        [] => const [Skill.communication],
        final skills => skills,
      };

  final String id;

  /// Nama panggilan.
  final String name;
  final String fullName;
  final String grade;
  final String condition;
  final String city;
  final Gender gender;

  /// Bidang yang dibutuhkan, tidak pernah kosong.
  final List<Skill> needs;

  static String _text(Object? value, String fallback) =>
      value is String && value.isNotEmpty ? value : fallback;
}
