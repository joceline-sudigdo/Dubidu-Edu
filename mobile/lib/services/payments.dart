import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/payment.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'session.dart';

/// Tagihan, dan petunjuk transfernya selama belum dibayar.
typedef Bill = ({Payment payment, TransferGuide? guide});

final billProvider = AsyncNotifierProvider.autoDispose.family<BillNotifier, Bill, String>(
  BillNotifier.new,
  retry: (_, _) => null,
);

class BillNotifier extends AsyncNotifier<Bill> {
  BillNotifier(this.id);

  final String id;

  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<Bill> build() async {
    ref.watch(apiProvider);
    final payment = await _load();
    if (payment.status != PaymentStatus.pending) return (payment: payment, guide: null);
    try {
      final data = await _api.post('/payments/$id/checkout', const {}) as Map<String, dynamic>;
      switch (data['mode']) {
        case 'manual':
          return (payment: payment, guide: TransferGuide.fromJson(data));
        case 'mock':
          // server demo: tagihan langsung lunas
          await _api.post('/payments/$id/pay', const {});
          return (payment: await _load(), guide: null);
      }
    } on ApiException catch (error) {
      // baru saja lunas atau lewat batas waktu
      if (error.status != 409 && error.status != 410) rethrow;
      return (payment: await _load(), guide: null);
    }
    throw const ApiException(501, 'Cara pembayaran ini belum tersedia di aplikasi.');
  }

  Future<Payment> _load() async =>
      Payment.fromJson(await _api.get('/payments/$id') as Map<String, dynamic>);

  /// Kirim bukti transfer untuk diperiksa admin.
  Future<void> submitProof(XFile proof, {required String methodId, required String sender}) async {
    final link = ref.keepAlive(); // tetap terkirim walau halamannya ditutup
    try {
      await _submitProof(proof, methodId, sender);
    } finally {
      link.close();
    }
  }

  Future<void> _submitProof(XFile proof, String methodId, String sender) async {
    final url = await _api.upload(proof, 'bukti-bayar');
    try {
      await _api.post('/payments/$id/proof', {
        'methodId': methodId,
        'proofUrl': url,
        'senderName': sender,
      });
    } on ApiException catch (error) {
      if (error.status == 409 || error.status == 410) ref.invalidateSelf();
      rethrow;
    }
    ref.invalidateSelf();
    await future;
  }
}

/// Riwayat transaksi akun yang sedang masuk, terbaru lebih dulu.
final transactionsProvider = FutureProvider.autoDispose<List<Transaction>>(retry: (_, _) => null, (
  ref,
) async {
  ref.watch(sessionProvider.select((session) => session?.id));
  final rows = await ref.watch(apiProvider).get('/payments/history') as List;
  return [for (final row in rows) Transaction.fromJson(row as Map<String, dynamic>)];
});
