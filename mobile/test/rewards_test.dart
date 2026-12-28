import 'dart:ui';

import 'package:dubidu/models/rewards.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'parent_fixtures.dart';
import 'payment_fixtures.dart';

void main() {
  useMemoryStorage();

  RewardsBoard board(int collected) {
    final server = FakeServer();
    serveRewards(server, collected: collected);
    final json = server.replies['GET /rewards']!(null).$2! as Map<String, dynamic>;
    return RewardsBoard.fromJson(json, [
      voucherJson('1'),
      voucherJson('2', status: 'USED'),
      voucherJson('3', expired: true),
    ]);
  }

  test('level dihitung dari semua ikan yang pernah didapat', () {
    expect((board(0).level.number, board(0).progress), (1, 0));
    expect((board(1400).level.name, board(1400).progress), ('Bersinar', 0.5));
    expect((board(9000).nextLevel, board(9000).progress), (null, 1));
    expect(board(1400).isLocked(board(1400).goal!), isTrue);
    expect(board(4000).isLocked(board(4000).goal!), isFalse);
    expect(board(0).vouchers.map((voucher) => voucher.usable), [true, false, false]);
  });

  testWidgets('klaim misi menambah ikan di rewards dan beranda', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveParent(app.server);
    serveRewards(app.server);
    await app.pump(tester, '/beranda');
    await tester.tapLabel('1.250 ikan, buka Doobie Rewards');
    expect(app.path, '/rewards');
    expect(find.text('Lv 3 · Keluarga Bersinar'), findsOneWidget);
    expect(find.text('1.250 / 2.000 ikan terkumpul'), findsOneWidget);
    expect(find.text('1.250 ikan lagi untuk Psikolog GRATIS'), findsOneWidget);

    await tester.tapText('Klaim');
    expect(find.text('+30 Ikan'), findsOneWidget);
    await tester.tapText('Asik! 🎉');
    expect(find.text('1.280'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tapText('Riwayat Ikan');
    expect(find.text('+30'), findsNWidgets(2)); // di misi dan di riwayat

    await tester.tapLabel('Kembali');
    expect(find.bySemanticsLabel('1.280 ikan, buka Doobie Rewards'), findsOneWidget);
  });

  testWidgets('tukar hadiah jadi voucher, kodenya bisa disalin', (tester) async {
    final clipboard = tester.watchClipboard();
    final app = TestApp()..signInAs(UserRole.parent);
    serveParent(app.server);
    serveRewards(app.server);
    await app.pump(tester, '/rewards');
    expect(find.textContaining('Belum ada voucher'), findsOneWidget);

    await tester.tapLabel('Tukar Voucher Kopi Rp25rb');
    await tester.tapText('Tukar');
    expect(find.textContaining('DBD-KOPI-9'), findsWidgets);
    await tester.tapText('OK');
    expect(find.text('950'), findsOneWidget);
    expect(find.text('Tukar lagi'), findsOneWidget);
    expect(find.text('Lv 3 · Keluarga Bersinar'), findsOneWidget); // level tidak turun

    await tester.tapLabel('Salin kode DBD-KOPI-9');
    expect(clipboard.last, 'DBD-KOPI-9');
    await tester.tapText('OK');
    await tester.tapText('Riwayat Ikan');
    expect(find.text('Tukar Voucher Kopi Rp25rb'), findsOneWidget);
    expect(find.text('-300'), findsOneWidget);
  });

  testWidgets('hadiah terkunci, ikan kurang, dan saringan', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveRewards(app.server);
    await app.pump(tester, '/rewards');
    await tester.tapLabel('Tukar Psikolog GRATIS');
    expect(find.text('Belum terbuka'), findsOneWidget);
    await tester.tapText('OK');
    await tester.tapLabel('Tukar Voucher Belanja Rp50rb');
    expect(find.textContaining('butuh 350 ikan lagi'), findsOneWidget);
    await tester.tapText('OK');
    await tester.tapText('Cashback');
    expect(find.text('Cashback Sesi 10%'), findsOneWidget);
    expect(find.text('Psikolog GRATIS'), findsNothing);
    expect(app.server.routes.where((route) => route.startsWith('POST')), isEmpty);
  });

  testWidgets('misi sudah diklaim di perangkat lain', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveRewards(app.server);
    app.server.replies['POST /missions/m-report/claim'] = (_) =>
        (409, {'error': 'Misi ini sudah diklaim hari ini. Coba lagi besok ya!'});
    await app.pump(tester, '/rewards');
    await tester.tapText('Klaim');
    expect(find.text('Misi ini sudah diklaim hari ini. Coba lagi besok ya!'), findsOneWidget);
  });

  testWidgets('misi komunitas membuka tab komunitas', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveRewards(app.server);
    await app.pump(tester, '/rewards');
    await tester.tapText('Daftar');
    expect(app.path, '/komunitas');
  });

  for (final (size, scale) in const [(Size(320, 640), 1.0), (Size(390, 844), 1.4)]) {
    testWidgets('muat di layar ${size.width} dengan huruf ${scale}x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = TestApp()..signInAs(UserRole.parent);
      serveRewards(app.server, vouchers: [voucherJson('1'), voucherJson('2')]);
      await app.pump(tester, '/rewards', size: size);
      await tester.tapText('Riwayat Ikan');
    });
  }
}
