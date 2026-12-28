import 'package:dubidu/services/parent_home.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_fixtures.dart';
import 'consultation_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';

void main() {
  useMemoryStorage();

  testWidgets('dikelompokkan per waktu dan bisa disaring', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveNotifications(app.server, [
      notificationJson('a'),
      notificationJson('b', category: 'chat'),
      notificationJson('c', group: 'week', unread: false),
    ]);
    await app.pump(tester, '/notifikasi');
    expect(find.text('Semua (2 Baru)'), findsOneWidget);
    expect(find.text('Hari Ini'), findsOneWidget);
    expect(find.text('2 notifikasi baru'), findsOneWidget);
    expect(find.text('Minggu Ini'), findsOneWidget);
    expect(find.text('Telah dibaca'), findsOneWidget);
    expect(find.text('Kemarin'), findsNothing);

    await tester.tapText('Chat');
    expect(find.text('Kabar b'), findsOneWidget);
    expect(find.text('Kabar a'), findsNothing);
    await tester.tapText('Laporan');
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });

  testWidgets('diketuk: tertandai dibaca, membuka halamannya, titik di beranda ikut berubah', (
    tester,
  ) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveParent(app.server, full: true);
    serveObservations(app.server, [consultationJson('k1')]);
    serveNotifications(app.server, [
      notificationJson('a', link: '/konsultasi/k1'),
      notificationJson('b'),
    ]);
    await app.pump(tester, '/beranda');
    await tester.tapLabel('Notifikasi, ada yang baru');
    expect(app.path, '/notifikasi');
    await tester.tapText('Kabar a');
    expect(app.path, '/observasi/k1');
    expect(app.server.routes, contains('POST /notifications/a/read'));
    expect(app.container.read(parentHomeProvider).requireValue.unread, 1);

    await tester.tapLabel('Kembali');
    expect(find.text('Semua (1 Baru)'), findsOneWidget);
    await tester.tapLabel('Tandai semua dibaca');
    expect(find.text('Telah dibaca'), findsOneWidget);
    expect(find.bySemanticsLabel('Tandai semua dibaca'), findsNothing);
    expect(app.container.read(parentHomeProvider).requireValue.unread, 0);
  });

  testWidgets('tab dibuka sebagai tab, alamat asing dan peran lain aman', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveParent(app.server);
    serveNotifications(app.server, [
      notificationJson('aneh', link: '/tidak-ada/1'),
      notificationJson('rumah', link: '/beranda'),
    ]);
    await app.pump(tester, '/notifikasi');
    await tester.tapText('Kabar aneh');
    expect(app.path, '/notifikasi');
    await tester.tapText('Kabar rumah');
    expect(app.path, '/beranda');
  });

  testWidgets('psikolog membuka konsultasinya sendiri', (tester) async {
    final app = TestApp()..signInAs(UserRole.psychologist);
    serveNotifications(app.server, [notificationJson('a', link: '/konsultasi/k1')]);
    await app.pump(tester, '/notifikasi');
    await tester.tapText('Kabar a');
    expect(app.path, '/psikolog/konsultasi/k1');
  });

  testWidgets('gagal dimuat bisa dicoba lagi', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    await app.pump(tester, '/notifikasi');
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    serveNotifications(app.server, []);
    await tester.tapText('Coba lagi');
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });
}
