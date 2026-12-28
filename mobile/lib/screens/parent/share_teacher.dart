import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/skill.dart';
import '../../models/teacher.dart';
import '../../utils/format.dart';

/// Bagikan profil teacher lewat menu bagikan bawaan HP.
Future<void> shareTeacher(Teacher teacher) {
  final path = '/profil-teacher/${teacher.id}';
  // web: alamat situsnya; HP: tautan yang membuka aplikasi
  final link = kIsWeb ? '${Uri.base.origin}$path' : 'dubidu://$path';
  return SharePlus.instance.share(
    ShareParams(
      text:
          'Hai! 💙 Aku menemukan shadow teacher yang mungkin cocok untuk si kecil: '
          '${withoutTitle(teacher.name)}, berpengalaman di '
          '${joinSkills(teacher.rankedSkills.take(2))}.\n\n'
          'Yuk lihat profil lengkapnya di aplikasi DUBIDU:\n$link\n\n'
          'DUBIDU, teman perjalanan setiap anak menuju kemandirian.',
    ),
  );
}
