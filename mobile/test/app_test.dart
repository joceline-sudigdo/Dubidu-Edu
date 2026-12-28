import 'package:dubidu/app.dart';
import 'package:dubidu/router/app_router.dart';
import 'package:dubidu/screens/pending_screen.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:dubidu/widgets/role_tab_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<void> pumpApp(
  WidgetTester tester,
  String location, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(DubiduApp(router: createRouter(initialLocation: location)));
  await tester.pump();
}

/// Judul halaman onboarding yang sedang tampil (teks lain hanya dipakai untuk mengukur tinggi).
Finder slideTitle(String text) =>
    find.descendant(of: find.byType(AnimatedSwitcher), matching: find.text(text));

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('pertama kali dibuka: splash → onboarding → masuk, lalu tidak muncul lagi', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await tester.pumpAndSettle();
    expect(slideTitle('Temukan Pendamping yang Tepat'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(slideTitle('Terverifikasi & Terpercaya'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(slideTitle('Pantau Setiap Kemajuan'), findsOneWidget);
    expect(find.text('Lewati'), findsNothing);

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, '/');
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('onboarding bisa digeser dua arah dan dilewati', (tester) async {
    await pumpApp(tester, '/onboarding');
    await tester.fling(find.byType(Scaffold), const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    expect(slideTitle('Terverifikasi & Terpercaya'), findsOneWidget);

    await tester.fling(find.byType(Scaffold), const Offset(200, 0), 800);
    await tester.pumpAndSettle();
    expect(slideTitle('Temukan Pendamping yang Tepat'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('onboarding muat di HP kecil dengan huruf ${scale}x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, '/onboarding', size: const Size(320, 568));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Lanjut'), findsOneWidget);
    });
  }

  for (final role in RoleTabs.values) {
    testWidgets('semua tab ${role.name} terbuka', (tester) async {
      await pumpApp(tester, role.home, size: const Size(320, 640));
      for (final tab in role.tabs) {
        await tester.tap(
          find.descendant(of: find.byType(RoleTabBar), matching: find.text(tab.label)),
        );
        await tester.pumpAndSettle();
        final screen = tester.widget<PendingScreen>(find.byType(PendingScreen));
        expect(screen.title, tab.label);
      }
    });
  }

  testWidgets('tombol nonaktif tidak bisa ditekan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PrimaryButton(title: 'Kirim', onPressed: null)),
      ),
    );
    expect(
      tester.getSemantics(find.byType(PrimaryButton)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
  });
}
