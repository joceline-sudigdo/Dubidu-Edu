import 'package:dubidu/services/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  useMemoryStorage();

  Future<void> fillAccount(WidgetTester tester) async {
    await tester.fill('Nama Lengkap', 'Devi Lestari');
    await tester.fill('Email atau nomor HP', 'devi@email.com');
    await tester.fill('Kata Sandi', 'rahasia123');
    await tester.fill('Konfirmasi Kata Sandi', 'rahasia123');
  }

  Future<void> fillIdentity(WidgetTester tester) async {
    // gambar dibaca di luar waktu tes
    await tester.tapText('Ketuk untuk unggah foto KTP');
    await tester.fill('Domisili', 'Malang, Jawa Timur');
    await tester.tapText('Next');
  }

  Future<void> toChildNeeds(WidgetTester tester, TestApp app) async {
    await app.pump(tester, '/login');
    await tester.tapText('Daftar di sini');
    await fillAccount(tester);
    final box = find.bySemanticsLabel('Setujui Syarat & Ketentuan dan Kebijakan Privasi');
    await tester.ensureVisible(box);
    await tester.tap(box);
    await tester.tapText('Next');
    expect(app.path, '/parent/identity');
    await fillIdentity(tester);

    expect(find.text('Data Anak'), findsOneWidget);
    await tester.fill('Nama Anak', 'Bima Putra');
    await tester.tapText('Pilih tanggal lahir');
    await tester.tapText('2019');
    await tester.tapText('15');
    await tester.tapText('OKE');
    await tester.tapText('Laki-laki');
    await tester.tapText('SD');
    await tester.fill('Domisili Anak', 'Malang');
    await tester.tapText('Next');
    expect(find.text('Kebutuhan Anak'), findsOneWidget);
  }

  TestApp parentServer() {
    final app = TestApp();
    app.server.replies
      ..['POST /auth/check-contact'] = ((_) => (200, {'available': true}))
      ..['POST /auth/register'] = ((_) => (
        201,
        {
          'token': 'token',
          'user': userJson(UserRole.parent),
          'children': [
            {'id': 'c1'},
          ],
        },
      ))
      ..['POST /uploads?folder=ktp'] = ((_) => (201, {'url': 'https://file/ktp'}))
      ..['POST /uploads?folder=rekam-medis'] = ((_) => (201, {'url': 'https://file/rm'}))
      ..['PATCH /auth/me'] = ((_) => (200, {}))
      ..['PATCH /children/c1'] = ((_) => (200, {}));
    return app;
  }

  testWidgets('orang tua mendaftar sampai beranda', (tester) async {
    final app = parentServer();
    await toChildNeeds(tester, app);
    await tester.tapText('Selesai');
    expect(find.textContaining('Pilih minimal satu kondisi anak'), findsOneWidget);

    await tester.tapText('Speech delay');
    await tester.tapText('Sosial');
    await tester.tapText('Kurang kontak mata');
    await tester.tapText('Ketuk untuk unggah rekam medis');
    await tester.tapText('Selesai');

    final body = app.server.bodyOf('POST /auth/register');
    expect(body['role'], 'PARENT');
    expect(body['domicile'], 'Malang, Jawa Timur');
    expect(body['child'], {
      'name': 'Bima',
      'fullName': 'Bima Putra',
      'birthDate': matches(RegExp(r'^2019-\d\d-15$')),
      'gender': 'MALE',
      'schoolLevel': 'SD',
      'domicile': 'Malang',
      'conditions': ['Speech delay', 'Kurang kontak mata'],
    });
    expect(app.server.bodyOf('PATCH /auth/me'), {'ktpUrl': 'https://file/ktp'});
    expect(app.server.bodyOf('PATCH /children/c1'), {'medicalRecordUrl': 'https://file/rm'});
    expect(app.path, '/beranda');
  });

  testWidgets('orang tua yang belum tahu kondisi anak diarahkan ke psikolog', (tester) async {
    final app = parentServer();
    await toChildNeeds(tester, app);
    await tester.tapText('Konsultasi ke Psikolog');
    await tester.tapText('Selesai & Pilih Psikolog');
    expect(find.text('Konsultasi Psikolog'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(app.path, '/beranda');
  });

  testWidgets('kontak ternyata sudah terdaftar → kembali ke layar akun', (tester) async {
    final app = parentServer();
    app.server.replies
      ..['POST /auth/register'] = ((_) => (409, {'error': 'Email sudah terdaftar.'}))
      ..['POST /auth/login'] = ((_) => (401, {'error': 'Kata sandi salah.'}));
    await toChildNeeds(tester, app);
    await tester.tapText('Speech delay');
    await tester.tapText('Selesai');
    expect(find.text('Buat akun baru'), findsOneWidget);
    expect(find.text('Email sudah terdaftar.'), findsOneWidget);
  });

  testWidgets('kirim ulang setelah koneksi putus memakai akun yang sudah jadi', (tester) async {
    final app = parentServer();
    app.server.replies
      ..['POST /auth/register'] = ((_) => (409, {'error': 'Email sudah terdaftar.'}))
      ..['POST /auth/login'] = ((_) => (200, {'token': 'token', 'user': userJson(UserRole.parent)}))
      ..['GET /children'] = ((_) => (
        200,
        [
          {'id': 'c1'},
        ],
      ));
    await toChildNeeds(tester, app);
    await tester.tapText('Speech delay');
    await tester.tapText('Ketuk untuk unggah rekam medis');
    await tester.tapText('Selesai');
    expect(app.path, '/beranda');
    expect(app.server.routes, contains('PATCH /children/c1'));
  });

  testWidgets('kolom kosong dan kontak terpakai diberi tahu di layar akun', (tester) async {
    final app = TestApp();
    app.server.replies['POST /auth/check-contact'] = (_) =>
        (200, {'available': false, 'message': 'Email sudah terdaftar, silakan login.'});
    await app.pump(tester, '/register');
    await tester.tapText('Next');
    for (final text in [
      'Nama lengkap wajib diisi.',
      'Email atau nomor HP wajib diisi.',
      'Kata sandi minimal 8 karakter.',
      'Ulangi kata sandi.',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.textContaining('Setujui Syarat'), findsOneWidget);
    expect(app.server.routes, isNot(contains('POST /auth/check-contact')));

    await fillAccount(tester);
    await tester.tapText('Shadow Teacher');
    await tester.tapText('Next');
    expect(find.text('Email sudah terdaftar, silakan login.'), findsOneWidget);
  });

  testWidgets('shadow teacher mendaftar sampai terkirim', (tester) async {
    final app = TestApp();
    app.server.replies
      ..['POST /auth/check-contact'] = ((_) => (200, {'available': true}))
      ..['POST /auth/register'] = ((_) =>
          (201, {'token': 'token', 'user': userJson(UserRole.teacher), 'children': <Object>[]}))
      ..['PATCH /teachers/me'] = ((_) => (200, {}))
      ..['POST /teachers/me/documents'] = ((_) => (201, {}));
    for (final folder in ['ktp', 'ijazah', 'sertifikat', 'cv']) {
      app.server.replies['POST /uploads?folder=$folder'] = (_) => (201, {'url': folder});
    }
    await app.pump(tester, '/register');
    await tester.tapText('Shadow Teacher');
    await fillAccount(tester);
    await tester.tapText('Next');
    expect(app.path, '/daftar-teacher/syarat');

    // tombol baru aktif setelah dibaca sampai akhir dan disetujui
    expect(find.text('Gulir sampai akhir untuk melanjutkan'), findsOneWidget);
    await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -9000));
    await tester.pumpAndSettle();
    await tester.tapText('Setuju & Lanjut Daftar');
    expect(app.path, '/daftar-teacher/syarat');
    final agree = find.textContaining('Saya sudah membaca dan menyetujui');
    await tester.ensureVisible(agree);
    await tester.tapAt(tester.getCenter(agree));
    await tester.tapText('Setuju & Lanjut Daftar');

    await fillIdentity(tester);
    await tester.tapText('S1');
    await tester.fill('Institusi / Universitas', 'Universitas Negeri Malang');
    await tester.fill('Jurusan', 'PLB');
    await tester.tapText('Ketuk untuk unggah ijazah');
    await tester.tapText('Next');

    await tester.tapText('3-5 tahun');
    await tester.tapText('Speech delay');
    await tester.tapText('Ketuk untuk unggah CV / portofolio');
    await tester.fill('Bio Singkat', 'Terlalu pendek');
    await tester.tapText('Next');
    expect(find.textContaining('minimal 20 karakter (sekarang 14)'), findsOneWidget);
    await tester.fill('Bio Singkat', 'Saya sabar mendampingi anak di kelas.');
    await tester.tapText('Next');

    await tester.tapText('Setujui semua');
    await tester.tapText('Kirim Pendaftaran');
    expect(find.text('Pendaftaran terkirim!'), findsOneWidget);
    expect(app.server.bodyOf('PATCH /teachers/me'), {
      'education': 'S1 · PLB · Universitas Negeri Malang',
      'experienceYears': 3,
      'about': 'Saya sabar mendampingi anak di kelas.',
      'specializations': ['Speech delay'],
    });
    expect(
      [
        for (final (route, body) in app.server.calls)
          if (route == 'POST /teachers/me/documents') body['type'],
      ],
      ['KTP', 'IJAZAH', 'CV'],
    );
    expect(app.tokens.token, isNull);

    await tester.tapText('Kembali ke Login');
    expect(app.path, '/login');
  });

  for (final path in ['/login', '/register', '/lupa-sandi', '/legal/privacy']) {
    testWidgets('$path muat di HP kecil dengan huruf besar', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await TestApp().pump(tester, path, size: const Size(320, 568));
      expect(tester.takeException(), isNull);
    });
  }
}
