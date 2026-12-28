import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/consultation.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'session.dart';

/// Psikolog mitra, rating tertinggi lebih dulu.
final psychologistsProvider = FutureProvider.autoDispose<List<Psychologist>>(
  retry: (_, _) => null,
  (ref) async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final rows = await ref.watch(apiProvider).get('/psychologists') as List;
    return [for (final row in rows) Psychologist.fromJson(row as Map<String, dynamic>)];
  },
);

typedef Booking = ({
  Psychologist psychologist,
  ConsultationPrice price,
  List<ConsultationDay> days,
});

/// Jadwal seminggu ke depan dan harga untuk akun ini.
final bookingProvider = FutureProvider.autoDispose.family<Booking, String>(retry: (_, _) => null, (
  ref,
  id,
) async {
  final api = ref.watch(apiProvider);
  final [psychologist, days, quote] = await Future.wait<dynamic>([
    api.get('/psychologists/$id'),
    api.get('/psychologists/$id/availability'),
    api.post('/consultations/quote', {'psychologistId': id}, retry: true),
  ]);
  return (
    psychologist: Psychologist.fromJson(psychologist as Map<String, dynamic>),
    price: (
      base: quote['basePrice'] as int,
      percent: quote['percent'] as int,
      total: quote['finalPrice'] as int,
    ),
    days: [for (final day in days as List) ConsultationDay.fromJson(day as Map<String, dynamic>)],
  );
});

final consultationActionsProvider = Provider(ConsultationActions.new);

class ConsultationActions {
  const ConsultationActions(this._ref);

  final Ref _ref;

  /// Pesan satu jam sesi dan kembalikan id tagihannya. Jamnya ditahan 1 jam menunggu dibayar.
  Future<String> book({
    required String psychologistId,
    required String slotId,
    required ConsultationType type,
    required String? childId,
    required String note,
  }) async {
    try {
      final data = await _ref.read(apiProvider).post('/consultations', {
        'psychologistId': psychologistId,
        'slotId': slotId,
        'type': type.code,
        'childId': ?childId,
        if (note.isNotEmpty) 'complaint': note,
      });
      return data['payment']['id'] as String;
    } finally {
      // jam ini sudah terpakai, oleh kita atau orang lain
      _ref.invalidate(bookingProvider(psychologistId));
    }
  }
}

/// Laporan observasi semua anak, terbaru lebih dulu.
final observationsProvider = FutureProvider.autoDispose<List<Observation>>(retry: (_, _) => null, (
  ref,
) async {
  ref.watch(sessionProvider.select((session) => session?.id));
  final rows = await ref.watch(apiProvider).get('/consultations?status=COMPLETED') as List;
  return [for (final row in rows) ?Observation.fromConsultation(row as Map<String, dynamic>)];
});

final observationProvider = FutureProvider.autoDispose.family<Observation, String>(
  retry: (_, _) => null,
  (ref, id) async =>
      Observation.fromConsultation(
        await ref.watch(apiProvider).get('/consultations/$id') as Map<String, dynamic>,
      ) ??
      (throw const ApiException(404, 'Laporan belum tersedia. Psikolog menulisnya setelah sesi.')),
);
