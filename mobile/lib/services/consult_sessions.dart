import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/consult_session.dart';
import '../models/teacher_home.dart';
import 'api_client.dart';
import 'chat.dart';
import 'session.dart';

/// Sesi yang dipesan ke psikolog yang sedang masuk, terbaru lebih dulu.
final consultSessionsProvider =
    AsyncNotifierProvider<ConsultSessionsNotifier, List<ConsultSession>>(
      ConsultSessionsNotifier.new,
      retry: (_, _) => null,
    );

class ConsultSessionsNotifier extends AsyncNotifier<List<ConsultSession>> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<List<ConsultSession>> build() async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final rows = await _api.get('/consultations') as List;
    return [
      for (final row in rows)
        // yang belum dibayar atau dibatalkan tidak perlu disiapkan psikolog
        if (const {'CONFIRMED', 'COMPLETED'}.contains(row['status']))
          ConsultSession.fromJson(row as Map<String, dynamic>),
    ];
  }

  /// Kirim hasil observasi; orang tua langsung mendapat notifikasi dan laporannya.
  Future<void> sendResult(
    ConsultSession session, {
    required String observation,
    required Iterable<String> recommendations,
  }) async {
    await _api.patch('/consultations/${session.id}/result', {
      'observation': observation,
      'recommendation': recommendations.join(', '),
    });
    ref.invalidateSelf();
    // sudah tersimpan; gagal muat ulang atau menyalin ke chat tak apa
    await Future.wait([
      future.then((_) {}, onError: (_) {}),
      _copyToChat(session, observation, recommendations).onError((_, _) {}),
    ]);
  }

  /// Ringkasannya ikut masuk ke percakapan supaya orang tua bisa langsung bertanya.
  Future<void> _copyToChat(
    ConsultSession session,
    String observation,
    Iterable<String> recommendations,
  ) async {
    final threads = await ref.read(chatThreadsProvider.future);
    final thread = threads
        .where((thread) => thread.withPsychologist && thread.partnerId == session.parentId)
        .firstOrNull;
    if (thread == null) return;
    await ref
        .read(chatThreadsProvider.notifier)
        .sendText(
          thread.id,
          'Hasil observasi ${session.childName}:\n$observation\n\n'
          'Rekomendasi: ${recommendations.join(', ')}',
        );
  }
}

/// Sesi yang ditandai selesai sebelum waktunya habis, supaya laporannya bisa langsung ditulis.
final finishedSessionsProvider = NotifierProvider<FinishedSessions, Set<String>>(
  FinishedSessions.new,
);

class FinishedSessions extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionProvider.select((session) => session?.id));
    return const {};
  }

  void add(String id) => state = {...state, id};
}

final consultChildProvider = FutureProvider.autoDispose.family<ConsultChild, String>(
  retry: (_, _) => null,
  (ref, id) async => ConsultChild.fromJson(await ref.watch(apiProvider).get('/children/$id')),
);

/// Sesi orang tua yang sudah dibayar dan belum lewat, paling dekat lebih dulu.
final upcomingConsultsProvider = FutureProvider.autoDispose<List<ConsultSession>>(
  retry: (_, _) => null,
  (ref) async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final rows = await ref.watch(apiProvider).get('/consultations?status=CONFIRMED') as List;
    final now = clock.now();
    return [for (final row in rows) ConsultSession.fromJson(row as Map<String, dynamic>)]
        .where((session) => now.isBefore(session.closesAt))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  },
);

final consultRoomProvider = Provider(ConsultRoom.new);

class ConsultRoom {
  const ConsultRoom(this._ref);

  final Ref _ref;

  /// Alamat ruang panggilan pribadi untuk akun ini.
  Future<Uri> open(String sessionId) async {
    final data = await _ref.read(apiProvider).get('/consultations/$sessionId/join');
    return Uri.parse(data['url'] as String);
  }
}

/// Konsultasi di bulan (WIB) yang sama dengan [now].
int sessionsInMonth(List<ConsultSession> sessions, DateTime now) {
  final today = todayWib(now);
  return sessions
      .where((s) => s.startWib.year == today.year && s.startWib.month == today.month)
      .length;
}
