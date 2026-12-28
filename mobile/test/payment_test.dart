import 'dart:typed_data';
import 'dart:ui';

import 'package:dubidu/services/pdf.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:dubidu/widgets/qr_code.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'parent_fixtures.dart';
import 'payment_fixtures.dart';

class _FakeSaver implements PdfSaver {
  final files = <String, Uint8List>{};

  @override
  Future<void> save(Uint8List bytes, String filename) async => files[filename] = bytes;
}

void main() {
  useMemoryStorage();

  bool enabled(WidgetTester tester, String title) =>
      tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, title)).onPressed != null;

  group('Dubidu Plus', () {
    testWidgets('berlangganan membuat tagihan lalu membuka pembayarannya', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      servePlus(app.server);
      servePayment(app.server);
      app.server.replies['POST /subscription'] = (_) =>
          (201, {'subscription': <String, dynamic>{}, 'payment': paymentJson()});
      await app.pump(tester, '/plus');
      expect(find.text('Langganan Rp590.000'), findsOneWidget);
      expect(find.text('Berhenti langganan'), findsNothing);

      await tester.tapText('Bulanan');
      await tester.tapText('Langganan Rp59.000');
      expect(app.server.bodyOf('POST /subscription'), {'plan': 'MONTHLY'});
      expect(app.path, '/pembayaran/p1');
      expect(find.text('Rp590.123'), findsOneWidget);
    });

    testWidgets('pengguna Plus bisa ganti paket dan melihat akhir masa aktif', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      servePlus(app.server, plan: 'MONTHLY');
      await app.pump(tester, '/plus');
      expect(find.text('KAMU PENGGUNA PLUS'), findsOneWidget);
      expect(enabled(tester, 'Paket Aktif'), isFalse);
      await tester.tapText('Tahunan');
      expect(enabled(tester, 'Ganti ke Tahunan'), isTrue);

      await tester.tapText('Berhenti langganan');
      expect(find.textContaining('tetap aktif sampai 28 Jan 2027'), findsOneWidget);
      await tester.tapText('OK');
      expect(app.server.routes, isNot(contains('DELETE /subscription')));
    });

    testWidgets('akun demo bisa berhenti langsung', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      app.container
          .read(sessionProvider.notifier)
          .set(Session.fromUser({...userJson(UserRole.parent), 'isDemo': true})!);
      servePlus(app.server, plan: 'YEARLY');
      app.server.replies['DELETE /subscription'] = (_) {
        servePlus(app.server);
        return (200, {'active': false});
      };
      await app.pump(tester, '/plus');
      await tester.tapText('Berhenti langganan');
      await tester.tapText('Berhenti sekarang');
      expect(find.text('Langganan dihentikan'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.text('Langganan Rp590.000'), findsOneWidget);
    });

    testWidgets('isi untuk teacher dan psikolog', (tester) async {
      final app = TestApp()..signInAs(UserRole.teacher);
      servePlus(app.server);
      await app.pump(tester, '/plus');
      expect(find.text('Komisi lebih rendah'), findsOneWidget);
      expect(find.text('Langganan Rp490.000'), findsOneWidget);

      app.signInAs(UserRole.psychologist);
      await tester.pumpAndSettle();
      expect(find.text('Khusus orang tua & teacher'), findsOneWidget);
    });
  });

  group('Pembayaran', () {
    testWidgets('salin nominal, pilih rekening, lalu kirim bukti', (tester) async {
      final clipboard = tester.watchClipboard();
      final app = TestApp()..signInAs(UserRole.parent);
      servePayment(app.server);
      await app.pump(tester, '/pembayaran/p1');
      expect(find.byType(QrCode), findsOneWidget);
      expect(find.text('Nominal Rp590.123 terisi otomatis'), findsOneWidget);
      expect(enabled(tester, 'Kirim Bukti Transfer'), isFalse);

      await tester.tapLabel('Salin nominal');
      expect(clipboard.last, '590123');
      expect(find.text('Disalin'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Disalin'), findsNothing);

      await tester.tapText('Transfer BCA');
      expect(find.byType(QrCode), findsNothing);
      expect(find.text('Tulis nomor invoice di berita transfer.'), findsOneWidget);
      await tester.tapLabel('Salin nomor rekening');
      expect(clipboard.last, '0123456789');

      await tester.tapText('Ketuk untuk memilih screenshot / foto bukti transfer');
      await tester.fill('Nama pemilik akun pengirim', ' ');
      expect(enabled(tester, 'Kirim Bukti Transfer'), isFalse);
      await tester.fill('Nama pemilik akun pengirim', ' Devi L ');
      await tester.tapText('Kirim Bukti Transfer');
      expect(app.server.bodyOf('POST /payments/p1/proof'), {
        'methodId': 'm2',
        'proofUrl': 'https://file.test/bukti.png',
        'senderName': 'Devi L',
      });
      expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
    });

    testWidgets('menunggu konfirmasi: cek manual dan otomatis', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveParent(app.server);
      servePayment(app.server, status: 'VERIFYING');
      await app.pump(tester, '/pembayaran/p1');
      await tester.tapText('Cek Status');
      expect(find.text('Masih dicek admin'), findsOneWidget);
      await tester.tapText('OK');

      servePayment(app.server, status: 'PAID');
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
      expect(find.text('DUB-ABC123'), findsOneWidget);

      await tester.tapText('Selesai');
      expect(app.path, '/beranda');
    });

    testWidgets('bukti ditolak dan waktu habis', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      servePayment(
        app.server,
        rejectReason: 'Nominal tidak sesuai.',
        expiresAt: DateTime.now().add(const Duration(seconds: 20)),
      );
      await app.pump(tester, '/pembayaran/p1');
      expect(
        find.text(
          'Bukti sebelumnya ditolak: Nominal tidak sesuai. Silakan unggah ulang bukti yang benar.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Bayar dalam 00:'), findsOneWidget);

      app.server.replies['POST /payments/p1/checkout'] = (_) {
        servePayment(app.server, status: 'EXPIRED');
        return (410, {'error': 'Batas waktu pembayaran sudah lewat, silakan pesan ulang'});
      };
      await tester.pump(const Duration(seconds: 25));
      await tester.pumpAndSettle();
      expect(find.textContaining('Silakan pesan ulang.'), findsOneWidget);
    });

    testWidgets('server demo langsung melunasi', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      servePayment(app.server);
      app.server.replies
        ..['POST /payments/p1/checkout'] = ((_) => (200, {'mode': 'mock', 'paymentId': 'p1'}))
        ..['POST /payments/p1/pay'] = (_) {
          servePayment(app.server, status: 'PAID');
          return (200, paymentJson(status: 'PAID'));
        };
      await app.pump(tester, '/pembayaran/p1');
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
    });

    testWidgets('bukti gagal terkirim tetap tersimpan di formulir', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      servePayment(app.server);
      app.server.replies['POST /payments/p1/proof'] = (_) => (500, {'error': 'Server sibuk'});
      await app.pump(tester, '/pembayaran/p1');
      await tester.tapText('Ketuk untuk memilih screenshot / foto bukti transfer');
      await tester.tapText('Kirim Bukti Transfer');
      expect(find.text('Bukti belum terkirim'), findsOneWidget);
      await tester.tapText('OK');
      expect(enabled(tester, 'Kirim Bukti Transfer'), isTrue);
    });

    testWidgets('tagihan orang lain', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      await app.pump(tester, '/pembayaran/x');
      expect(find.text('Tagihan tidak ditemukan'), findsOneWidget);
    });
  });

  testWidgets('riwayat transaksi: total, saringan, dan bukti PDF', (tester) async {
    final saver = _FakeSaver();
    final app = TestApp(overrides: [pdfSaverProvider.overrideWithValue(saver)])
      ..signInAs(UserRole.parent);
    serveTransactions(app.server);
    await app.pump(tester, '/riwayat-transaksi');
    expect(find.text('Rp150.000'), findsOneWidget); // yang masih diproses tidak dihitung
    expect(find.text('3 transaksi tercatat'), findsOneWidget);

    await tester.tapText('Masuk');
    expect(find.text('Dubidu Plus'), findsNothing);
    expect(find.text('+Rp90.000'), findsOneWidget);

    await tester.tapText('Keluar');
    await tester.tapText('Konsultasi Psikolog');
    expect(find.textContaining('-Rp150.000 · Berhasil'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Unduh bukti'), warnIfMissed: false);
      await tester.pump();
      for (var i = 0; i < 50 && saver.files.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 100));
      }
    });
    expect(saver.files.keys.single, startsWith('Dubidu_Bukti_Transaksi_Konsultasi_Psikolog_'));

    app.signInAs(UserRole.psychologist);
    await tester.pumpAndSettle();
    expect(find.text('Total dana diterima'), findsOneWidget);
    expect(find.text('Rp90.000'), findsOneWidget);
  });

  for (final (size, scale) in const [(Size(320, 640), 1.0), (Size(390, 844), 1.4)]) {
    testWidgets('muat di layar ${size.width} dengan huruf ${scale}x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = TestApp()..signInAs(UserRole.parent);
      servePlus(app.server, plan: 'YEARLY');
      serveTransactions(app.server);
      servePayment(app.server, rejectReason: 'Buram');
      await app.pump(tester, '/plus', size: size);
      for (final path in ['/riwayat-transaksi', '/pembayaran/p1']) {
        app.go(path);
        await tester.pumpAndSettle();
      }
      await tester.tapText('Transfer BCA');
    });
  }
}
