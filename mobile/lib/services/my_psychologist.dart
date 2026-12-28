import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/consultation.dart';
import '../models/my_psychologist.dart';
import '../models/teacher_home.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'session.dart';

/// Profil psikolog yang sedang masuk.
final myPsychologistProvider = AsyncNotifierProvider<MyPsychologistNotifier, MyPsychologist>(
  MyPsychologistNotifier.new,
  retry: (_, _) => null,
);

class MyPsychologistNotifier extends AsyncNotifier<MyPsychologist> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<MyPsychologist> build() async {
    ref.watch(sessionProvider.select((session) => session?.id));
    return MyPsychologist.fromJson(await _api.get('/auth/me') as Map<String, dynamic>);
  }

  Future<void> saveAbout(String value) => _save({'about': value});

  Future<void> saveSpecializations(List<String> values) => _save({'tags': values});

  Future<void> _save(Map<String, Object> change) async {
    await _api.patch('/psychologists/me', change);
    ref.invalidateSelf();
    await future.then((_) {}, onError: (_) {}); // sudah tersimpan; gagal muat ulang tak apa
  }
}

/// Berapa hari ke depan jam praktik bisa dibuka, mulai besok.
const practiceDays = 14;

/// Jam praktik psikolog sendiri per tanggal ("2026-12-28").
final practiceHoursProvider =
    AsyncNotifierProvider.autoDispose<PracticeHours, Map<String, List<ConsultationSlot>>>(
      PracticeHours.new,
      retry: (_, _) => null,
    );

class PracticeHours extends AsyncNotifier<Map<String, List<ConsultationSlot>>> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<Map<String, List<ConsultationSlot>>> build() async {
    final id = await ref.watch(myPsychologistProvider.selectAsync((me) => me.profileId));
    if (id == null) {
      throw const ApiException(404, 'Profil psikologmu belum lengkap. Hubungi Pusat Bantuan.');
    }
    final rows = await _api.get('/psychologists/$id/availability?days=${practiceDays + 1}') as List;
    return {
      for (final row in rows)
        row['date'] as String: ConsultationDay.fromJson(row as Map<String, dynamic>).slots,
    };
  }

  /// Buka jam-jam [starts] ("2026-12-28T09:00:00+07:00") dan kembalikan jumlah yang baru dibuka.
  Future<int> open(Iterable<String> starts) => _change(() async {
    final data = await _api.post('/psychologists/me/slots', {'startAts': starts.toList()});
    return data['created'] as int;
  });

  Future<void> close(String slotId) =>
      _change(() => _api.delete('/psychologists/me/slots/$slotId'));

  Future<T> _change<T>(Future<T> Function() action) async {
    try {
      return await action();
    } finally {
      // juga saat gagal: jamnya mungkin baru dipesan orang tua
      ref.invalidateSelf();
      await future.then((_) {}, onError: (_) {});
    }
  }
}

/// Tanggal yang bisa dibuka jamnya, WIB.
List<DateTime> practiceDates() {
  final DateTime(:year, :month, :day) = todayWib(clock.now());
  return [for (var i = 1; i <= practiceDays; i++) DateTime(year, month, day + i)];
}
