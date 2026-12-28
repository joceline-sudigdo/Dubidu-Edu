import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/rewards.dart';
import 'api_client.dart';
import 'fish_log.dart';
import 'parent_home.dart';
import 'session.dart';
import 'teacher_home.dart';

final rewardsProvider = AsyncNotifierProvider.autoDispose<RewardsNotifier, RewardsBoard>(
  RewardsNotifier.new,
  retry: (_, _) => null,
);

class RewardsNotifier extends AsyncNotifier<RewardsBoard> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<RewardsBoard> build() async {
    final api = ref.watch(apiProvider);
    ref.watch(sessionProvider.select((session) => session?.id));
    final [board, vouchers] = await Future.wait<dynamic>([
      api.get('/rewards'),
      api.get('/rewards/redemptions'),
    ]);
    return RewardsBoard.fromJson(board as Map<String, dynamic>, vouchers as List);
  }

  /// Klaim ikan dari misi, sekali sehari. Mengembalikan jumlah yang didapat.
  Future<int> claim(Mission mission) => _keepAlive(() async {
    final data = await _api.post('/missions/${mission.id}/claim', const {});
    final reward = data['mission']['reward'] as int;
    ref.read(fishLogProvider.notifier).add(mission.title, reward);
    await _refresh(data['points'] as int);
    return reward;
  });

  /// Tukar ikan dengan hadiah. Mengembalikan kode vouchernya.
  Future<String> redeem(Reward reward) => _keepAlive(() async {
    final data = await _api.post('/rewards/${reward.id}/redeem', const {});
    await _refresh(data['points'] as int);
    return data['redemption']['code'] as String;
  });

  /// Tetap selesai walau halamannya sudah ditutup.
  Future<T> _keepAlive<T>(Future<T> Function() action) async {
    final link = ref.keepAlive();
    try {
      return await action();
    } finally {
      link.close();
    }
  }

  Future<void> _refresh(int points) async {
    switch (ref.read(sessionProvider)?.role) {
      case UserRole.parent:
        ref.read(parentHomeProvider.notifier).setPoints(points);
      case UserRole.teacher:
        ref.read(teacherHomeProvider.notifier).setPoints(points);
      case UserRole.psychologist || null:
    }
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // ikannya sudah berubah di server; halaman menampilkan data sebelumnya
    }
  }
}
