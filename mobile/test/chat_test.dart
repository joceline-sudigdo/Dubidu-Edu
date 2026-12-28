import 'package:dubidu/services/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'parent_fixtures.dart';
import 'social_fixtures.dart';

void main() {
  useMemoryStorage();

  TestApp as(UserRole role) => TestApp()..signInAs(role);

  group('daftar chat', () {
    testWidgets('cari dan saring', (tester) async {
      final app = as(UserRole.parent);
      serveChat(
        app.server,
        threads: [
          threadJson('c1', 'Nielsen Dave, S.Pd', unread: 2),
          threadJson('c2', 'Amanda Putri, M.Psi', type: 'PSYCHOLOGIST', preview: ''),
        ],
      );
      await app.pump(tester, '/chat');
      expect(find.text('Shadow Teacher • Elisya'), findsOneWidget);
      expect(find.text('Belum ada pesan'), findsOneWidget);
      await tester.tapText('Belum dibaca (1)');
      expect(find.text('Amanda Putri, M.Psi'), findsNothing);
      await tester.tapText('Semua (2)');
      await tester.write('Cari shadow teacher atau psikolog...', 'amanda');
      expect(find.text('Nielsen Dave, S.Pd'), findsNothing);
      expect(find.text('Amanda Putri, M.Psi'), findsOneWidget);
      await tester.write('Cari shadow teacher atau psikolog...', 'zzz');
      expect(find.text('Tidak ada percakapan yang cocok.'), findsOneWidget);
    });

    testWidgets('kosong: orang tua diajak cari teacher', (tester) async {
      final app = as(UserRole.parent);
      serveParent(app.server);
      serveChat(app.server, threads: []);
      await app.pump(tester, '/chat');
      await tester.tapText('Cari shadow teacher');
      expect(app.path, '/cari-teacher');
    });

    testWidgets('gagal dimuat bisa dicoba lagi; dimuat ulang saat tab dibuka lagi', (tester) async {
      final app = as(UserRole.teacher);
      await app.pump(tester, '/teacher/chat');
      expect(find.text('Belum bisa dimuat'), findsOneWidget);
      serveChat(app.server, threads: [threadJson('c1', 'Mama Devi')]);
      await tester.tapText('Coba lagi');
      expect(find.text('Mama Devi'), findsOneWidget);

      await tester.tapText('Jadwal');
      serveChat(
        app.server,
        threads: [threadJson('c1', 'Mama Devi'), threadJson('c2', 'Papi Bima')],
      );
      await tester.tapText('Chat');
      expect(find.text('Papi Bima'), findsOneWidget);
    });
  });

  group('ruang chat', () {
    testWidgets('kirim pesan, lalu balasan masuk sendiri', (tester) async {
      final app = as(UserRole.parent);
      final first = messageJson('m1', text: 'Halo Mama');
      serveChat(app.server, messages: [first]);
      final sent = messageJson('m2', mine: true, text: 'Halo juga');
      app.server.replies['POST /conversations/c1/messages'] = (_) => (201, sent);
      await app.pump(tester, '/chat/c1');
      expect(find.text('Hari Ini'), findsOneWidget);
      expect(app.server.routes, contains('POST /conversations/c1/read'));

      await tester.write('Tulis pesan...', '  Halo juga ');
      await tester.tapLabel('Kirim');
      expect(app.server.bodyOf('POST /conversations/c1/messages'), {
        'type': 'TEXT',
        'text': 'Halo juga',
      });
      expect(find.text('Halo juga'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Terkirim')), findsOneWidget);

      // pesan sendiri ikut terbawa saat memeriksa pesan baru, tapi tidak tampil dobel
      app.server.replies['GET ${pollRoute('c1', first)}'] = (_) =>
          (200, [sent, messageJson('m3', text: 'Sampai jumpa besok')]);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Sampai jumpa besok'), findsOneWidget);
      expect(find.text('Halo juga'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Dibaca')), findsOneWidget);
    });

    testWidgets('gagal terkirim: pesan ditarik dan tulisannya kembali', (tester) async {
      final app = as(UserRole.parent);
      serveChat(app.server);
      await app.pump(tester, '/chat/c1');
      await tester.write('Tulis pesan...', 'Penting');
      await tester.tapLabel('Kirim');
      expect(find.text('Pesan belum terkirim'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.text('Penting'), findsOneWidget); // hanya di kolom tulis
      expect(find.text('Hari Ini'), findsNothing);
    });

    testWidgets('kirim foto dan emoji', (tester) async {
      final app = as(UserRole.parent);
      serveChat(app.server);
      app.server.replies
        ..['POST /uploads?folder=chat'] = ((_) => (201, {'url': 'https://x.test/a.png'}))
        ..['POST /conversations/c1/messages'] = ((_) =>
            (201, messageJson('m1', mine: true, uri: 'https://x.test/a.png')));
      await app.pump(tester, '/chat/c1');
      await tester.tapLabel('Lampirkan');
      expect(find.bySemanticsLabel('Lihat gambar'), findsOneWidget);
      expect(app.server.bodyOf('POST /conversations/c1/messages'), {
        'type': 'IMAGE',
        'imageUrl': 'https://x.test/a.png',
      });
      await tester.tapLabel('Pilih emoji');
      await tester.tapText('🎉');
      expect(find.text('🎉'), findsNWidgets(2));
    });

    testWidgets('orang tua menyetujui jadwal lewat balasan', (tester) async {
      final app = as(UserRole.parent);
      serveChat(app.server, messages: [messageJson('m1', schedule: offerJson)]);
      late String reply;
      app.server.replies['POST /conversations/c1/messages'] = (body) {
        reply = body['text'] as String;
        return (201, messageJson('m2', mine: true, text: reply));
      };
      await app.pump(tester, '/chat/c1');
      expect(find.text('Siap Konfirmasi'), findsOneWidget);
      await tester.tapText('Ubah');
      await tester.tapText('Rabu, 13:00 - 16:00');
      expect(reply, contains('Rabu, 13:00 - 16:00'));
      expect(find.text('Siap Konfirmasi'), findsOneWidget);
      await tester.tapText('Setujui Sesi Ini');
      expect(reply, contains('Selasa, 5 Januari 2027'));
      expect(find.text('Disetujui'), findsOneWidget);
      expect(find.text('Ubah'), findsNothing);
    });

    testWidgets('teacher menawarkan jadwal', (tester) async {
      final app = as(UserRole.teacher);
      serveChat(app.server);
      app.server.replies['POST /conversations/c1/messages'] = (body) =>
          (201, messageJson('m1', mine: true, schedule: (body['schedule'] as Map).cast()));
      await app.pump(tester, '/chat/c1');
      await tester.tapLabel('Lampirkan');
      await tester.tapText('Tawaran jadwal sesi');
      await tester.tapText('Sesi Pendampingan Rutin');
      await tester.tapText('13:00 - 16:00');
      await tester.write('Detail lokasi (opsional), misal SDN Klojen 01', 'SDN Klojen 01');
      await tester.tapText('Kirim Tawaran');
      final schedule = app.server.bodyOf('POST /conversations/c1/messages')['schedule'];
      expect(schedule['title'], 'Sesi Pendampingan Rutin');
      expect(schedule['hours'], '13:00 - 16:00 WIB');
      expect(schedule['place'], 'Sekolah anak · SDN Klojen 01');
      expect(find.text('Menunggu persetujuan orang tua'), findsOneWidget);
    });

    testWidgets('bisukan, laporkan, lalu hapus dari HP ini', (tester) async {
      final app = as(UserRole.parent);
      serveChat(
        app.server,
        threads: [threadJson('c1', 'Nielsen Dave', preview: 'Rahasia')],
        messages: [messageJson('m1', text: 'Rahasia')],
      );
      app.server.replies
        ..['PATCH /conversations/c1/mute'] = ((_) => (200, {'muted': true}))
        ..['POST /content-reports'] = ((_) => (201, {'id': 'r'}));
      await app.pump(tester, '/chat');
      await tester.tapText('Nielsen Dave');
      await tester.tapLabel('Menu lainnya');
      await tester.tapText('Bisukan notifikasi');
      expect(app.server.bodyOf('PATCH /conversations/c1/mute'), {'muted': true});
      await tester.tapText('OK');

      await tester.tapLabel('Menu lainnya');
      expect(find.text('Aktifkan notifikasi'), findsOneWidget);
      await tester.tapText('Laporkan');
      await tester.tapText('Laporkan');
      expect(app.server.bodyOf('POST /content-reports')['targetType'], 'CONVERSATION');
      await tester.tapText('OK');

      await tester.tapLabel('Menu lainnya');
      await tester.tapText('Hapus percakapan');
      await tester.tapText('Hapus');
      expect(find.text('Rahasia'), findsNothing);
      await tester.tapLabel('Kembali');
      expect(find.text('Belum ada pesan'), findsOneWidget);
      // dibuka lagi: pesan lama tetap tersembunyi
      await tester.tapText('Nielsen Dave');
      expect(find.text('Rahasia'), findsNothing);
    });

    testWidgets('profil teacher dibuka dari menu', (tester) async {
      final app = as(UserRole.parent);
      serveParent(app.server);
      serveChat(app.server);
      app.server.replies['GET /teachers/partner-c1'] = (_) =>
          (200, profileJson('partner-c1', 'Nielsen Dave'));
      await app.pump(tester, '/chat/c1');
      await tester.tapLabel('Menu lainnya');
      await tester.tapText('Lihat profil');
      expect(app.path, '/profil-teacher/partner-c1');
    });

    testWidgets('percakapan yang tidak ada', (tester) async {
      final app = as(UserRole.parent);
      serveChat(app.server);
      await app.pump(tester, '/chat/zzz');
      expect(find.text('Percakapan tidak ditemukan'), findsOneWidget);
    });
  });

  for (final location in ['/teacher/chat', '/chat/c1']) {
    testWidgets('$location muat di HP kecil dengan huruf besar', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = as(UserRole.teacher);
      serveChat(
        app.server,
        threads: [threadJson('c1', 'Mama Devi Anggraini Lestari', unread: 12)],
        messages: [
          messageJson('m1', schedule: offerJson, at: DateTime(2026, 8, 10, 9)),
          messageJson('m2', mine: true, schedule: offerJson),
        ],
      );
      await app.pump(tester, location, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      if (location == '/chat/c1') {
        await tester.tapLabel('Pilih emoji');
        await tester.tapLabel('Lampirkan');
        await tester.tapText('Tawaran jadwal sesi');
        expect(tester.takeException(), isNull);
      }
    });
  }
}
