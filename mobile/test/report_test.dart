import 'dart:typed_data';
import 'dart:ui';

import 'package:dubidu/models/report.dart';
import 'package:dubidu/services/pdf.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engagement_fixtures.dart';
import 'helpers.dart';

class _FakeSaver implements PdfSaver {
  final files = <String, Uint8List>{};

  @override
  Future<void> save(Uint8List bytes, String filename) async => files[filename] = bytes;
}

void main() {
  useMemoryStorage();

  group('Growth', () {
    test('rata-rata per minggu, aspek, dan pencapaian', () {
      final growth = Growth.from([
        for (final json in [
          reportJson('d', '2026-11-03'),
          reportJson('c', '2026-11-01', scores: const [3, 3, 3]), // Minggu, masih pekan 26 Okt
          reportJson('b', '2026-10-26', scores: const [4, 4, 4], achievement: null),
          reportJson('a', '2026-10-20', scores: const [3, 4, 2]),
        ])
          SessionReport.fromJson(json),
      ]);
      expect(growth.weeks, [
        (label: '19 Okt', value: 3.0),
        (label: '26 Okt', value: 3.5),
        (label: '2 Nov', value: 4.2),
      ]);
      expect(growth.percent, 40);
      expect(growth.aspects.map((aspect) => (aspect.start, aspect.now, aspect.tone.name)), [
        (3, 4, 'green'),
        (4, 3.5, 'red'),
        (2, 5, 'green'),
      ]);
      expect(growth.milestones.map((milestone) => milestone.date), [
        '3 Nov 2026',
        '1 Nov 2026',
        '20 Okt 2026',
      ]);
    });

    test('hanya enam minggu terakhir', () {
      final growth = Growth.from([
        for (var i = 0; i < 9; i++)
          SessionReport.fromJson(
            reportJson('$i', DateTime(2026, 9, 7 + i * 7).toIso8601String().substring(0, 10)),
          ),
      ]);
      expect(growth.weeks, hasLength(6));
      expect(growth.weeks.last.label, '2 Nov');
    });

    test('tanpa laporan', () => expect(Growth.from(const []).weeks, isEmpty));
  });

  test('PDF berisi beberapa halaman dan simbol di luar huruf dokumen', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = await buildPdf('Report Card Elisya', 'Sesi ke-7', [
      pdfSection('Catatan 🎉', paragraphs: List.filled(80, 'Fokus membaik ✓ – “bagus” sekali.')),
      pdfSection('Aspek', rows: [('Fokus', '4.0 / 5 · Naik')], bullets: ['Kontak mata']),
    ]);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(
      pdfFilename('Report Card Élisya', DateTime(2026, 11, 3)),
      'Dubidu_Report_Card_lisya_2026-11-03.pdf',
    );
  });

  testWidgets('jadwal terbuka di laporan terbaru', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveEngagements(app.server);
    await app.pump(tester, '/jadwal');
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Selasa, 3 November 2026'), findsOneWidget);
    expect(find.text('Sesi #7'), findsOneWidget);

    await tester.tapLabel('Rabu, 4 November 2026');
    expect(find.text('Tidak ada sesi'), findsOneWidget);

    await tester.tapLabel('Bulan sebelumnya');
    expect(find.text('Oktober 2026'), findsOneWidget);
    await tester.tapLabel('Selasa, 27 Oktober 2026, laporan perlu perhatian');
    expect(find.text('Sesi #6'), findsOneWidget);

    // anak lain belum punya laporan → bulan ini
    await tester.tapText('Elisya');
    await tester.tapText('Kiyoko');
    expect(find.text('Tidak ada sesi'), findsOneWidget);
    expect(find.text('Oktober 2026'), findsNothing);
  });

  testWidgets('report card lengkap dan PDF-nya', (tester) async {
    final saver = _FakeSaver();
    final app = TestApp(overrides: [pdfSaverProvider.overrideWithValue(saver)])
      ..signInAs(UserRole.parent);
    serveEngagements(app.server);
    await app.pump(tester, '/jadwal');
    await tester.tapText('Buka Laporan Lengkap');
    expect(app.path, '/report-card/r3');
    expect(find.text('Diverifikasi 3 Nov 2026, 12:30 WIB'), findsOneWidget);
    expect(find.text('Progres Elisya minggu ini: Baik'), findsOneWidget);
    expect(find.textContaining('**', findRichText: true), findsNothing);
    expect(find.bySemanticsLabel('Skor 3 sesi terakhir: 3.0, 3.0, 4.2'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Unduh PDF'), warnIfMissed: false);
      for (var i = 0; i < 50 && saver.files.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    expect(saver.files.keys, ['Dubidu_Report_Card_Elisya_Putri_2026-11-03.pdf']);

    await tester.tapLabel('Lihat foto Foto 2');
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('laporan tanpa catatan dan foto tidak menampilkan kartu kosong', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveEngagements(app.server);
    app.server.replies['GET /reports/r3'] = (_) =>
        (200, reportDetailJson('r3', '2026-11-03', full: false));
    await app.pump(tester, '/report-card/r3');
    expect(find.text('Penilaian Aspek Perkembangan'), findsOneWidget);
    for (final title in ['Yang Meningkat', 'Dokumentasi Sesi', 'Catatan dari Nielsen']) {
      expect(find.text(title), findsNothing);
    }
  });

  testWidgets('growth timeline untuk anak yang dipilih', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveEngagements(app.server);
    await app.pump(tester, '/growth-timeline?anak=c1');
    expect(find.text('+40%'), findsOneWidget);
    expect(find.text('Momen Penting'), findsOneWidget);
    await tester.tapText('Elisya');
    await tester.tapText('Kiyoko');
    expect(find.text('Belum ada data perkembangan'), findsOneWidget);
  });

  group('ulasan', () {
    Future<TestApp> open(WidgetTester tester, {bool reward = true}) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveEngagements(app.server);
      app.server.replies['POST /reviews'] = (_) => (201, {'id': 'x'});
      if (reward) {
        app.server.replies['POST /missions/m-review/claim'] = (_) => (
          200,
          {
            'mission': {'id': 'm-review', 'reward': 50},
            'points': 1300,
          },
        );
      }
      await app.pump(tester, '/jadwal');
      await tester.tapText('Buka Laporan Lengkap');
      await tester.tapText('Beri Ulasan');
      return app;
    }

    testWidgets('terkirim untuk teacher di laporan, lalu dapat ikan', (tester) async {
      final app = await open(tester);
      await tester.tapText('Kirim Ulasan'); // belum ada bintang
      expect(app.server.routes, isNot(contains('POST /reviews')));
      await tester.tapLabel('4 bintang');
      expect(find.text('Sangat baik'), findsOneWidget);
      await tester.tapText('Kreatif');
      await tester.tapText('Sabar');
      await tester.write(
        'Contoh: Nielsen Dave sabar sekali, anak jadi lebih fokus di kelas...',
        'Terima kasih!',
      );
      await tester.tap(find.text('Kirim Ulasan'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      expect(app.server.bodyOf('POST /reviews'), {
        'targetUserId': 't9',
        'rating': 4,
        'comment': 'Sabar, Kreatif. Terima kasih!',
      });
      expect(find.text('Terima kasih atas ulasannya!'), findsOneWidget);
      expect(app.path, '/report-card/r3');
      await tester.pumpAndSettle();
    });

    testWidgets('hadiah hari ini sudah diambil', (tester) async {
      final app = await open(tester, reward: false);
      await tester.tapLabel('5 bintang');
      await tester.tapText('Kirim Ulasan');
      expect(app.server.bodyOf('POST /reviews'), {'targetUserId': 't9', 'rating': 5});
      expect(find.text('Ulasan terkirim'), findsOneWidget);
    });

    testWidgets('gagal terkirim: isian tetap ada', (tester) async {
      final app = await open(tester);
      app.server.replies['POST /reviews'] = (_) => (403, {'error': 'Belum ada kontrak.'});
      await tester.tapLabel('5 bintang');
      await tester.tapText('Kirim Ulasan');
      expect(find.text('Ulasan belum terkirim'), findsOneWidget);
      expect(find.text('Luar biasa!'), findsOneWidget);
      expect(app.server.routes, isNot(contains('POST /missions/m-review/claim')));
    });
  });

  // teks 1,4x di HP sempit: gagal kalau ada yang meluber
  for (final path in [
    '/jadwal',
    '/riwayat',
    '/kontrak/e1',
    '/report-card/r3',
    '/growth-timeline',
    '/beri-ulasan',
  ]) {
    testWidgets('$path muat di layar kecil dengan teks besar', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = TestApp()..signInAs(UserRole.parent);
      serveEngagements(app.server);
      await app.pump(tester, path, size: const Size(320, 4000));
      expect(app.path, path);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('kalender laporan, timeline, dan ulasan khusus orang tua', (tester) async {
    final app = TestApp()..signInAs(UserRole.teacher);
    for (final path in ['/report-card', '/growth-timeline', '/beri-ulasan']) {
      await app.pump(tester, path);
      expect(app.path, '/teacher/beranda');
    }
  });
}
