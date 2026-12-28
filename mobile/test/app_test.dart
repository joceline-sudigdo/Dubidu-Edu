import 'package:dubidu/router/role_tabs.dart';
import 'package:dubidu/screens/auth/login_screen.dart';
import 'package:dubidu/screens/chat/chat_list_screen.dart';
import 'package:dubidu/screens/community/community_screen.dart';
import 'package:dubidu/screens/parent/history_screen.dart';
import 'package:dubidu/screens/parent/home_screen.dart';
import 'package:dubidu/screens/parent/report_calendar.dart';
import 'package:dubidu/screens/psychologist/home_screen.dart';
import 'package:dubidu/screens/psychologist/schedule_screen.dart';
import 'package:dubidu/screens/psychologist/verification_screen.dart';
import 'package:dubidu/screens/teacher/history_screen.dart';
import 'package:dubidu/screens/teacher/home_screen.dart';
import 'package:dubidu/screens/teacher/schedule_screen.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:dubidu/widgets/role_tab_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Judul halaman onboarding yang sedang tampil (teks lain hanya dipakai untuk mengukur tinggi).
Finder slideTitle(String text) =>
    find.descendant(of: find.byType(AnimatedSwitcher), matching: find.text(text));

void main() {
  useMemoryStorage();

  testWidgets('pertama kali dibuka: splash → onboarding → masuk, lalu tidak muncul lagi', (
    tester,
  ) async {
    await TestApp().pump(tester, '/');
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
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await TestApp().pump(tester, '/');
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('onboarding bisa digeser dua arah dan dilewati', (tester) async {
    await TestApp().pump(tester, '/onboarding');
    await tester.fling(find.byType(Scaffold), const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    expect(slideTitle('Terverifikasi & Terpercaya'), findsOneWidget);

    await tester.fling(find.byType(Scaffold), const Offset(200, 0), 800);
    await tester.pumpAndSettle();
    expect(slideTitle('Temukan Pendamping yang Tepat'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('onboarding muat di HP kecil dengan huruf ${scale}x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await TestApp().pump(tester, '/onboarding', size: const Size(320, 568));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Lanjut'), findsOneWidget);
    });
  }

  for (final role in UserRole.values) {
    testWidgets('semua tab ${role.name} terbuka', (tester) async {
      final app = TestApp()..signInAs(role);
      await app.pump(tester, role.tabs.home, size: const Size(320, 640));
      for (final tab in role.tabs.tabs) {
        await tester.tap(
          find.descendant(of: find.byType(RoleTabBar), matching: find.text(tab.label)),
        );
        await tester.pumpAndSettle();
        if (role == UserRole.parent && tab == AppTab.beranda) {
          expect(find.byType(ParentHomeScreen), findsOneWidget);
          continue;
        }
        if (tab == AppTab.chat) {
          expect(find.byType(ChatListScreen), findsOneWidget);
          continue;
        }
        if (tab == AppTab.komunitas) {
          expect(find.byType(CommunityScreen), findsOneWidget);
          continue;
        }
        if (role == UserRole.parent && tab == AppTab.jadwal) {
          expect(find.byType(ReportCalendarScreen), findsOneWidget);
          continue;
        }
        if (role == UserRole.parent && tab == AppTab.riwayat) {
          expect(find.byType(ParentHistoryScreen), findsOneWidget);
          continue;
        }
        if (role == UserRole.teacher) {
          expect(
            find.byType(switch (tab) {
              AppTab.beranda => TeacherHomeScreen,
              AppTab.jadwal => TeacherScheduleScreen,
              _ => TeacherHistoryScreen,
            }),
            findsOneWidget,
          );
          continue;
        }
        expect(
          find.byType(switch (tab) {
            AppTab.beranda => PsychologistHomeScreen,
            AppTab.jadwal => PsychologistScheduleScreen,
            _ => VerificationScreen,
          }),
          findsOneWidget,
        );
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
