import 'package:dubidu/screens/parent/find_teacher_screen.dart';
import 'package:dubidu/screens/parent/teacher_match_card.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'parent_fixtures.dart';

Finder inCard(String teacher, String text) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TeacherMatchCard && w.teacher.name.startsWith(teacher)),
  matching: find.text(text),
);

extension on WidgetTester {
  Future<void> tapIn(String teacher, String text) async {
    final target = inCard(teacher, text);
    await ensureVisible(target);
    await pumpAndSettle();
    await tapAt(getCenter(target));
    await pumpAndSettle();
  }
}

void main() {
  useMemoryStorage();

  TestApp parent() => TestApp()..signInAs(UserRole.parent);

  void signInDemo(TestApp app) {
    app.tokens.token = 'token';
    app.container
        .read(sessionProvider.notifier)
        .set(Session.fromUser({...userJson(UserRole.parent), 'isDemo': true})!);
  }

  group('beranda', () {
    testWidgets('jawab respon cepat, lalu klaim ikan', (tester) async {
      final app = parent();
      serveParent(app.server, question: true, full: true);
      app.server.replies
        ..['POST /quick-questions/q1/answer'] = ((_) => (200, {}))
        ..['POST /checkins'] = ((_) => (201, {'pointsEarned': 25, 'points': 1275}));
      await app.pump(tester, '/beranda');
      expect(find.text('Halo, Mama Devi', findRichText: true), findsOneWidget);
      expect(find.text('Sen, 09.00'), findsOneWidget);
      expect(find.text('Amanda Putri · untuk Elisya'), findsOneWidget);
      expect(find.text('Klaim ikan hari ini!'), findsNothing);

      await tester.tapText('Ya, boleh!');
      expect(app.server.bodyOf('POST /quick-questions/q1/answer'), {'answer': 'YES'});
      expect(find.text('Jawaban terkirim: Ya, boleh!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tapText('Klaim ikan hari ini!');
      expect(app.server.bodyOf('POST /checkins'), {'childId': 'c1', 'mood': 'SENANG'});
      expect(find.text('+25 Ikan'), findsOneWidget);
      await tester.tapText('Asik! 🎉');
      expect(find.text('Sudah diklaim hari ini'), findsOneWidget);
      expect(find.text('1.275'), findsOneWidget);
    });

    testWidgets('jawaban gagal terkirim bisa diulang', (tester) async {
      final app = parent();
      serveParent(app.server, question: true);
      await app.pump(tester, '/beranda');
      await tester.tapText('Tidak hari ini');
      expect(find.text('Jawaban belum terkirim'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.text('Tidak hari ini'), findsOneWidget);
    });

    testWidgets('gagal dimuat lalu dicoba lagi', (tester) async {
      final app = parent();
      await app.pump(tester, '/beranda');
      expect(find.text('Belum bisa dimuat'), findsOneWidget);
      serveParent(app.server);
      await tester.tapText('Coba lagi');
      expect(find.text('Belum ada teacher aktif'), findsOneWidget);
    });

    testWidgets('teacher aktif membuka percakapannya', (tester) async {
      final app = parent();
      serveParent(app.server, full: true);
      await app.pump(tester, '/beranda');
      await tester.tapText('Nielsen');
      expect(app.path, '/chat/chat9');
    });

    testWidgets('akun lain tidak melihat data akun sebelumnya', (tester) async {
      final app = parent();
      serveParent(app.server);
      await app.pump(tester, '/beranda');
      expect(find.text('Elisya'), findsOneWidget);
      serveParent(app.server, children: [childJson('c9', 'Bima')]);
      app.container
          .read(sessionProvider.notifier)
          .set(Session.fromUser({...userJson(UserRole.parent), 'id': 'u2'})!);
      await tester.pumpAndSettle();
      expect(find.text('Elisya'), findsNothing);
      expect(find.text('Bima'), findsOneWidget);
    });
  });

  group('tambah anak', () {
    Future<void> tapAdd(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('Tambah anak'));
      await tester.pumpAndSettle();
    }

    testWidgets('anak kedua butuh Dubidu Plus', (tester) async {
      final app = parent();
      serveParent(app.server);
      await app.pump(tester, '/beranda');
      await tapAdd(tester);
      expect(find.text('Khusus Dubidu Plus'), findsOneWidget);
      await tester.tapText('Lihat Plus');
      expect(app.path, '/plus');
    });

    testWidgets('anak baru muncul di beranda', (tester) async {
      final app = parent();
      serveParent(app.server, plus: true);
      app.server.replies['POST /children'] = (_) => (201, childJson('c2', 'Bima', gender: 'MALE'));
      await app.pump(tester, '/beranda');
      await tapAdd(tester);
      expect(find.text('Tambah Anak'), findsOneWidget);
      await tester.fill('Nama Anak', 'Bima Putra');
      await tester.tapText('Pilih tanggal lahir');
      await tester.tapText('2019');
      await tester.tapText('15');
      await tester.tapText('OKE');
      await tester.tapText('Laki-laki');
      await tester.tapText('SD');
      await tester.fill('Domisili Anak', 'Malang');
      await tester.tapText('Next');
      await tester.tapText('Speech delay');
      await tester.tapText('Selesai');
      expect(find.text('Profil anak dibuat'), findsOneWidget);
      await tester.tapText('OK');
      expect(app.path, '/beranda');
      expect(app.server.bodyOf('POST /children')['conditions'], ['Speech delay']);
      expect(find.text('Bima'), findsOneWidget);
    });
  });

  group('cari teacher', () {
    testWidgets('skip mengganti teacher dari server', (tester) async {
      final app = parent();
      serveParent(app.server);
      app.server.replies['POST /matching/teachers/t1/skip'] = (body) => (
        200,
        {
          'skipsLeft': 4,
          'cards': [cardJson('t2', 'Rina Kartika, S.Pd'), cardJson('t4', 'Maya Lestari, S.Pd')],
        },
      );
      await app.pump(tester, '/cari-teacher');
      expect(find.text('95% Match'), findsOneWidget);
      expect(inCard('Sarah', '4.8'), findsOneWidget);
      await tester.tapIn('Sarah', 'Skip');
      expect(app.server.bodyOf('POST /matching/teachers/t1/skip'), {'childId': 'c1'});
      expect(find.text('Sarah Aulia, S.Psi'), findsNothing);
      expect(find.text('Maya Lestari, S.Pd'), findsOneWidget);
      expect(find.text('Sisa skip hari ini: 4/5'), findsOneWidget);
    });

    testWidgets('skip gagal mengembalikan kartunya', (tester) async {
      final app = parent();
      serveParent(app.server);
      await app.pump(tester, '/cari-teacher');
      await tester.tapIn('Sarah', 'Skip');
      expect(find.text('Belum bisa melewati teacher'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.text('Sarah Aulia, S.Psi'), findsOneWidget);
    });

    testWidgets('kirim penawaran setelah dikonfirmasi, lalu buka chat', (tester) async {
      final app = parent();
      serveParent(app.server, children: [childJson('c1', 'Elisya'), childJson('c2', 'Bima')]);
      app.server.replies['POST /matching/teachers/t2/connect'] = (_) =>
          (201, {'conversationId': 'chat2'});
      await app.pump(tester, '/cari-teacher');
      await tester.tapIn('Rina', 'Connect');
      await tester.tapText('Batal');
      expect(app.server.routes, isNot(contains('POST /matching/teachers/t2/connect')));

      await tester.tapIn('Rina', 'Connect');
      await tester.tapText('Kirim');
      expect(app.server.bodyOf('POST /matching/teachers/t2/connect'), {'childId': 'c1'});
      expect(app.path, '/chat/chat2');
      await tester.tap(find.bySemanticsLabel('Kembali'));
      await tester.pumpAndSettle();
      expect(inCard('Rina', 'Buka Chat'), findsOneWidget);

      // terhubung untuk Elisya, belum untuk Bima
      await tester.tapText('Elisya');
      await tester.tapText('Bima');
      expect(inCard('Rina', 'Connect'), findsOneWidget);
    });

    testWidgets('jatah habis menampilkan batas, daftar terakhir masih bisa dilihat', (
      tester,
    ) async {
      final app = parent();
      serveParent(app.server, skipsLeft: 0);
      await app.pump(tester, '/cari-teacher');
      expect(find.text('Sudah lihat 5 teacher hari ini!'), findsOneWidget);
      await tester.tapText('Lihat 5 teacher terakhir');
      await tester.tapIn('Sarah', 'Skip');
      expect(find.text('Sarah Aulia, S.Psi'), findsOneWidget);
      expect(app.server.routes, isNot(contains('POST /matching/teachers/t1/skip')));
    });

    testWidgets('akun demo: skip 5× di perangkat, lalu diulang', (tester) async {
      final app = TestApp();
      signInDemo(app);
      serveParent(app.server);
      await app.pump(tester, '/cari-teacher');
      expect(find.text('Ayas Sudigdo, S.Pd'), findsOneWidget);
      expect(find.text('97% Match'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.tapIn(
          tester.widget<TeacherMatchCard>(find.byType(TeacherMatchCard).first).teacher.name,
          'Skip',
        );
      }
      expect(find.text('Sudah lihat 5 teacher hari ini!'), findsOneWidget);
      expect(app.server.routes.where((route) => route.endsWith('/skip')), isEmpty);
      await tester.tapText('Ulang demo skip');
      expect(find.text('Sisa skip hari ini: 5/5'), findsOneWidget);
      expect(find.text('Ayas Sudigdo, S.Pd'), findsOneWidget);

      // teacher contoh tidak ada di server
      await tester.tapIn('Ayas', 'Connect');
      await tester.tapText('Kirim');
      expect(find.text('Penawaran terkirim'), findsOneWidget);
      expect(app.server.routes.where((route) => route.endsWith('/connect')), isEmpty);
    });

    testWidgets('bandingkan dua teacher', (tester) async {
      final app = parent();
      serveParent(app.server);
      await app.pump(tester, '/cari-teacher');
      await tester.tapIn('Sarah', 'Bandingkan');
      final button = find.widgetWithText(PrimaryButton, 'Bandingkan (1/2)');
      expect(tester.widget<PrimaryButton>(button).onPressed, isNull);
      await tester.tapIn('Rina', 'Bandingkan');
      await tester.tapText('Bandingkan (2/2)');
      expect(app.path, '/bandingkan-teacher?a=t1&b=t2&child=c1');
      expect(find.text('95% Match'), findsOneWidget);
      expect(find.textContaining('Sarah Aulia lebih cocok', findRichText: true), findsOneWidget);
    });
  });

  group('profil teacher', () {
    testWidgets('dibuka langsung: favorit, lapor, dan ulasan', (tester) async {
      final app = parent();
      serveParent(app.server);
      app.server.replies
        ..['GET /teachers/t7'] = ((_) => (200, profileJson('t7', 'Sarah Aulia')))
        ..['PUT /favorites/teachers/t7'] = ((_) => (200, {'favorite': true}))
        ..['POST /content-reports'] = ((_) => (201, {'id': 'x'}));
      await app.pump(tester, '/profil-teacher/t7');
      expect(find.text('“Sangat membantu.”'), findsOneWidget);
      expect(find.text('Rp150.000/jam'), findsOneWidget);
      expect(find.text('-'), findsOneWidget); // tingkat respons tidak diketahui

      await tester.tap(find.bySemanticsLabel('Simpan ke favorit'));
      await tester.pumpAndSettle();
      expect(find.text('Ditambahkan ke favorit'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.bySemanticsLabel('Hapus dari favorit'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Menu lainnya'));
      await tester.pumpAndSettle();
      await tester.tapText('Laporkan');
      await tester.tapText('Laporkan');
      expect(find.text('Laporan terkirim'), findsOneWidget);
      expect(app.server.bodyOf('POST /content-reports')['targetId'], 't7');
    });

    testWidgets('favorit yang gagal disimpan dibatalkan', (tester) async {
      final app = parent();
      serveParent(app.server);
      app.server.replies['GET /teachers/t7'] = (_) => (200, profileJson('t7', 'Sarah Aulia'));
      await app.pump(tester, '/profil-teacher/t7');
      await tester.tap(find.bySemanticsLabel('Simpan ke favorit'));
      await tester.pumpAndSettle();
      expect(find.text('Favorit belum tersimpan'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.bySemanticsLabel('Simpan ke favorit'), findsOneWidget);
    });

    testWidgets('penawaran memakai anak yang dipilih di pencarian', (tester) async {
      final app = parent();
      serveParent(app.server, children: [childJson('c1', 'Elisya'), childJson('c2', 'Bima')]);
      app.server.replies
        ..['GET /teachers/t2'] = ((_) => (200, profileJson('t2', 'Rina Kartika')))
        ..['POST /matching/teachers/t2/connect'] = ((_) => (201, {'conversationId': 'chat2'}));
      await app.pump(tester, '/cari-teacher');
      await tester.tapText('Elisya');
      await tester.tapText('Bima');
      await tester.tapIn('Rina', 'Lihat profil lengkap');
      await tester.tapText('Connect & Kirim Penawaran');
      await tester.tapText('Kirim');
      expect(app.server.bodyOf('POST /matching/teachers/t2/connect'), {'childId': 'c2'});
      expect(app.path, '/chat/chat2');
    });

    testWidgets('profil yang tidak ada', (tester) async {
      final app = parent();
      serveParent(app.server);
      await app.pump(tester, '/profil-teacher/zzz');
      expect(find.text('Profil tidak ditemukan'), findsOneWidget);
    });
  });

  for (final location in [
    '/beranda',
    '/cari-teacher',
    '/profil-teacher/t1',
    '/bandingkan-teacher?a=t1&b=t2',
  ]) {
    testWidgets('$location muat di HP kecil dengan huruf besar', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = parent();
      serveParent(app.server, question: true, full: true);
      app.server.replies
        ..['GET /teachers/t1'] = ((_) => (200, profileJson('t1', 'Sarah Aulia Rahmawati, S.Psi')))
        ..['GET /teachers/t2'] = ((_) => (200, profileJson('t2', 'Rina Kartika')));
      await app.pump(tester, location, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      if (location == '/cari-teacher') {
        expect(find.byType(FindTeacherScreen), findsOneWidget);
        await tester.tapIn('Sarah', 'Bandingkan');
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('halaman orang tua tertutup untuk teacher', (tester) async {
    final app = TestApp()..signInAs(UserRole.teacher);
    await app.pump(tester, '/cari-teacher');
    expect(app.path, '/teacher/beranda');
  });
}
