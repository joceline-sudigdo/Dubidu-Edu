import 'package:dubidu/screens/auth/login_screen.dart';
import 'package:dubidu/screens/auth/register_screen.dart';
import 'package:dubidu/services/auth_service.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  useMemoryStorage();

  Reply loggedIn(UserRole role) => (200, {'token': 'token', 'user': userJson(role)});

  for (final (role, home) in [
    (UserRole.parent, '/beranda'),
    (UserRole.teacher, '/teacher/beranda'),
    (UserRole.psychologist, '/psikolog/beranda'),
  ]) {
    testWidgets('masuk sebagai ${role.name} membuka $home, lalu keluar', (tester) async {
      final app = TestApp();
      app.server.replies['POST /auth/login'] = (_) => loggedIn(role);
      await app.pump(tester, '/login');
      await tester.fill('Email atau nomor HP', ' devi@email.com ');
      await tester.fill('Kata Sandi', 'rahasia123');
      await tester.tapText('Login');
      expect(app.server.bodyOf('POST /auth/login'), {
        'contact': 'devi@email.com',
        'password': 'rahasia123',
      });
      expect(app.path, home);
      expect(app.tokens.token, 'token');

      if (role != UserRole.psychologist) {
        app.go('/pengaturan');
        await tester.pumpAndSettle();
        await tester.tapText('Keluar'); // lalu konfirmasi di bawah
      }
      await tester.tapText('Keluar');
      expect(app.path, '/login');
      expect(app.tokens.token, isNull);
    });
  }

  testWidgets('kata sandi salah ditampilkan di kolomnya', (tester) async {
    final app = TestApp();
    app.server.replies['POST /auth/login'] = (_) =>
        (401, {'error': 'Email atau kata sandi salah.'});
    await app.pump(tester, '/login');
    await tester.fill('Email atau nomor HP', 'devi@email.com');
    await tester.fill('Kata Sandi', 'salah');
    await tester.tapText('Login');
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(app.path, '/login');
  });

  testWidgets('akun admin ditolak tanpa menyimpan sesi', (tester) async {
    final app = TestApp();
    app.server.replies['POST /auth/login'] = (_) => (
      200,
      {
        'token': 'token',
        'user': {...userJson(UserRole.parent), 'role': 'ADMIN'},
      },
    );
    await app.pump(tester, '/login');
    await tester.fill('Email atau nomor HP', 'admin@email.com');
    await tester.fill('Kata Sandi', 'rahasia123');
    await tester.tapText('Login');
    expect(find.textContaining('web admin'), findsOneWidget);
    expect(app.tokens.token, isNull);
  });

  testWidgets('akun demo', (tester) async {
    final app = TestApp();
    app.server.replies['POST /auth/login'] = (_) => loggedIn(UserRole.parent);
    await app.pump(tester, '/login');
    await tester.tapText('Coba dengan Akun Demo');
    await tester.tapAt(tester.getCenter(find.textContaining('Orang Tua')));
    await tester.pumpAndSettle();
    expect(app.path, '/beranda');
  });

  testWidgets('halaman dalam butuh masuk dan hanya untuk perannya', (tester) async {
    final app = TestApp();
    await app.pump(tester, '/jadwal');
    expect(find.byType(LoginScreen), findsOneWidget);

    final teacher = TestApp()..signInAs(UserRole.teacher);
    await tester.pumpWidget(const SizedBox());
    await teacher.pump(tester, '/jadwal');
    expect(teacher.path, '/teacher/beranda');
  });

  testWidgets('langkah pendaftaran tidak bisa dibuka tanpa data akun', (tester) async {
    final app = TestApp();
    await app.pump(tester, '/parent/child-data');
    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  testWidgets('lupa sandi: email → kode → sandi baru → masuk', (tester) async {
    final app = TestApp();
    app.server.replies['POST /auth/forgot-password'] = (_) => (200, {'ok': true});
    app.server.replies['POST /auth/reset-password'] = (_) => loggedIn(UserRole.parent);
    await app.pump(tester, '/lupa-sandi');
    await tester.fill('Email', 'Devi@Email.com');
    await tester.tapText('Kirim Kode');
    expect(find.textContaining('devi@email.com'), findsOneWidget);
    expect(find.textContaining('Kirim ulang dalam'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '12a3456789');
    await tester.pump();
    await tester.tapText('Verifikasi');
    await tester.fill('Kata Sandi Baru', 'sandibaru1');
    await tester.fill('Konfirmasi Kata Sandi', 'beda');
    expect(find.text('Kata sandi tidak sama'), findsOneWidget);
    expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
    await tester.fill('Konfirmasi Kata Sandi', 'sandibaru1');
    await tester.tapText('Simpan Kata Sandi');
    await tester.tapText('OK');
    expect(app.server.bodyOf('POST /auth/reset-password'), {
      'email': 'devi@email.com',
      'code': '123456',
      'newPassword': 'sandibaru1',
    });
    expect(app.path, '/beranda');
  });

  test('sesi tersimpan dipulihkan, dan dihapus bila tokennya hilang', () async {
    final first = TestApp()..signInAs(UserRole.teacher);
    addTearDown(first.container.dispose);
    await pumpEventQueue();

    final second = TestApp()..tokens.token = 'token';
    addTearDown(second.container.dispose);
    await second.container.read(authProvider).restore();
    expect(second.container.read(sessionProvider)?.role, UserRole.teacher);

    final third = TestApp();
    addTearDown(third.container.dispose);
    await third.container.read(authProvider).restore();
    expect(third.container.read(sessionProvider), isNull);
  });

  test('offline saat dibuka: sesi tetap dipakai', () async {
    final app = TestApp()..signInAs(UserRole.parent);
    addTearDown(app.container.dispose);
    app.server.replies['GET /auth/me'] = (_) => (0, null);
    await app.container.read(authProvider).refresh();
    expect(app.container.read(sessionProvider), isNotNull);
  });
}
