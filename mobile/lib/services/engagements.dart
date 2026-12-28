import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/engagement.dart';
import 'api_client.dart';
import 'fish_log.dart';
import 'session.dart';

/// Semua pendampingan akun yang sedang masuk, terbaru lebih dulu.
final engagementsProvider = FutureProvider<List<Engagement>>(retry: (_, _) => null, (ref) async {
  if (ref.watch(sessionProvider.select((session) => session?.id)) == null) return const [];
  final rows = await ref.watch(apiProvider).get('/engagements') as List;
  return [for (final row in rows) Engagement.fromJson(row as Map<String, dynamic>)];
});

/// Foto teacher berdasarkan namanya; report card hanya memuat nama.
final teacherAvatarProvider = Provider.family<String?, String>(
  (ref, name) => ref
      .watch(engagementsProvider)
      .value
      ?.where((engagement) => engagement.teacherName == name)
      .firstOrNull
      ?.teacherAvatarUrl,
);

/// Riwayat pengajuan, terbaru lebih dulu.
final applicationsProvider = FutureProvider<List<Application>>(retry: (_, _) => null, (ref) async {
  if (ref.watch(sessionProvider.select((session) => session?.id)) == null) return const [];
  final rows = await ref.watch(apiProvider).get('/applications') as List;
  return [for (final row in rows) Application.fromJson(row as Map<String, dynamic>)];
});

const _platformFee = 0.1;
const _plusPlatformFee = 0.05;

final contractProvider = FutureProvider.autoDispose.family<Contract, String>(
  retry: (_, _) => null,
  (ref, id) async {
    final api = ref.watch(apiProvider);
    final teacher = ref.watch(sessionProvider.select((s) => s?.role)) == UserRole.teacher;
    final [contract, me] = await Future.wait<dynamic>([
      api.get('/engagements/$id'),
      // potongan platform lebih kecil untuk teacher yang berlangganan Plus
      if (teacher) api.get('/auth/me') else Future.value(),
    ]);
    return Contract.fromJson(
      contract as Map<String, dynamic>,
      platformFee: me?['plan'] == null ? _platformFee : _plusPlatformFee,
    );
  },
);

final engagementActionsProvider = Provider((ref) => EngagementActions(ref));

class EngagementActions {
  const EngagementActions(this._ref);

  static const _maxExtension = 48;
  static const _reviewMission = 'm-review';

  final Ref _ref;

  ApiClient get _api => _ref.read(apiProvider);

  /// Jumlah sesi yang diajukan: sepanjang kontrak sekarang.
  int extensionSessions(Engagement engagement) => engagement.total.clamp(1, _maxExtension);

  Future<void> requestExtension(Engagement engagement) => _api.post(
    '/engagements/${engagement.id}/extension-request',
    {'sessions': extensionSessions(engagement)},
  );

  /// Kirim ulasan untuk teacher; ulasan sebelumnya diganti.
  Future<void> review(String teacherId, {required int rating, required String comment}) =>
      _api.post('/reviews', {
        'targetUserId': teacherId,
        'rating': rating,
        if (comment.isNotEmpty) 'comment': comment,
      });

  /// Hadiah ikan karena memberi ulasan, sekali sehari. `null` kalau hari ini sudah didapat.
  Future<int?> claimReviewReward() async {
    try {
      final data = await _api.post('/missions/$_reviewMission/claim', const {});
      final reward = data['mission']['reward'] as int;
      _ref.read(fishLogProvider.notifier).add('Beri ulasan teacher', reward);
      return reward;
    } on Exception {
      return null; // ulasannya sendiri sudah terkirim
    }
  }
}
