import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plus.dart';
import 'api_client.dart';
import 'session.dart';

final plusProvider = AsyncNotifierProvider.autoDispose<PlusNotifier, PlusOffer>(
  PlusNotifier.new,
  retry: (_, _) => null,
);

class PlusNotifier extends AsyncNotifier<PlusOffer> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<PlusOffer> build() async {
    final api = ref.watch(apiProvider);
    final role = ref.watch(sessionProvider.select((session) => session?.role));
    final [subscription, content] = await Future.wait<dynamic>([
      api.get('/subscription'),
      api.get('/content/plans'),
    ]);
    return PlusOffer(
      plans: [
        for (final plan in content['value'] as List)
          if (plan['role'] == role?.name) ?PlusPlan.fromJson(plan as Map<String, dynamic>),
      ],
      current: PlusPeriod.values.where((period) => period.code == subscription['plan']).firstOrNull,
      until: subscription['until'] as String?,
    );
  }

  /// Buat tagihan langganan dan kembalikan id-nya. Tagihan yang belum dibayar dipakai lagi.
  Future<String> subscribe(PlusPeriod period) async {
    final data = await _api.post('/subscription', {'plan': period.code});
    return data['payment']['id'] as String;
  }

  /// Berhenti saat ini juga; hanya diizinkan server untuk akun demo.
  Future<void> stopNow() async {
    await _api.delete('/subscription');
    ref.invalidateSelf();
  }
}
