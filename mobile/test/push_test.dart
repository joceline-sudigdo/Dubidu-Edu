import 'dart:async';

import 'package:dubidu/services/auth_service.dart';
import 'package:dubidu/services/parent_home.dart';
import 'package:dubidu/services/push.dart';
import 'package:dubidu/services/push_messenger.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_fixtures.dart';
import 'consultation_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';

class FakeMessenger implements PushMessenger {
  FakeMessenger({this.available = true, this.allowed = true, this.launch});

  final bool available;
  final bool allowed;
  final PushMessage? launch;
  final List<String> log = [];
  final registrations = StreamController<String>.broadcast(sync: true);
  final messages = StreamController<PushMessage>.broadcast(sync: true);
  final taps = StreamController<PushMessage>.broadcast(sync: true);

  @override
  Future<bool> start() async => available;

  @override
  Future<void> register() async {
    log.add('daftar');
    if (allowed) registrations.add('hp-1');
  }

  @override
  Future<void> unregister() async => log.add('berhenti');

  @override
  Stream<String> get registered => registrations.stream;

  @override
  Stream<PushMessage> get received => messages.stream;

  @override
  Stream<PushMessage> get tapped => taps.stream;

  @override
  Future<PushMessage?> launchMessage() async => launch;
}

const _save = 'POST /auth/devices';
const _remove = 'DELETE /auth/devices';
const PushMessage _observation = (
  title: 'Observasi dikonfirmasi',
  body: 'Besok pukul 10.00',
  link: '/konsultasi/k1',
);

(TestApp, FakeMessenger) _setUp({FakeMessenger? messenger}) {
  final fake = messenger ?? FakeMessenger();
  final app = TestApp(overrides: [pushMessengerProvider.overrideWithValue(fake)]);
  app.server.replies[_save] = (_) => (201, {'id': 'd1'});
  app.server.replies[_remove] = (_) => (200, null);
  serveParent(app.server, full: true);
  serveObservations(app.server, [consultationJson('k1')]);
  return (app, fake);
}

Future<void> _start(WidgetTester tester, TestApp app) async {
  await app.container.read(pushProvider).start();
  await tester.pumpAndSettle();
}

void main() {
  useMemoryStorage();

  testWidgets('HP didaftarkan setelah masuk dan dihapus sebelum keluar', (tester) async {
    final (app, fake) = _setUp();
    await app.pump(tester, '/login');
    await _start(tester, app);
    expect(fake.log, isEmpty);

    app.server.replies['POST /auth/login'] = (_) =>
        (200, {'token': 'token', 'user': userJson(UserRole.parent)});
    await app.container.read(authProvider).signIn('devi@contoh.id', 'rahasia123');
    await tester.pumpAndSettle();
    expect(app.server.bodyOf(_save), {'token': 'hp-1', 'platform': 'android'});

    await app.container.read(authProvider).signOut();
    await tester.pumpAndSettle();
    expect(app.server.bodyOf(_remove), {'token': 'hp-1'});
    expect(fake.log, ['daftar', 'berhenti']);
  });

  testWidgets('sudah masuk saat dibuka: didaftarkan lagi, ID pengganti ikut disimpan', (
    tester,
  ) async {
    final (app, fake) = _setUp();
    app.signInAs(UserRole.parent);
    await app.pump(tester, '/beranda');
    await _start(tester, app);
    fake.registrations.add('hp-2');
    await tester.pumpAndSettle();
    expect(app.server.bodyOf(_save), {'token': 'hp-2', 'platform': 'android'});
  });

  testWidgets('tanpa izin atau tanpa Firebase tidak ada yang dikirim, keluar tetap bisa', (
    tester,
  ) async {
    for (final messenger in [FakeMessenger(allowed: false), FakeMessenger(available: false)]) {
      final (app, _) = _setUp(messenger: messenger);
      app.signInAs(UserRole.parent);
      await app.pump(tester, '/beranda');
      await _start(tester, app);
      await app.container.read(authProvider).signOut();
      await tester.pumpAndSettle();
      expect(app.server.routes, isNot(contains(_save)));
      expect(app.server.routes, isNot(contains(_remove)));
      expect(app.tokens.token, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('server gagal menghapus HP: tetap keluar', (tester) async {
    final (app, _) = _setUp();
    app.server.replies[_remove] = (_) => (0, null);
    app.signInAs(UserRole.parent);
    await app.pump(tester, '/beranda');
    await _start(tester, app);
    final done = app.container.read(authProvider).signOut();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await done;
    await tester.pumpAndSettle();
    expect(app.container.read(sessionProvider), isNull);
  });

  testWidgets('diketuk dari luar aplikasi membuka halamannya, tautan luar diabaikan', (
    tester,
  ) async {
    final (app, fake) = _setUp();
    app.signInAs(UserRole.parent);
    await app.pump(tester, '/beranda');
    await _start(tester, app);
    fake.taps.add((title: '', body: '', link: 'https://contoh.id'));
    await tester.pumpAndSettle();
    expect(app.path, '/beranda');
    fake.taps.add(_observation);
    await tester.pumpAndSettle();
    expect(app.path, '/observasi/k1');
  });

  testWidgets('membuka aplikasi dari notifikasi: halamannya tampil setelah layar pembuka', (
    tester,
  ) async {
    final (app, _) = _setUp(messenger: FakeMessenger(launch: _observation));
    app.signInAs(UserRole.parent);
    unawaited(app.container.read(pushProvider).start());
    await app.pump(tester, '/');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(app.path, '/observasi/k1');
    await tester.tapLabel('Kembali');
    expect(app.path, '/beranda');
  });

  testWidgets('datang saat aplikasi dibuka: banner tampil, titik di beranda bertambah', (
    tester,
  ) async {
    final (app, fake) = _setUp();
    app.signInAs(UserRole.parent);
    await app.pump(tester, '/beranda', size: const Size(320, 640));
    await _start(tester, app);
    final before = app.container.read(parentHomeProvider).requireValue.unread;

    fake.messages.add(_observation);
    await tester.pumpAndSettle();
    expect(find.text('Observasi dikonfirmasi'), findsOneWidget);
    expect(app.container.read(parentHomeProvider).requireValue.unread, before + 1);
    await tester.tapLabel('Tutup notifikasi');
    expect(find.text('Observasi dikonfirmasi'), findsNothing);

    fake.messages.add(_observation);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Observasi dikonfirmasi'), findsNothing);

    fake.messages.add(_observation);
    await tester.pumpAndSettle();
    await tester.tapText('Observasi dikonfirmasi');
    expect(app.path, '/observasi/k1');
    expect(find.text('Observasi dikonfirmasi'), findsNothing);
  });

  testWidgets('tidak ada banner untuk halaman yang sedang dibuka', (tester) async {
    final (app, fake) = _setUp();
    serveNotifications(app.server, []);
    app.signInAs(UserRole.parent);
    await app.pump(tester, '/notifikasi');
    await _start(tester, app);
    fake.messages.add((title: 'Kabar', body: 'Isi', link: '/notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Kabar'), findsNothing);
  });
}
