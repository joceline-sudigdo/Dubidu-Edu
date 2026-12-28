import 'package:dubidu/screens/account/help_screen.dart';
import 'package:dubidu/services/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'account_fixtures.dart';
import 'helpers.dart';

void main() {
  useMemoryStorage();

  group('profil', () {
    testWidgets('menampilkan data akun, anak, dan langganan', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server);
      await app.pump(tester, '/profil');
      expect(find.text('Devi Lestari'), findsOneWidget);
      expect(find.text('Terverifikasi'), findsOneWidget);
      expect(find.text('Orang tua dari Elisya'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('Didampingi Nielsen Dave'), findsOneWidget);
      expect(find.text('devi@contoh.com'), findsOneWidget);
      expect(find.textContaining('2026'), findsOneWidget);
      expect(find.text('Paket Gratis'), findsOneWidget);

      await tester.tapText('Laporan Observasi Psikolog');
      expect(app.path, '/observasi');
    });

    testWidgets('pengguna Plus melihat paketnya; tanpa KTP tidak ada tanda verifikasi', (
      tester,
    ) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server, plus: true, verified: false);
      await app.pump(tester, '/profil');
      expect(find.text('Terverifikasi'), findsNothing);
      expect(find.text('Tahunan'), findsOneWidget);
      expect(find.text('Kelola'), findsOneWidget);
    });

    testWidgets('ganti email butuh format benar dan kata sandi', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server);
      await app.pump(tester, '/profil');
      await tester.tapText('Edit');
      await tester.tapText('Ubah email');
      await tester.fill('Email baru', '081299998888');
      await tester.tapText('Lanjut');
      expect(find.textContaining('Format email belum benar'), findsOneWidget);
      await tester.fill('Email baru', 'baru@contoh.com');
      await tester.tapText('Lanjut');

      await tester.fill('Kata sandi saat ini', 'salah');
      await tester.tapText('Simpan');
      expect(find.text('Kata sandi salah.'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.text('devi@contoh.com'), findsOneWidget);

      await tester.tapText('devi@contoh.com');
      await tester.fill('Email baru', 'baru@contoh.com');
      await tester.tapText('Lanjut');
      await tester.fill('Kata sandi saat ini', 'benar123');
      await tester.tapText('Simpan');
      expect(find.text('Email berhasil diganti'), findsOneWidget);
      await tester.tapText('OK');
      expect(find.text('baru@contoh.com'), findsOneWidget);
      expect(app.container.read(sessionProvider)!.email, 'baru@contoh.com');
    });

    testWidgets('ganti domisili dan foto', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server);
      app.server.replies['POST /uploads?folder=avatar'] = (_) =>
          (201, {'url': 'https://contoh.com/baru.png'});
      await app.pump(tester, '/profil');
      await tester.tapText('Edit');
      await tester.tapText('Ubah domisili');
      await tester.fill('Domisili', 'Batu');
      await tester.tapText('Simpan');
      await tester.tapText('OK');
      expect(find.text('Batu'), findsOneWidget);

      await tester.tapLabel('Ubah foto');
      expect(find.text('Foto berhasil diganti'), findsOneWidget);
      expect(app.server.bodyOf('PATCH /auth/me'), {'avatarUrl': 'https://contoh.com/baru.png'});
    });
  });

  group('pengaturan', () {
    testWidgets('pilihan notifikasi tersimpan, dan kembali kalau gagal', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server);
      app.server.replies['PATCH /auth/me/settings'] = (body) => (200, {...settingsJson, ...body});
      await app.pump(tester, '/pengaturan');
      bool on(int index) => tester.widget<Switch>(find.byType(Switch).at(index)).value;
      expect([for (var i = 0; i < 4; i++) on(i)], [true, true, true, false]);

      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      expect(on(1), isFalse);
      expect(app.server.bodyOf('PATCH /auth/me/settings'), {'notifChat': false});

      app.server.replies['PATCH /auth/me/settings'] = (_) => (400, {'error': 'Gagal.'});
      await tester.tap(find.byType(Switch).at(3));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan belum tersimpan'), findsOneWidget);
      await tester.tapText('OK');
      expect(on(3), isFalse);
    });

    testWidgets('keluar kembali ke halaman login', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server);
      await app.pump(tester, '/pengaturan');
      await tester.tapText('Keluar');
      await tester.tapText('Keluar');
      expect(app.path, '/login');
      expect(app.tokens.token, isNull);
    });

    testWidgets('hapus akun hanya setelah mengetik HAPUS', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveAccount(app.server);
      app.server.replies['DELETE /auth/me'] = (_) => (200, null);
      await app.pump(tester, '/pengaturan');
      await tester.tapText('Hapus akun');
      await tester.tapText('Lanjutkan');
      await tester.fill('Konfirmasi', 'ya');
      await tester.tapText('Hapus akun');
      expect(find.text('Ketik HAPUS untuk melanjutkan.'), findsOneWidget);
      expect(app.server.routes, isNot(contains('DELETE /auth/me')));

      await tester.fill('Konfirmasi', 'hapus');
      await tester.tapText('Hapus akun');
      expect(app.server.bodyOf('DELETE /auth/me'), {'confirm': 'HAPUS'});
      await tester.tapText('OK');
      expect(app.path, '/login');
    });

    testWidgets('psikolog tidak melihat Plus dan rewards', (tester) async {
      final app = TestApp()..signInAs(UserRole.psychologist);
      serveAccount(app.server);
      await app.pump(tester, '/pengaturan');
      expect(find.text('Dubidu Plus'), findsNothing);
      expect(find.text('Rekening pencairan'), findsOneWidget);
    });
  });

  testWidgets('pusat bantuan: pertanyaan dari server, pencarian, dan email', (tester) async {
    final opened = <Uri>[];
    final app = TestApp(
      overrides: [
        openUrlProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return false; // tidak ada aplikasi email
        }),
      ],
    )..signInAs(UserRole.parent);
    app.server.replies['GET /content/faqs'] = (_) => (
      200,
      {
        'value': [
          {'question': 'Apa itu ikan?', 'answer': 'Poin di Dubidu.'},
          {'question': 'Bagaimana membatalkan?', 'answer': 'Hubungi kami.'},
        ],
      },
    );
    await app.pump(tester, '/bantuan');
    expect(find.text('Poin di Dubidu.'), findsOneWidget);
    await tester.tapText('Bagaimana membatalkan?');
    expect(find.text('Poin di Dubidu.'), findsNothing);
    expect(find.text('Hubungi kami.'), findsOneWidget);

    await tester.write('Cari pertanyaan...', 'ikan');
    expect(find.text('Bagaimana membatalkan?'), findsNothing);
    await tester.write('Cari pertanyaan...', 'xyz');
    expect(find.text('Belum ada jawaban untuk pencarian ini.'), findsOneWidget);

    await tester.tapText('Kirim Email ke Tim Dubidu');
    expect(opened.single.toString(), 'mailto:dubidu.ed@gmail.com');
    expect(find.text('Aplikasi email tidak ditemukan'), findsOneWidget);
  });

  testWidgets('metode pembayaran hanya menyimpan 4 angka terakhir', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    await app.pump(tester, '/metode-pembayaran');
    expect(find.text('Belum ada yang tersimpan.'), findsOneWidget);
    Future<void> add(String type, String label, String number) async {
      await tester.tapText('Tambah Metode');
      await tester.tapText(type);
      await tester.fill(label, number);
      await tester.tapText('Simpan');
    }

    await add('GoPay', 'Nomor HP GoPay', '123');
    expect(find.textContaining('Nomor belum valid'), findsOneWidget);
    await tester.fill('Nomor HP GoPay', '0812 3456 7890');
    await tester.tapText('Simpan');
    await tester.tapText('OK');
    expect(find.text('•••• 7890'), findsOneWidget);
    await add('OVO', 'Nomor HP OVO', '081200001111');
    await tester.tapText('OK');
    expect(find.text('Utama'), findsOneWidget);

    await tester.tapText('OVO');
    await tester.tapText('Jadikan utama');
    expect(
      tester.getTopLeft(find.text('OVO')).dy,
      lessThan(tester.getTopLeft(find.text('GoPay')).dy),
    );
    await tester.tapText('OVO');
    await tester.tapText('Hapus');
    await tester.tapText('Hapus');
    expect(find.text('OVO'), findsNothing);
  });
}
