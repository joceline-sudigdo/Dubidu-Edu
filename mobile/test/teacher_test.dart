import 'package:dubidu/models/progress_report.dart';
import 'package:dubidu/models/seeking_child.dart';
import 'package:dubidu/models/teacher_home.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/utils/format.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:dubidu/widgets/stars.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engagement_fixtures.dart';
import 'helpers.dart';
import 'teacher_fixtures.dart';

TestApp teacherApp({
  bool verified = true,
  bool empty = false,
  bool plus = false,
  List<Map<String, dynamic>>? sessions,
}) {
  final app = TestApp()..signInAs(UserRole.teacher);
  serveTeacher(app.server, verified: verified, empty: empty, plus: plus, sessions: sessions);
  return app;
}

bool enabled(WidgetTester tester, String title) =>
    tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, title)).onPressed != null;

Future<void> rateAll(WidgetTester tester, int stars) async {
  for (final input in tester.widgetList<StarInput>(find.byType(StarInput)).toList()) {
    input.onChanged(stars);
    await tester.pump();
  }
}

void main() {
  useMemoryStorage();

  group('beranda', () {
    testWidgets('menampilkan ringkasan dan membuka tiap bagiannya', (tester) async {
      final app = teacherApp();
      await app.pump(tester, '/teacher/beranda');
      expect(find.text('Siap membantu anak-anak hari ini?'), findsOneWidget);
      expect(find.text('14:00 • Sesi dengan Elisya!'), findsOneWidget);
      expect(find.text('Rp1,3 Jt'), findsOneWidget);
      expect(find.text('-14% minggu ini'), findsOneWidget);
      expect(find.text('Target: 12 sesi'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      await tester.tapText('Perlu Jawabanmu');
      expect(app.path, '/teacher/permintaan/a1');
      app.go('/teacher/beranda');
      await tester.pumpAndSettle();
      await tester.tapText('Pendapatan');
      expect(app.path, '/pencairan');
    });

    testWidgets('profil yang belum diverifikasi diberi tahu', (tester) async {
      final app = teacherApp(verified: false, empty: true);
      await app.pump(tester, '/teacher/beranda', size: const Size(320, 640));
      expect(find.textContaining('sedang diverifikasi'), findsOneWidget);
      expect(find.textContaining('Waktunya istirahat'), findsOneWidget);
      expect(find.text('Pengajuan Aktif'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('jadwal', () {
    testWidgets('dimulai dari sesi yang laporannya belum ditulis', (tester) async {
      final app = teacherApp();
      await app.pump(tester, '/teacher/jadwal');
      expect(find.text('Sesi 2'), findsOneWidget);
      expect(find.text('Sesi 1'), findsOneWidget); // sesi sebelumnya
      expect(find.text('Sesi 9'), findsNothing); // dibatalkan
      await tester.tapText('Tulis Laporan Sekarang');
      expect(app.path, '/teacher/laporan-harian?sesi=s2');
      app.go('/teacher/jadwal');
      await tester.pumpAndSettle();
      await tester.tapText('Lihat Laporan');
      expect(app.path, '/report-card/r3');
      expect(find.text('Beri Ulasan'), findsNothing);
      expect(find.text('Unduh PDF'), findsOneWidget);
    });

    testWidgets('sesi yang belum berlangsung belum bisa dilaporkan', (tester) async {
      final app = teacherApp(sessions: [sessionJson('s3', 3, 2)]);
      await app.pump(tester, '/teacher/jadwal');
      expect(find.text('Laporan bisa ditulis setelah sesi berlangsung'), findsOneWidget);
      expect(find.text('Tulis Laporan Sekarang'), findsNothing);
      app.go('/teacher/laporan-harian?sesi=s3');
      await tester.pumpAndSettle();
      expect(find.text('Sesi belum berlangsung'), findsOneWidget);
    });

    testWidgets('kosong mengajak mencari anak', (tester) async {
      final app = teacherApp(empty: true);
      await app.pump(tester, '/teacher/jadwal');
      expect(find.text('Belum ada jadwal pendampingan'), findsOneWidget);
      await tester.tapText('Cari Anak');
      expect(app.path, '/teacher/cari-anak');
    });
  });

  testWidgets('riwayat menampilkan anak yang diasuh dan tindakan tiap pengajuan', (tester) async {
    final app = teacherApp();
    await app.pump(tester, '/teacher/riwayat');
    expect(find.text('Elisya · 7 tahun'), findsOneWidget);
    await tester.tapText('Pengajuan (4)');
    for (final action in [
      'Jawab Permintaan',
      'Lihat Profil Anak',
      'Lihat di Sedang Diasuh',
      'Cari Anak Lain',
    ]) {
      expect(find.text(action), findsOneWidget);
    }
    await tester.tapText('Lihat Profil Anak');
    expect(app.path, '/teacher/anak/k9');
    expect(find.text('RAP · 6 tahun'), findsOneWidget);
  });

  group('laporan harian', () {
    testWidgets('dikirim setelah lengkap', (tester) async {
      final app = teacherApp();
      app.server.replies
        ..['POST /uploads?folder=laporan'] = ((_) => (201, {'url': 'https://foto.test/1.png'}))
        ..['POST /sessions/s2/report'] = ((_) => (201, {'id': 'r9'}));
      await app.pump(tester, '/teacher/jadwal');
      await tester.tapText('Tulis Laporan Sekarang');
      expect(enabled(tester, 'Kirim Laporan'), isFalse);
      await tester.tapText('Membaca');
      await rateAll(tester, 4);
      tester.widgetList<StarInput>(find.byType(StarInput)).last.onChanged(2);
      await tester.pump();
      await tester.fill('Catatan pengamatan', 'Pendek');
      await tester.tapText('Kirim Laporan');
      expect(find.text('Catatan terlalu singkat'), findsOneWidget);
      await tester.tapText('OK');
      await tester.fill('Catatan pengamatan', 'Elisya membaca dua halaman dengan tenang.');
      await tester.tapText('Foto kegiatan (opsional)');
      await tester.tapText('Kirim Laporan');
      expect(app.server.bodyOf('POST /sessions/s2/report'), {
        'dailyNote': 'Elisya membaca dua halaman dengan tenang.',
        'achievement': 'Aktivitas: Membaca',
        'improved': ['Fokus', 'Komunikasi'],
        'attention': ['Regulasi Diri'],
        'needsAttention': true,
        'scores': [
          {'aspect': 'Fokus', 'value': 4},
          {'aspect': 'Komunikasi', 'value': 4},
          {'aspect': 'Regulasi Diri', 'value': 2},
        ],
        'photos': [
          {'url': 'https://foto.test/1.png', 'caption': 'Membaca'},
        ],
      });
      expect(find.text('Laporan terkirim'), findsOneWidget);
      expect(app.path, '/teacher/jadwal');
    });

    testWidgets('gagal terkirim tidak menghapus isian atau mengunggah foto lagi', (tester) async {
      final app = teacherApp();
      app.server.replies['POST /uploads?folder=laporan'] = (_) =>
          (201, {'url': 'https://foto.test/1.png'});
      await app.pump(tester, '/teacher/laporan-harian?sesi=s2');
      await tester.tapText('Menulis');
      await rateAll(tester, 3);
      await tester.fill('Catatan pengamatan', 'Menulis namanya sendiri.');
      await tester.tapText('Foto kegiatan (opsional)');
      for (var i = 0; i < 2; i++) {
        await tester.tapText('Kirim Laporan');
        expect(find.text('Laporan belum terkirim'), findsOneWidget);
        await tester.tapText('OK');
      }
      expect(find.text('Menulis namanya sendiri.'), findsOneWidget);
      expect(app.server.routes.where((route) => route.startsWith('POST /uploads')), hasLength(1));
    });

    testWidgets('sesi yang sudah dilaporkan mengarah ke laporannya', (tester) async {
      final app = teacherApp();
      await app.pump(tester, '/teacher/laporan-harian?sesi=s1');
      expect(find.text('Laporan sudah dikirim'), findsOneWidget);
      await tester.tapText('Lihat Laporan');
      expect(app.path, '/report-card/r3');
    });
  });

  group('laporan mingguan dan akhir', () {
    testWidgets('laporan mingguan masuk ke chat orang tua', (tester) async {
      final app = teacherApp();
      app.server.replies['POST /conversations/chat9/messages'] = (_) => (201, {'id': 'm1'});
      await app.pump(tester, '/teacher/laporan?anak=c1');
      await tester.tapText('Kirim Laporan');
      expect(find.text('Catatan observasi terlalu singkat'), findsOneWidget);
      await tester.tapText('OK');
      await tester.fill('Catatan Observasi', 'Lebih tenang saat transisi.');
      await tester.tapText('Tambah');
      expect(find.text('Perlu Perhatian'), findsWidgets);
      await tester.fill('Poin baru', 'Suara keras');
      await tester.tapText('Tambah');
      await tester.tapText('Kirim Laporan');
      final text = app.server.bodyOf('POST /conversations/chat9/messages')['text'] as String;
      expect(text, startsWith('LAPORAN MINGGUAN Elisya'));
      expect(text, contains('Catatan observasi:\nLebih tenang saat transisi.'));
      expect(text, contains('Perlu perhatian:\n• Suara keras'));
      expect(text, isNot(contains('Yang meningkat')));
      expect(find.text('Laporan terkirim'), findsOneWidget);
    });

    testWidgets('laporan akhir membandingkan sesi pertama dan terakhir', (tester) async {
      final app = teacherApp();
      app.server.replies['POST /conversations/chat9/messages'] = (_) => (201, {'id': 'm1'});
      await app.pump(tester, '/teacher/laporan');
      await tester.tapText('Pendampingan Selesai');
      expect(find.text('3.0 ke 4.0'), findsOneWidget);
      await tester.fill('Catatan Penutup', 'Terima kasih atas kepercayaannya.');
      await tester.tapText('Buat Laporan Akhir');
      expect(find.text('Rekomendasi belum dipilih'), findsOneWidget);
      await tester.tapText('OK');
      await tester.tapText('Program Selesai');
      await tester.tapText('Buat Laporan Akhir');
      final text = app.server.bodyOf('POST /conversations/chat9/messages')['text'] as String;
      expect(text, contains('• Fokus: 3.0 ke 4.0'));
      expect(text, contains('Rekomendasi lanjutan:\n• Program Selesai'));
    });

    test('pesan terpanjang masih muat di satu pesan chat', () {
      final text = weeklyMessage(
        childName: 'Elisya',
        date: DateTime(2026, 12, 28),
        note: 'a' * 1500,
        improved: [for (var i = 0; i < 6; i++) 'b' * 60],
        summary: 'c' * 500,
        attention: [for (var i = 0; i < 6; i++) 'd' * 60],
        homeTip: 'e' * 500,
        ratings: {for (final aspect in weeklyAspects) aspect: 5},
      );
      expect(text.length, lessThan(4000));
    });
  });

  group('cari anak', () {
    testWidgets('melewati, membandingkan, lalu mengajukan diri', (tester) async {
      final app = teacherApp();
      app.server.replies
        ..['POST /matching/children/k2/skip'] = ((_) => (
          200,
          {
            'skipsLeft': 4,
            'cards': [childCardJson('k1', 'KAS', match: 91), childCardJson('k3', 'DNA', match: 70)],
          },
        ))
        ..['POST /matching/children/k1/connect'] = ((_) => (201, {'conversationId': 'chat9'}));
      await app.pump(tester, '/teacher/cari-anak');
      expect(find.text('KAS (7 tahun)'), findsOneWidget);
      expect(find.text('91% Match'), findsOneWidget);
      await tester.tapText('Skip');
      expect(find.text('BRM (7 tahun)'), findsNothing);
      expect(find.text('DNA (7 tahun)'), findsOneWidget);

      await tester.tap(find.text('Bandingkan').first, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tapText('Bandingkan');
      app.go('/teacher/bandingkan-anak?a=k1&b=k3');
      await tester.pumpAndSettle();
      expect(find.text('Kecocokan lebih tinggi'), findsOneWidget);
      expect(find.text('Budget/sesi'), findsNothing); // belum diketahui

      await tester.tapText('Ajukan ke KAS');
      expect(find.textContaining('KAS (orang tua Lestari)'), findsOneWidget);
      await tester.tapText('Kirim');
      expect(app.server.routes, contains('POST /matching/children/k1/connect'));
      expect(app.path, '/chat/chat9');
    });

    testWidgets('jatah skip habis menampilkan halaman batas', (tester) async {
      final app = teacherApp();
      app.server.replies['GET /matching/children'] = (_) => (
        200,
        {
          'skipsLeft': 0,
          'cards': [childCardJson('k1', 'KAS')],
        },
      );
      await app.pump(tester, '/teacher/cari-anak', size: const Size(320, 640));
      expect(find.text('KAS (7 tahun)'), findsNothing);
      expect(find.text('Anak baru akan muncul dalam:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('akun demo selalu punya anak contoh dan bisa mengulang skip', (tester) async {
      final app = teacherApp();
      app.container
          .read(sessionProvider.notifier)
          .set(Session.fromUser({...userJson(UserRole.teacher), 'isDemo': true})!);
      await app.pump(tester, '/teacher/cari-anak');
      for (var i = 0; i < 5; i++) {
        await tester.tapText('Skip');
      }
      expect(find.text('Anak baru akan muncul dalam:'), findsOneWidget);
      expect(app.server.routes.where((route) => route.contains('skip')), isEmpty);
      await tester.tapText('Ulang demo skip');
      expect(find.text('BRM (7 tahun)'), findsOneWidget);

      app.go('/teacher/anak/demo-c-arka');
      await tester.pumpAndSettle();
      expect(find.text('Budget per sesi'), findsOneWidget);
      await tester.tapText('Ajukan Diri');
      await tester.tapText('Kirim');
      expect(find.text('Pesan terkirim'), findsOneWidget);
      expect(app.server.routes.where((route) => route.contains('connect')), isEmpty);
    });

    testWidgets('profil yang belum diverifikasi melihat alasannya', (tester) async {
      final app = teacherApp(verified: false);
      app.server.replies['GET /matching/children'] = (_) =>
          (403, {'error': 'Profilmu masih diverifikasi.'});
      await app.pump(tester, '/teacher/cari-anak');
      expect(find.text('Profilmu masih diverifikasi.'), findsOneWidget);
    });
  });

  group('permintaan orang tua', () {
    testWidgets('diterima lalu membuka chat', (tester) async {
      final app = teacherApp();
      app.server.replies['PATCH /applications/a1'] = (_) => (200, {'conversationId': 'chat9'});
      await app.pump(tester, '/teacher/permintaan/a1');
      expect(find.text('RAP · 6 tahun'), findsOneWidget);
      await tester.tapText('Terima Tawaran');
      expect(app.server.bodyOf('PATCH /applications/a1'), {'status': 'ACCEPTED'});
      expect(app.path, '/chat/chat9');
    });

    testWidgets('dilewati setelah dikonfirmasi', (tester) async {
      final app = teacherApp();
      app.server.replies['PATCH /applications/a1'] = (_) => (200, {'conversationId': null});
      await app.pump(tester, '/teacher/permintaan/a1');
      await tester.tapText('Lewati');
      expect(app.server.routes, isNot(contains('PATCH /applications/a1')));
      await tester.tapText('Lewati');
      expect(app.server.bodyOf('PATCH /applications/a1'), {'status': 'REJECTED'});
      expect(app.path, '/teacher/riwayat');
    });

    testWidgets('yang sudah dijawab tidak bisa dijawab lagi', (tester) async {
      final app = teacherApp();
      app.server.replies['GET /applications/a1'] = (_) => (200, requestJson('a1', 'REJECTED'));
      await app.pump(tester, '/teacher/permintaan/a1');
      expect(find.text('Terima Tawaran'), findsNothing);
      expect(find.text('Permintaan ini sudah diproses.'), findsOneWidget);
    });
  });

  testWidgets('profil murid membuka chat dan kontraknya', (tester) async {
    final app = teacherApp();
    await app.pump(tester, '/teacher/anak/c1');
    expect(find.text('Murid Aktif'), findsOneWidget);
    expect(find.text('6 dari 9 sesi (66.7%)'), findsOneWidget);
    await tester.tapText('Kontrak');
    expect(app.path, '/kontrak/e1');
  });

  group('profil', () {
    testWidgets('perubahan tersimpan dan langsung tampil', (tester) async {
      final app = teacherApp();
      await app.pump(tester, '/teacher/profil');
      expect(find.text('Jan 2026'), findsOneWidget);
      expect(find.text('96%'), findsOneWidget);

      await tester.tapText('Rp150.000/jam');
      await tester.fill('Tarif per jam (Rp)', 'murah');
      await tester.tapText('Simpan');
      expect(app.server.routes, isNot(contains('PATCH /teachers/me')));
      await tester.fill('Tarif per jam (Rp)', '175.000');
      await tester.tapText('Simpan');
      expect(app.server.bodyOf('PATCH /teachers/me'), {'pricePerSession': 175000});
      await tester.tapText('OK');
      expect(find.text('Rp175.000/jam'), findsOneWidget);

      expect(enabled(tester, 'Simpan Level Keahlian'), isFalse);
      await tester.tapLabel('Naikkan ADHD & Fokus');
      await tester.tapText('Simpan Level Keahlian');
      expect(app.server.bodyOf('PATCH /teachers/me')['skills']['adhd'], 95);
      expect(find.text('Level keahlian tersimpan'), findsOneWidget);
    });

    testWidgets('ulasan dibalas lewat chat orang tuanya', (tester) async {
      final app = teacherApp();
      app.server.replies['POST /conversations/chat9/messages'] = (_) => (201, {'id': 'm1'});
      await app.pump(tester, '/teacher/ulasan');
      expect(find.text('Dari 12 ulasan orang tua'), findsOneWidget);
      expect(find.text('Balas lewat chat'), findsOneWidget); // Rini tidak punya percakapan
      await tester.tapText('Balas lewat chat');
      await tester.fill('Balasan', 'Terima kasih!');
      await tester.tapText('Kirim');
      expect(app.server.bodyOf('POST /conversations/chat9/messages'), {
        'type': 'TEXT',
        'text': 'Terima kasih!',
      });
    });
  });

  group('pencairan', () {
    testWidgets('jumlahnya diperiksa, dikonfirmasi, lalu diajukan', (tester) async {
      final app = teacherApp();
      app.server.replies['POST /payouts'] = (_) => (201, {'id': 'p1'});
      await app.pump(tester, '/pencairan');
      expect(find.text('Rp1.234.567'), findsOneWidget);
      expect(find.text('Nama rekening tidak cocok.'), findsOneWidget);
      await tester.fill('Jumlah pencairan (Rp)', '1000');
      expect(find.text('Minimal pencairan Rp50.000'), findsOneWidget);
      await tester.fill('Jumlah pencairan (Rp)', '9000000');
      expect(find.text('Melebihi saldo yang bisa dicairkan'), findsOneWidget);
      expect(enabled(tester, 'Ajukan Pencairan'), isFalse);
      await tester.tapText('50%');
      expect(find.text('617.000'), findsOneWidget);
      expect(find.text('Rp614.500'), findsOneWidget);
      await tester.tapText('Ajukan Pencairan');
      expect(app.server.routes, isNot(contains('POST /payouts')));
      await tester.tapText('Cairkan');
      expect(app.server.bodyOf('POST /payouts'), {'amount': 617000});
      expect(find.text('Pencairan berhasil diajukan'), findsOneWidget);
    });

    testWidgets('rekening ditambahkan', (tester) async {
      final app = teacherApp();
      var saved = false;
      app.server.replies
        ..['GET /payouts/balance'] = ((_) => (200, balanceJson(account: saved)))
        ..['PUT /payouts/account'] = ((_) {
          saved = true;
          return (200, {'ok': true});
        });
      await app.pump(tester, '/metode-pembayaran');
      expect(find.text('Belum ada rekening'), findsOneWidget);
      await tester.tapText('Tambah Rekening');
      await tester.tapText('BCA');
      await tester.fill('Nomor rekening', '12ab');
      await tester.tapText('Lanjut');
      expect(find.textContaining('belum valid'), findsOneWidget);
      await tester.fill('Nomor rekening', '1234 567-821');
      await tester.tapText('Lanjut');
      await tester.tapText('Simpan');
      expect(app.server.bodyOf('PUT /payouts/account'), {
        'bankName': 'BCA',
        'accountNumber': '1234567821',
        'accountName': 'Devi Lestari',
      });
      await tester.tapText('OK');
      expect(find.text('BCA •••• 4821'), findsOneWidget);
    });

    testWidgets('orang tua tidak bisa membukanya', (tester) async {
      final app = TestApp()..signInAs(UserRole.parent);
      serveEngagements(app.server);
      await app.pump(tester, '/pencairan');
      expect(app.path, '/beranda');
    });
  });

  test('nominal ringkas', () {
    expect(formatRupiahShort(950000), 'Rp950.000');
    expect(formatRupiahShort(2000000), 'Rp2 Jt');
    expect(formatRupiahShort(1250000), 'Rp1,3 Jt');
  });

  test('hari ini mengikuti WIB', () {
    expect(todayWib(DateTime.utc(2026, 12, 28, 18)), DateTime(2026, 12, 29));
  });

  test('perkiraan kecocokan', () {
    final child = SeekingChild.fromMatch(childCardJson('k1', 'KAS'));
    final levels = {for (final need in child.needs) need: 100};
    expect(estimateChildMatch(child, levels, 'Malang'), 99);
    expect(estimateChildMatch(child, const {}, 'Surabaya'), 25);
  });
}
