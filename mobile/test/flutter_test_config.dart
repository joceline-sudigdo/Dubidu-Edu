import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Memuat huruf asli supaya ukuran teks di tes sama dengan di aplikasi.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'FredokaOne': ['FredokaOne_400Regular'],
    'Poppins': ['Poppins_600SemiBold', 'Poppins_700Bold'],
    'Lato': ['Lato_300Light', 'Lato_400Regular', 'Lato_700Bold'],
  };
  for (final MapEntry(key: family, value: files) in fonts.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
  await testMain();
}
