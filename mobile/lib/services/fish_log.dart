import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

/// Ikan yang didapat sejak aplikasi dibuka; server belum menyimpan riwayatnya.
typedef FishEarning = ({String title, int amount, DateTime at});

final fishLogProvider = NotifierProvider<FishLog, List<FishEarning>>(FishLog.new);

class FishLog extends Notifier<List<FishEarning>> {
  @override
  List<FishEarning> build() {
    ref.watch(sessionProvider.select((session) => session?.id));
    return const [];
  }

  void add(String title, int amount) =>
      state = [(title: title, amount: amount, at: clock.now()), ...state];
}
