import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Gender {
  male('Laki-laki'),
  female('Perempuan');

  const Gender(this.label);

  final String label;
}

enum SchoolLevel {
  tk('TK'),
  sd('SD'),
  smp('SMP');

  const SchoolLevel(this.label);

  final String label;
}

/// Isian pendaftaran yang dikumpulkan dari beberapa layar, lalu dikirim di langkah terakhir.
/// Kosongkan dengan `ref.invalidate(registrationProvider)`.
final registrationProvider = Provider<Registration>((ref) => Registration());

class Registration {
  // akun
  String fullName = '';
  String contact = '';
  String password = '';

  /// Email/HP ternyata sudah terdaftar saat dikirim; ditampilkan di kolomnya pada layar daftar.
  String? contactError;

  // identitas
  XFile? ktp;
  String domicile = '';

  final child = ChildRegistration();
  final teacher = TeacherRegistration();

  bool get hasAccount => contact.isNotEmpty && password.isNotEmpty;
}

class ChildRegistration {
  String name = '';
  DateTime? birthDate;
  Gender? gender;
  SchoolLevel? schoolLevel;
  String domicile = '';
  Set<String> conditions = {};
  XFile? medicalRecord;

  /// Bentuk yang diterima server. Berkas rekam medis diunggah terpisah.
  Map<String, Object> toJson() => {
    'name': name.split(' ').first,
    'fullName': name,
    'birthDate': ?_isoDate(birthDate),
    'gender': ?gender?.name.toUpperCase(),
    'schoolLevel': ?schoolLevel?.label,
    if (domicile.isNotEmpty) 'domicile': domicile,
    'conditions': conditions.toList(),
  };
}

class TeacherRegistration {
  String? education;
  String institution = '';
  String major = '';
  XFile? diploma;
  XFile? certificate;
  TeachingExperience? experience;
  Set<String> specializations = {};
  XFile? cv;
  String bio = '';
}

enum TeachingExperience {
  underOne('< 1 tahun', 0),
  oneToThree('1-3 tahun', 1),
  threeToFive('3-5 tahun', 3),
  overFive('> 5 tahun', 5);

  const TeachingExperience(this.label, this.years);

  final String label;

  /// Batas bawah, dikirim ke server.
  final int years;
}

String? _isoDate(DateTime? date) => date == null
    ? null
    : '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
