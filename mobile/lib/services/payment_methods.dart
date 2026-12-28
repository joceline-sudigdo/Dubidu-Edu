import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'session.dart';

enum PaymentMethodType {
  gopay('GoPay', 'Nomor HP GoPay'),
  ovo('OVO', 'Nomor HP OVO'),
  card('Kartu Debit/Kredit', 'Nomor kartu');

  const PaymentMethodType(this.label, this.question);

  final String label;
  final String question;
}

typedef PaymentMethod = ({PaymentMethodType type, String lastDigits});

/// Metode pembayaran yang disimpan pengguna; yang pertama adalah metode utama.
/// Hanya 4 angka terakhir yang dicatat, dan hanya di perangkat ini.
final paymentMethodsProvider = AsyncNotifierProvider<PaymentMethods, List<PaymentMethod>>(
  PaymentMethods.new,
  retry: (_, _) => null,
);

class PaymentMethods extends AsyncNotifier<List<PaymentMethod>> {
  late String _key;

  @override
  Future<List<PaymentMethod>> build() async {
    final userId = ref.watch(sessionProvider.select((session) => session?.id));
    _key = 'dubidu.payment-methods.$userId';
    try {
      final raw = await SharedPreferencesAsync().getString(_key);
      if (raw == null) return const [];
      return [
        for (final item in jsonDecode(raw) as List)
          (
            type: PaymentMethodType.values.byName(item['type'] as String),
            lastDigits: item['lastDigits'] as String,
          ),
      ];
    } catch (_) {
      return const []; // catatan rusak → mulai dari kosong
    }
  }

  void add(PaymentMethodType type, String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    final method = (type: type, lastDigits: digits.substring(digits.length - 4));
    _set([...state.requireValue.where((other) => other != method), method]);
  }

  void makeMain(PaymentMethod method) =>
      _set([method, ...state.requireValue.where((other) => other != method)]);

  void remove(PaymentMethod method) =>
      _set([...state.requireValue.where((other) => other != method)]);

  void _set(List<PaymentMethod> methods) {
    state = AsyncData(methods);
    final json = [
      for (final (:type, :lastDigits) in methods) {'type': type.name, 'lastDigits': lastDigits},
    ];
    unawaited(
      SharedPreferencesAsync().setString(_key, jsonEncode(json)).then((_) {}, onError: (_) {}),
    );
  }
}
