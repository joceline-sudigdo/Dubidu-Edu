import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/my_teacher.dart';
import '../models/skill.dart';
import 'api_client.dart';
import 'session.dart';

/// Profil shadow teacher yang sedang masuk.
final myTeacherProvider = AsyncNotifierProvider.autoDispose<MyTeacherNotifier, MyTeacher>(
  MyTeacherNotifier.new,
  retry: (_, _) => null,
);

class MyTeacherNotifier extends AsyncNotifier<MyTeacher> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<MyTeacher> build() async {
    final id = ref.watch(sessionProvider.select((session) => session?.id));
    final [me, profile] = await Future.wait<dynamic>([
      _api.get('/auth/me'),
      _api.get('/teachers/$id'),
    ]);
    return MyTeacher.fromJson(me as Map<String, dynamic>, profile as Map<String, dynamic>);
  }

  Future<void> saveHeadline(String value) => _save({'headline': value});

  Future<void> saveAbout(String value) => _save({'about': value});

  Future<void> savePrice(int value) => _save({'pricePerSession': value});

  Future<void> saveAvailability(String value) => _save({'availability': value});

  Future<void> saveSpecializations(Iterable<String> labels) =>
      _save({'specializations': labels.toList()});

  Future<void> saveSkills(Map<Skill, int> levels) => _save({
    'skills': {for (final MapEntry(:key, :value) in levels.entries) key.name: value},
  });

  Future<void> _save(Map<String, Object> change) async {
    final link = ref.keepAlive(); // tetap tersimpan walau halamannya ditutup
    try {
      await _api.patch('/teachers/me', change);
      ref.invalidateSelf();
      await future.then((_) {}, onError: (_) {}); // sudah tersimpan; gagal muat ulang tak apa
    } finally {
      link.close();
    }
  }
}
