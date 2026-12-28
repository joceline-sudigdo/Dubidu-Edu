import 'package:clock/clock.dart';
import 'package:dubidu/models/consult_session.dart';
import 'package:dubidu/screens/psychologist/session_card.dart';
import 'package:dubidu/services/open_url.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/widgets/primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'consultation_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';
import 'psychologist_fixtures.dart';
import 'social_fixtures.dart';

void main() {
  useMemoryStorage();

  final opened = <Uri>[];
  setUp(opened.clear);

  TestApp open(UserRole role) => TestApp(
    overrides: [
      openUrlProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return true;
      }),
    ],
  )..signInAs(role);

  /// Aplikasi psikolog, Senin 28 Des 2026 pukul 10:00 WIB (atau [now]).
  void testPsychologist(
    String name,
    Future<void> Function(WidgetTester tester, TestApp app) body, {
    DateTime? now,
  }) => testWidgets(
    name,
    (tester) => withClock(Clock(() => now ?? psychologistNow), () async {
      final app = open(UserRole.psychologist);
      servePsychologist(app.server);
      serveChat(
        app.server,
        threads: [threadJson('d1', 'Devi Lestari', type: 'PSYCHOLOGIST')],
        messages: [messageJson('m1', text: 'Halo dok')],
      );
      app.server.replies['POST /conversations/d1/messages'] = (_) =>
          (201, messageJson('m2', mine: true, text: 'ok'));
      await body(tester, app);
    }),
  );

  bool enabled(WidgetTester tester, String title) =>
      tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, title)).onPressed != null;

  test('hari dan tahap sesi dihitung dengan WIB', () {
    final session = ConsultSession.fromJson(sessionJson('k', '2026-12-28T17:30:00.000Z'));
    expect(session.hours, '00:30 – 01:30');
    expect(session.day(DateTime.utc(2026, 12, 28, 10)), 'Besok');
    expect(session.day(DateTime.utc(2026, 12, 28, 17)), 'Hari ini');
    expect(session.phase(DateTime.utc(2026, 12, 28, 18)), SessionPhase.upcoming);
    expect(session.phase(DateTime.utc(2026, 12, 28, 18), finished: true), SessionPhase.needsReport);
    expect(session.phase(DateTime.utc(2026, 12, 28, 19)), SessionPhase.needsReport);
  });

  testPsychologist('beranda: sesi hari ini, verifikasi, dan ringkasan', (tester, app) async {
    await app.pump(tester, '/psikolog/beranda');
    expect(find.textContaining('Halo, Amanda', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('Notifikasi, ada yang baru'), findsOneWidget);
    expect(find.byType(SessionCard), findsNWidgets(2)); // bukan sesi lusa atau belum dibayar
    expect(find.text('Mulai Sesi'), findsOneWidget); // hanya sesi terdekat
    expect(find.text('2 shadow teacher menunggu verifikasi'), findsOneWidget);
    expect(find.text('4'), findsOneWidget); // konsultasi bulan ini
    expect(find.text('Rp12,5 Jt'), findsOneWidget);
    expect(find.text('1 verifikasi selesai'), findsOneWidget);

    await tester.tapText('Mulai Sesi');
    expect(app.path, '/psikolog/konsultasi/k1');
    app.go('/psikolog/beranda');
    await tester.pumpAndSettle();
    await tester.tapText('Tinjau Sekarang');
    expect(app.path, '/psikolog/verifikasi');
  });

  testPsychologist('beranda tetap tampil saat data gagal dimuat', (tester, app) async {
    app.server.replies['GET /consultations'] = (_) => (500, {'error': 'Internal server error'});
    await app.pump(tester, '/psikolog/beranda');
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('2 shadow teacher menunggu verifikasi'), findsOneWidget);
  });

  group('jadwal', () {
    testPsychologist('daftar sesi per hari', (tester, app) async {
      await app.pump(tester, '/psikolog/jadwal');
      expect(find.text('Mendatang (3)'), findsOneWidget);
      expect(find.text('Senin, 28 Desember 2026'), findsOneWidget);
      expect(find.text('Rabu, 30 Desember 2026'), findsOneWidget);
      expect(find.text('Mulai Sesi'), findsNWidgets(2));
      await tester.tapText('Selesai (1)');
      expect(find.text('Sabtu, 12 Desember 2026'), findsOneWidget);
      expect(find.byType(SessionCard), findsOneWidget);
    });

    testPsychologist('membuka jam di dua tanggal', (tester, app) async {
      await app.pump(tester, '/psikolog/jadwal');
      expect(enabled(tester, 'Pilih jam dulu'), isFalse);
      await tester.tapLabel('08:00, Belum dibuka');
      // judul hari di bawahnya bertulisan sama
      final day = find.bySemanticsLabel('Rabu, 30 Desember 2026').first;
      await tester.ensureVisible(day);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(day));
      await tester.pumpAndSettle();
      await tester.tapLabel('19:00, Belum dibuka');
      await tester.tapText('Buka 2 jam');
      expect(app.server.bodyOf('POST /psychologists/me/slots'), {
        'startAts': ['2026-12-29T08:00:00+07:00', '2026-12-30T19:00:00+07:00'],
      });
      expect(find.text('2 jam konsultasi sekarang bisa dipesan orang tua.'), findsOneWidget);
      await tester.tapText('OK');
      await tester.tapLabel('Selasa, 29 Desember 2026, 4 jam dibuka');
      expect(find.bySemanticsLabel('08:00, Dibuka'), findsOneWidget);
    });

    testPsychologist('menutup jam kosong, bukan yang sudah dipesan', (tester, app) async {
      await app.pump(tester, '/psikolog/jadwal');
      await tester.tapLabel('10:00, Sudah dipesan');
      expect(find.textContaining('sudah dibooking orang tua'), findsOneWidget);
      await tester.tapText('OK');
      await tester.tapLabel('09:00, Dibuka');
      await tester.tapText('Tutup');
      expect(app.server.routes, contains('DELETE /psychologists/me/slots/s9'));
      expect(find.bySemanticsLabel('09:00, Belum dibuka'), findsOneWidget);
    });

    testPsychologist('jam yang gagal dibuka tetap terpilih', (tester, app) async {
      app.server.replies['POST /psychologists/me/slots'] = (_) => (0, null);
      await app.pump(tester, '/psikolog/jadwal');
      await tester.tapLabel('08:00, Belum dibuka');
      await tester.tapText('Buka 1 jam');
      expect(find.text('Jadwal belum dibuka'), findsOneWidget);
      await tester.tapText('OK');
      expect(enabled(tester, 'Buka 1 jam'), isTrue);
    });
  });

  group('konsultasi', () {
    testPsychologist('video call, tandai selesai, lalu kirim hasil', (tester, app) async {
      await app.pump(tester, '/psikolog/konsultasi/k1');
      expect(find.text('Elisya, 7 tahun'), findsOneWidget);
      expect(find.text('Regulasi Sensori'), findsOneWidget);
      expect(find.text('“Sering tantrum saat bel berbunyi”'), findsOneWidget);
      expect(find.text('10:10 – 11:10 WIB'), findsOneWidget);

      await tester.tapText('Mulai Video Call');
      expect(opened, [Uri.parse('https://meet.test/k1')]);
      await tester.tapText('Selesai');

      expect(enabled(tester, 'Kirim ke Orang Tua'), isFalse);
      await tester.fill('Hasil Observasi', ' Elisya lebih tenang dengan jadwal. ');
      expect(enabled(tester, 'Kirim ke Orang Tua'), isFalse); // belum ada rekomendasi
      await tester.tapText('Asesmen lanjutan');
      await tester.tapText('Terapi wicara');
      await tester.tapText('Kirim ke Orang Tua');
      expect(app.server.bodyOf('PATCH /consultations/k1/result'), {
        'observation': 'Elisya lebih tenang dengan jadwal.',
        'recommendation': 'Terapi wicara, Asesmen lanjutan',
      });
      expect(
        app.server.bodyOf('POST /conversations/d1/messages')['text'],
        startsWith('Hasil observasi Elisya:\nElisya lebih tenang'),
      );
      await tester.tapText('OK');
      expect(find.text('Terkirim'), findsOneWidget);
      expect(find.text('Elisya lebih tenang dengan jadwal.'), findsOneWidget);
    });

    testPsychologist('ruang yang belum dibuka menampilkan alasannya', (tester, app) async {
      await app.pump(tester, '/psikolog/konsultasi/k3');
      expect(find.text('Ruang panggilan dibuka 15 menit sebelum jadwal.'), findsOneWidget);
      await tester.tapText('Mulai Video Call');
      expect(find.text('Ruang konsultasi dibuka pukul 12:45 WIB.'), findsOneWidget);
      expect(opened, isEmpty);
    });

    testPsychologist(
      'laporan yang gagal terkirim tidak hilang',
      now: DateTime.utc(2026, 12, 28, 5),
      (tester, app) async {
        app.server.replies['PATCH /consultations/k1/result'] = (_) => (0, null);
        await app.pump(tester, '/psikolog/konsultasi/k1'); // waktunya sudah lewat
        await tester.fill('Hasil Observasi', 'Catatan penting');
        await tester.tapText('Terapi wicara');
        await tester.tapText('Kirim ke Orang Tua');
        expect(find.text('Laporan belum terkirim'), findsOneWidget);
        await tester.tapText('OK');
        expect(find.text('Catatan penting'), findsOneWidget);
        expect(app.server.routes, isNot(contains('POST /conversations/d1/messages')));
      },
    );

    testPsychologist('sesi chat membuka percakapannya', (tester, app) async {
      await app.pump(tester, '/psikolog/konsultasi/k2');
      await tester.tapText('Mulai lewat Chat');
      expect(app.path, '/chat/d1');
      await tester.tapLabel('Menu lainnya');
      await tester.tapText('Lihat konsultasi');
      expect(app.path, startsWith('/psikolog/konsultasi/'));
    });

    testPsychologist('hasil lama dan konsultasi yang tidak ada', (tester, app) async {
      await app.pump(tester, '/psikolog/konsultasi/k0');
      expect(find.text('Fokus membaik dengan jadwal bergambar.'), findsOneWidget);
      expect(find.text('Asesmen lanjutan'), findsOneWidget);
      app.go('/psikolog/konsultasi/k9'); // belum dibayar
      await tester.pumpAndSettle();
      expect(find.text('Konsultasi tidak ditemukan'), findsOneWidget);
    });
  });

  group('verifikasi', () {
    const path = 'PUT /psychologists/me/teacher-applicants/a1';

    testPsychologist('daftar menunggu dan selesai', (tester, app) async {
      await app.pump(tester, '/psikolog/verifikasi');
      expect(find.text('Menunggu (2)'), findsOneWidget); // termasuk yang baru dijadwalkan
      expect(find.text('Interview: Kamis, 31 Des · 13:00 (online)'), findsOneWidget);
      expect(find.text('Dokumen 3/4'), findsNWidgets(2));
      await tester.tapText('Selesai (1)');
      expect(find.text('Perlu Perbaikan'), findsOneWidget);
      await tester.tapText('Lihat Detail');
      expect(app.path, '/psikolog/tinjau/a3');
      expect(find.text('“Lengkapi dulu ya.”'), findsOneWidget);
      expect(find.text('Tolak Pengajuan'), findsNothing);
    });

    testPsychologist('dokumen, interview, lalu verifikasi', (tester, app) async {
      await app.pump(tester, '/psikolog/tinjau/a1');
      await tester.tapText('KTP');
      expect(opened, [Uri.parse('https://files.test/ktp.pdf')]);
      await tester.tapText('Sertifikat pelatihan');
      expect(find.text('Dokumen ini belum diunggah pendaftar.'), findsOneWidget);
      await tester.tapText('OK');

      await tester.tapText('Atur');
      await tester.tapText('13:00');
      await tester.tapText('Tatap muka');
      await tester.tapText('Simpan Jadwal');
      expect(app.server.bodyOf(path)['interview'], endsWith(' · 13:00 (tatap muka)'));
      await tester.tapText('OK');
      expect(find.text('Ubah'), findsOneWidget);

      await tester.tapText('Sertifikat pelatihan belum diunggah'); // batal dicatat
      await tester.tapText('Verifikasi');
      await tester.tapText('Verifikasi');
      expect(app.server.bodyOf(path), {'status': 'verified', 'issues': <String>[], 'note': ''});
      await tester.tapText('OK');
      expect(find.text('Hasil Verifikasi'), findsOneWidget);
    });

    testPsychologist('minta perbaikan butuh kekurangan, menolak butuh catatan', (
      tester,
      app,
    ) async {
      await app.pump(tester, '/psikolog/tinjau/a1');
      await tester.tapText('Tolak Pengajuan');
      expect(find.text('Catatan wajib diisi'), findsOneWidget);
      await tester.tapText('OK');
      await tester.tapText('Sertifikat pelatihan belum diunggah');
      await tester.tapText('Minta Perbaikan Dulu');
      expect(find.text('Pilih kekurangannya'), findsOneWidget);
      await tester.tapText('OK');
      expect(app.server.routes, isNot(contains(path)));

      await tester.tapLabel('Tandai Ijazah bermasalah');
      await tester.fill('Catatan untuk pendaftar', 'Fotonya buram');
      await tester.tapText('Minta Perbaikan Dulu');
      await tester.tapText('Kirim Catatan');
      expect(app.server.bodyOf(path), {
        'status': 'revision',
        'issues': ['Ijazah tidak jelas / perlu diperbarui'],
        'note': 'Fotonya buram',
      });
    });
  });

  testPsychologist('profil: ubah tentang dan spesialisasi', (tester, app) async {
    await app.pump(tester, '/psikolog/profil');
    expect(find.text('48 ulasan'), findsOneWidget);
    expect(find.text('Rp200.000/sesi'), findsOneWidget);
    await tester.tapText('Edit');
    await tester.fill('Spesialisasi', 'ADHD, Parenting, , ADHD');
    await tester.tapText('Simpan');
    expect(app.server.bodyOf('PATCH /psychologists/me'), {
      'tags': ['ADHD', 'Parenting'],
    });
    await tester.tapText('OK');
    expect(find.text('Parenting'), findsOneWidget);
    expect(find.text('Regulasi Emosi'), findsNothing);
  });

  testWidgets('orang tua masuk ruang konsultasi yang sudah dibayar', (tester) async {
    await withClock(Clock.fixed(psychologistNow), () async {
      final app = open(UserRole.parent);
      serveParent(app.server);
      serveConsultations(app.server);
      app.server.replies
        ..['GET /consultations?status=CONFIRMED'] = ((_) => (
          200,
          [
            sessionJson('k3', '2026-12-30T06:00:00.000Z'),
            sessionJson('k1', '2026-12-28T03:10:00.000Z'),
            sessionJson('lewat', '2026-12-20T03:10:00.000Z'),
          ],
        ))
        ..['GET /consultations/k1/join'] = ((_) => (200, {'url': 'https://meet.test/ortu'}));
      await app.pump(tester, '/konsultasi');
      expect(find.text('Konsultasi Mendatang'), findsOneWidget);
      final buttons = find.text('Masuk Ruang Konsultasi');
      expect(buttons, findsNWidgets(2));
      expect(find.text('Hari ini'), findsOneWidget);
      await tester.tap(buttons.first);
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://meet.test/ortu')]);
    });
  });

  for (final path in [
    '/psikolog/beranda',
    '/psikolog/jadwal',
    '/psikolog/verifikasi',
    '/psikolog/konsultasi/k1',
    '/psikolog/tinjau/a1',
    '/psikolog/profil',
  ]) {
    testPsychologist('muat di HP kecil: $path', (tester, app) async {
      await app.pump(tester, path, size: const Size(320, 568));
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
