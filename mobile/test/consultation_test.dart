import 'dart:typed_data';
import 'dart:ui';

import 'package:dubidu/services/pdf.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:flutter_test/flutter_test.dart';

import 'consultation_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';
import 'payment_fixtures.dart';
import 'social_fixtures.dart';

class _FakeSaver implements PdfSaver {
  final files = <String, Uint8List>{};

  @override
  Future<void> save(Uint8List bytes, String filename) async => files[filename] = bytes;
}

void main() {
  useMemoryStorage();

  bool enabled(WidgetTester tester, String title) =>
      tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, title)).onPressed != null;

  group('daftar psikolog', () {
    double top(WidgetTester tester, String name) => tester.getTopLeft(find.text(name)).dy;

    testWidgets('urutan, saringan, dan pencarian', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server);
      serveConsultations(app.server);
      await app.pump(tester, '/konsultasi');
      expect(find.text('Ditemukan 3 Psikolog Tersertifikasi'), findsOneWidget);
      expect(top(tester, 'Citra Dewi, M.Psi'), lessThan(top(tester, 'Bagus Pratama, M.Psi')));

      await tester.tapText('Rating Tertinggi');
      expect(top(tester, 'Bagus Pratama, M.Psi'), lessThan(top(tester, 'Amanda Putri, M.Psi')));
      expect(find.text('Rp162.000'), findsOneWidget);

      final filter = find.text('Autisme').first; // bukan label di kartu
      await tester.ensureVisible(filter);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(filter));
      await tester.pumpAndSettle();
      expect(find.text('Ditemukan 1 Psikolog Tersertifikasi'), findsOneWidget);
      await tester.write('Cari psikolog atau spesialisasi...', 'amanda');
      expect(find.text('Belum ada psikolog yang cocok dengan pencarianmu.'), findsOneWidget);
    });

    testWidgets('harga Plus dan favorit', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server, plus: true);
      serveConsultations(app.server);
      app.server.replies['PUT /favorites/psychologists/p1'] = (_) => (200, {'ok': true});
      await app.pump(tester, '/konsultasi');
      expect(find.text('Diskon Plus aktif'), findsOneWidget);
      expect(find.text('Rp160.000'), findsOneWidget); // 200.000 - 20%
      expect(find.text('-30%'), findsOneWidget); // 10% + 20%

      await tester.tap(find.bySemanticsLabel('Tambah ke favorit').first);
      await tester.pumpAndSettle();
      expect(app.server.routes, contains('PUT /favorites/psychologists/p1'));
      expect(find.bySemanticsLabel('Hapus dari favorit'), findsOneWidget);
    });
  });

  group('pesan konsultasi', () {
    testWidgets('memilih jadwal lalu membayar', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server);
      serveConsultations(app.server, percent: 20);
      servePayment(app.server);
      await app.pump(tester, '/konsultasi');
      await tester.tapText('Booking');
      expect(app.path, startsWith('/pesan-konsultasi/'));

      app.go('/pesan-konsultasi/p1');
      await tester.pumpAndSettle();
      expect(find.text('Rp160.000'), findsNWidgets(2)); // rincian dan tombol bawah
      expect(find.text('Desember 2026'), findsOneWidget);

      await tester.tapLabel('Selasa, 29 Desember 2026, penuh atau libur');
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.bySemanticsLabel('10:00'), findsOneWidget); // masih hari Rabu
      await tester.tapText('Chat');
      await tester.tapLabel('13:00');
      await tester.fill('Catatan untuk Amanda Putri', '  Sulit tidur ');
      await tester.tapText('Lanjut Bayar');
      expect(app.server.bodyOf('POST /consultations'), {
        'psychologistId': 'p1',
        'slotId': '2026-12-30 13:00',
        'type': 'CHAT',
        'childId': 'c1',
        'complaint': 'Sulit tidur',
      });
      expect(app.path, '/pembayaran/p1');
    });

    testWidgets('jam yang direbut orang lain tidak diganti diam-diam', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server);
      serveConsultations(app.server);
      await app.pump(tester, '/pesan-konsultasi/p1');
      app.server.replies['POST /consultations']!({'slotId': '2026-12-30 10:00'});
      await tester.tapText('Lanjut Bayar');
      expect(find.text('Jadwal ini baru saja dipesan orang lain.'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.bySemanticsLabel('10:00, penuh'), findsOneWidget);
      expect(enabled(tester, 'Lanjut Bayar'), isFalse);
      await tester.tapLabel('15:00');
      expect(enabled(tester, 'Lanjut Bayar'), isTrue);
    });

    testWidgets('bisa memilih anak kalau lebih dari satu', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server, children: [childJson('c1', 'Elisya'), childJson('c2', 'Bima')]);
      serveConsultations(app.server);
      servePayment(app.server);
      await app.pump(tester, '/pesan-konsultasi/p1');
      await tester.tapText('Elisya');
      await tester.tapText('Bima');
      await tester.tapText('Lanjut Bayar');
      expect(app.server.bodyOf('POST /consultations')['childId'], 'c2');
    });

    testWidgets('muat di layar sempit', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server);
      serveConsultations(app.server, percent: 20);
      await app.pump(tester, '/pesan-konsultasi/p1', size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      app.go('/konsultasi');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('laporan observasi', () {
    testWidgets('daftar, tanda baru, dan isi laporan', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server);
      serveObservations(app.server, [
        consultationJson('k1'),
        consultationJson('k2', observation: null),
      ]);
      await app.pump(tester, '/observasi');
      expect(find.text('Baru'), findsOneWidget);
      expect(find.text('3 rekomendasi'), findsOneWidget);
      await tester.tapText('Baca laporan');
      expect(app.path, '/observasi/k1');
      expect(find.text('Sering tantrum saat bel berbunyi'), findsOneWidget);
      expect(find.text('Kurangi gula'), findsOneWidget);
      expect(find.text('Evaluasi lagi bulan depan'), findsOneWidget);
      expect(enabled(tester, 'Bagikan ke Teacher'), isFalse); // belum ada teacher

      await tester.tapLabel('Kembali');
      expect(find.text('Baru'), findsNothing);
      await tester.tapText('Baca laporan');
      await tester.tapText('Cari shadow teacher');
      expect(app.path, '/cari-teacher');
    });

    testWidgets('dibagikan ke teacher lewat chat', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveObservations(app.server, [consultationJson('k1')]);
      serveChat(app.server);
      app.server.replies['POST /conversations/c1/messages'] = (_) => (201, <String, dynamic>{});
      await app.pump(tester, '/observasi/k1');
      await tester.tapText('Bagikan ke Teacher');
      await tester.tapText('Nielsen Dave');
      final text = app.server.bodyOf('POST /conversations/c1/messages')['text'] as String;
      expect(text, contains('untuk Elisya (12 Des 2026)'));
      expect(text, contains('Terapi wicara'));
      await tester.tapText('Buka chat');
      expect(app.path, '/chat/c1');
    });

    testWidgets('diunduh sebagai PDF', (tester) async {
      final saver = _FakeSaver();
      final app = TestApp(overrides: [pdfSaverProvider.overrideWithValue(saver)])
        ..signInAs(UserRole.parent);
      serveObservations(app.server, [consultationJson('k1')]);
      await app.pump(tester, '/observasi/k1');
      await tester.runAsync(() async {
        await tester.tapAt(tester.getCenter(find.text('Unduh PDF')));
        for (var i = 0; i < 50 && saver.files.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      });
      await tester.pumpAndSettle();
      expect(saver.files.keys.single, startsWith('Dubidu_Laporan_Observasi_Elisya_'));
    });

    testWidgets('sesi yang belum ada hasilnya', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveObservations(app.server, [consultationJson('k2', observation: null)]);
      await app.pump(tester, '/konsultasi/k2');
      expect(app.path, '/observasi/k2');
      expect(find.textContaining('Laporan belum tersedia'), findsOneWidget);
    });
  });
}
