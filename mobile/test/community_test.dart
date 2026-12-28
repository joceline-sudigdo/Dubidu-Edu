import 'package:dubidu/screens/community/post_card.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'social_fixtures.dart';

void main() {
  useMemoryStorage();

  TestApp parent() => TestApp()..signInAs(UserRole.parent);

  testWidgets('saring topik, cari, dan muat postingan lama', (tester) async {
    final app = parent();
    servePosts(app.server, [
      postJson('p1', text: 'Tips fokus'),
      postJson('p2', text: 'Belajar bicara', topic: 'Speech Delay', author: 'Ayas'),
    ], next: 'p2');
    app.server.replies['GET /posts?cursor=p2'] = (_) => (
      200,
      {
        'posts': [postJson('p3', text: 'Cerita lama')],
        'nextCursor': null,
      },
    );
    await app.pump(tester, '/komunitas');
    expect(find.text('Tips fokus'), findsOneWidget);
    await tester.tapText('Speech Delay');
    expect(find.text('Tips fokus'), findsNothing);
    await tester.tapText('Speech Delay');

    await tester.tapLabel('Cari postingan');
    await tester.write('Cari postingan atau nama...', 'ayas');
    expect(find.byType(PostCard), findsOneWidget);
    await tester.write('Cari postingan atau nama...', 'zzz');
    expect(find.text('Tidak ada postingan untuk "zzz".'), findsOneWidget);
    await tester.tapLabel('Kembali ke posting');

    await tester.tapText('Tampilkan postingan sebelumnya');
    expect(find.text('Cerita lama'), findsOneWidget);
    expect(find.text('Tampilkan postingan sebelumnya'), findsNothing);
  });

  testWidgets('suka langsung tampil dan dibatalkan kalau gagal', (tester) async {
    final app = parent();
    servePosts(app.server, [postJson('p1')]);
    app.server.replies['POST /posts/p1/like'] = (_) => (200, {'likedByMe': true, 'likeCount': 13});
    await app.pump(tester, '/komunitas');
    await tester.tapText('12 Suka');
    expect(find.text('13 Suka'), findsOneWidget);
    app.server.replies.remove('POST /posts/p1/like');
    await tester.tapText('13 Suka');
    expect(find.text('Suka belum dibatalkan'), findsOneWidget);
    await tester.tapText('OK');
    expect(find.text('13 Suka'), findsOneWidget);
  });

  testWidgets('bagikan postingan dengan foto, draf tetap ada saat ditutup', (tester) async {
    final app = parent();
    servePosts(app.server, []);
    app.server.replies
      ..['POST /uploads?folder=komunitas'] = ((_) => (201, {'url': 'https://x.test/a.png'}))
      ..['POST /posts'] = ((_) => (201, {'id': 'baru'}));
    await app.pump(tester, '/komunitas');
    expect(find.text('Belum ada postingan.'), findsOneWidget);
    await tester.tapLabel('Unggah foto');
    await tester.tapText('1 foto siap dibagikan');
    await tester.write('Tulis caption untuk fotomu...', 'Hi');
    expect(find.text('Minimal 3 karakter'), findsOneWidget);
    await tester.write('Tulis caption untuk fotomu...', 'Hari yang hebat');
    await tester.tapLabel('Tutup');
    expect(find.text('Hari yang hebat'), findsOneWidget); // di kolom "Bagikan sesuatu"

    await tester.tapLabel('Tulis postingan');
    // tab di belakang lembar tidak bisa diketuk
    expect(find.text('Jadwal').hitTestable(), findsNothing);
    await tester.tapText('Autism');
    await tester.tapText('Bagikan');
    expect(app.server.bodyOf('POST /posts'), {
      'text': 'Hari yang hebat',
      'topic': 'Autism',
      'photos': ['https://x.test/a.png'],
    });
    expect(find.text('Postingan berhasil dibagikan'), findsOneWidget);
    await tester.tapText('OK');
    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Bagikan sesuatu...'), findsOneWidget);
    expect(find.text('1 foto siap dibagikan'), findsNothing);
  });

  testWidgets('sembunyikan, laporkan, dan hapus postingan', (tester) async {
    final app = parent();
    servePosts(app.server, [postJson('p1'), postJson('p2', mine: true)]);
    app.server.replies['POST /content-reports'] = (_) => (201, {'id': 'r'});
    await app.pump(tester, '/komunitas', size: const Size(390, 1400));
    await tester.tap(find.bySemanticsLabel('Menu postingan').first);
    await tester.pumpAndSettle();
    await tester.tapText('Laporkan');
    await tester.tapText('Laporkan');
    expect(app.server.bodyOf('POST /content-reports')['targetId'], 'p1');
    await tester.tapText('OK');
    await tester.tap(find.bySemanticsLabel('Menu postingan').first);
    await tester.pumpAndSettle();
    await tester.tapText('Sembunyikan');
    expect(find.text('Cerita p1'), findsNothing);

    await tester.tapLabel('Menu postingan');
    await tester.tapText('Hapus postingan');
    await tester.tapText('Hapus');
    expect(find.text('Gagal menghapus postingan'), findsOneWidget);
    await tester.tapText('OK');
    app.server.replies['DELETE /posts/p2'] = (_) => (204, null);
    await tester.tapLabel('Menu postingan');
    await tester.tapText('Hapus postingan');
    await tester.tapText('Hapus');
    expect(find.text('Cerita p2'), findsNothing);
  });

  testWidgets('komentar: tulis, urutkan, sembunyikan, laporkan', (tester) async {
    final app = parent();
    servePosts(app.server, [postJson('p1')]);
    app.server.replies
      ..['GET /posts/p1/comments'] = ((_) => (200, [commentJson('k1', 'Semangat!')]))
      ..['POST /posts/p1/comments'] = ((_) => (201, {'id': 'k2'}));
    await app.pump(tester, '/komunitas');
    await tester.tapText('Cerita p1');
    expect(app.path, '/postingan/p1');
    expect(find.text('Komentar · 1'), findsOneWidget);
    await tester.write('Tulis komentar...', 'Terima kasih');
    await tester.tapLabel('Kirim komentar');
    expect(app.server.bodyOf('POST /posts/p1/comments'), {'text': 'Terima kasih'});
    expect(find.text('Komentar · 2'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Semangat!'), lessThan(top('Terima kasih')));
    await tester.tapText('Teratas');
    expect(top('Semangat!'), greaterThan(top('Terima kasih')));

    await tester.tap(find.bySemanticsLabel('Menu komentar').first);
    await tester.pumpAndSettle();
    await tester.tapText('Sembunyikan komentar');
    expect(find.text('Terima kasih'), findsNothing);

    app.server.replies.remove('POST /posts/p1/comments');
    await tester.write('Tulis komentar...', 'Gagal nih');
    await tester.tapLabel('Kirim komentar');
    expect(find.text('Komentar belum terkirim'), findsOneWidget);
    await tester.tapText('OK');
    expect(find.text('Gagal nih'), findsOneWidget); // kembali ke kolom tulis
    expect(find.text('Komentar · 1'), findsOneWidget);
  });

  testWidgets('tautan ke postingan lama dan yang sudah tidak ada', (tester) async {
    final app = parent();
    servePosts(app.server, [postJson('p1')], next: 'p1');
    app.server.replies
      ..['GET /posts?cursor=p1'] = ((_) => (
        200,
        {
          'posts': [postJson('p9')],
          'nextCursor': null,
        },
      ))
      ..['GET /posts/p9/comments'] = ((_) => (200, []));
    await app.pump(tester, '/postingan/p9');
    expect(find.text('Cerita p9'), findsOneWidget);
    expect(find.textContaining('Belum ada komentar'), findsOneWidget);
    app.container.read(sessionProvider); // sesi tetap ada
    await tester.tapLabel('Kembali');
    expect(app.path, '/beranda');
  });

  testWidgets('postingan yang tidak ada', (tester) async {
    final app = parent();
    servePosts(app.server, [postJson('p1')]);
    await app.pump(tester, '/postingan/zzz');
    expect(find.text('Postingan tidak ditemukan'), findsOneWidget);
  });

  testWidgets('postingan tersimpan tetap ada setelah aplikasi dibuka lagi', (tester) async {
    final app = parent();
    servePosts(app.server, [postJson('p1'), postJson('p2')]);
    await app.pump(tester, '/komunitas', size: const Size(390, 1400));
    await tester.tap(find.bySemanticsLabel('Menu postingan').first);
    await tester.pumpAndSettle();
    await tester.tapText('Simpan postingan');
    expect(find.text('Postingan tersimpan'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final again = parent();
    servePosts(again.server, [postJson('p1'), postJson('p2')]);
    await again.pump(tester, '/tersimpan');
    expect(find.text('1 postingan tersimpan'), findsOneWidget);
    await tester.tapLabel('Menu postingan');
    await tester.tapText('Hapus dari tersimpan');
    await tester.tapText('OK');
    expect(find.text('Belum ada postingan tersimpan'), findsOneWidget);
  });

  for (final location in ['/komunitas', '/postingan/p1', '/tersimpan']) {
    testWidgets('$location muat di HP kecil dengan huruf besar', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = parent();
      servePosts(app.server, [
        postJson('p1', author: 'Sarah Wijaya Kusuma', role: 'Shadow Teacher', text: 'Halo ' * 80),
      ]);
      app.server.replies['GET /posts/p1/comments'] = (_) => (200, [commentJson('k1', 'Semangat!')]);
      await app.pump(tester, location, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      if (location == '/komunitas') {
        await tester.tapLabel('Unggah foto');
        expect(tester.takeException(), isNull);
        await tester.tapText('1 foto siap dibagikan');
        expect(tester.takeException(), isNull);
      }
    });
  }
}
