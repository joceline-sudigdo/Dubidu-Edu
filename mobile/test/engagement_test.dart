import 'package:dubidu/models/engagement.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engagement_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';
import 'social_fixtures.dart';

void main() {
  useMemoryStorage();

  group('Contract', () {
    final contract = Contract.fromJson(
      contractJson('e1'),
      platformFee: 0.1,
      now: DateTime.utc(2027),
    );

    test('termin per 4 sesi, sisanya jadi termin terakhir', () {
      expect(contract.installments, [
        (label: 'Termin 1', sessions: 'Sesi 1–4', amount: 600000, done: true),
        (label: 'Termin 2', sessions: 'Sesi 5–8', amount: 600000, done: false),
        (label: 'Termin 3', sessions: 'Sesi 9', amount: 150000, done: false),
      ]);
    });

    test('jadwal dibaca dalam WIB dan diurutkan', () {
      expect(contract.frequency, '2x seminggu (Sel, Jum)');
      expect(contract.duration, '180 menit per sesi');
      expect(contract.period, '5 Okt 2026 – berjalan');
      expect(contract.upcoming.map((session) => session.start.day), [6, 9]);
      expect(contract.upcoming.first.start.hour, 8);
    });

    test('persentase kemajuan', () {
      expect(Engagement.fromJson(engagementJson('e', done: 6)).progressLabel, '66.7%');
      expect(Engagement.fromJson(engagementJson('e', done: 12)).progressLabel, '100%');
      expect(Engagement.fromJson(engagementJson('e', done: 0, total: 0)).progressLabel, '0%');
    });
  });

  testWidgets('riwayat: pendampingan dan pengajuan', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveEngagements(app.server);
    await app.pump(tester, '/riwayat');

    expect(find.text('Didampingi (1)'), findsOneWidget);
    expect(find.text('Nielsen Dave, S.Pd'), findsOneWidget);
    expect(find.text('Sarah Aulia, S.Psi'), findsNothing); // sudah selesai
    expect(find.textContaining('6 dari 9 sesi', findRichText: true), findsOneWidget);

    await tester.tapText('Pengajuan (3)');
    for (final status in ['Diterima', 'Menunggu', 'Ditolak']) {
      expect(find.text(status), findsOneWidget);
    }
    await tester.tapText('Lihat di Sedang Didampingi');
    await tester.tapText('Lihat Detail Kontrak');
    expect(app.path, '/kontrak/e1');
  });

  testWidgets('riwayat kosong mengarah ke pencarian', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveParent(app.server);
    app.server.replies['GET /engagements'] = (_) => (200, <Object>[]);
    app.server.replies['GET /applications'] = (_) => (200, <Object>[]);
    await app.pump(tester, '/riwayat');
    expect(find.text('Belum ada pendampingan aktif'), findsOneWidget);
    await tester.tapText('Pengajuan (0)');
    expect(find.text('Belum ada pengajuan'), findsOneWidget);
    await tester.tapText('Cari Shadow Teacher');
    expect(app.path, '/cari-teacher');
  });

  testWidgets('kontrak: rincian dan perpanjangan', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveEngagements(app.server);
    app.server.replies['POST /engagements/e1/extension-request'] = (_) => (201, {'ok': true});
    await app.pump(tester, '/kontrak/e1');

    expect(find.text('Rp1.350.000'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);
    expect(find.text('Ditahan aman'), findsNWidgets(2));
    expect(find.text('Selasa, 6 Januari 2099'), findsOneWidget);

    await tester.tapText('Ajukan perpanjangan');
    expect(app.server.routes, isNot(contains('POST /engagements/e1/extension-request')));
    await tester.tapText('Ajukan');
    expect(app.server.bodyOf('POST /engagements/e1/extension-request'), {'sessions': 9});
    expect(find.text('Perpanjangan diajukan'), findsOneWidget);
  });

  testWidgets('kontrak untuk teacher dipotong biaya platform', (tester) async {
    final app = TestApp()..signInAs(UserRole.teacher);
    serveEngagements(app.server);
    await app.pump(tester, '/kontrak/e1');
    expect(find.text('Orang tua: Devi Lestari'), findsOneWidget);
    expect(find.textContaining('biaya platform 10%'), findsOneWidget);
    expect(find.text('Rp540.000'), findsNWidgets(2));
    expect(find.text('Dicairkan'), findsOneWidget);

    app.server.replies['GET /auth/me'] = (_) => (200, {'plan': <String, dynamic>{}});
    final plus = TestApp()..signInAs(UserRole.teacher);
    plus.server.replies.addAll(app.server.replies);
    await plus.pump(tester, '/kontrak/e1');
    expect(find.text('Rp570.000'), findsNWidgets(2));
  });

  testWidgets('kontrak yang tidak ada', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    await app.pump(tester, '/kontrak/x');
    expect(find.text('Kontrak tidak ditemukan'), findsOneWidget);
  });

  testWidgets('kontrak dibuka dari menu chat', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveEngagements(app.server);
    app.server.replies
      ..['GET /conversations'] = ((_) => (200, [threadJson('chat9', 'Nielsen Dave')]))
      ..['GET /conversations/chat9/messages'] = ((_) => (200, [messageJson('m1', text: 'Halo')]))
      ..['POST /conversations/chat9/read'] = ((_) => (200, {'ok': true}));
    await app.pump(tester, '/chat/chat9');
    await tester.tapLabel('Menu lainnya');
    await tester.tapText('Detail kontrak');
    expect(app.path, '/kontrak/e1');
  });
}
