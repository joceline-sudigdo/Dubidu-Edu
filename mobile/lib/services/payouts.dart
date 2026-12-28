import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/payout.dart';
import 'api_client.dart';
import 'payments.dart';
import 'session.dart';

/// Saldo dan rekening tujuan teacher atau psikolog.
final payoutBalanceProvider = FutureProvider.autoDispose<PayoutBalance>(retry: (_, _) => null, (
  ref,
) async {
  ref.watch(sessionProvider.select((session) => session?.id));
  return PayoutBalance.fromJson(await ref.watch(apiProvider).get('/payouts/balance'));
});

/// Riwayat pencairan, terbaru lebih dulu.
final payoutsProvider = FutureProvider.autoDispose<List<Payout>>(retry: (_, _) => null, (
  ref,
) async {
  ref.watch(sessionProvider.select((session) => session?.id));
  final rows = await ref.watch(apiProvider).get('/payouts') as List;
  return [for (final row in rows) Payout.fromJson(row as Map<String, dynamic>)];
});

final payoutActionsProvider = Provider(PayoutActions.new);

class PayoutActions {
  const PayoutActions(this._ref);

  final Ref _ref;

  ApiClient get _api => _ref.read(apiProvider);

  /// Rekening sebelumnya diganti.
  Future<void> saveAccount({
    required String bank,
    required String number,
    required String owner,
  }) async {
    await _api.put('/payouts/account', {
      'bankName': bank,
      'accountNumber': number.replaceAll(RegExp(r'\D'), ''),
      'accountName': owner,
    });
    _ref.invalidate(payoutBalanceProvider);
  }

  /// Ajukan pencairan; admin yang mentransfernya.
  Future<void> withdraw(int amount) async {
    await _api.post('/payouts', {'amount': amount});
    _ref
      ..invalidate(payoutBalanceProvider)
      ..invalidate(payoutsProvider)
      ..invalidate(transactionsProvider);
  }
}
