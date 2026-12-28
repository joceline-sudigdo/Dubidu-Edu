import 'package:dubidu/services/session.dart';
import 'package:dubidu/services/voice_recorder.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'parent_fixtures.dart';

class FakeRecorder extends VoiceRecorder {
  bool allowed = true;
  bool cancelled = false;

  @override
  Future<bool> start() async => allowed;

  @override
  Future<String?> stop() async => 'rekaman.m4a';

  @override
  Future<void> cancel() async => cancelled = true;

  @override
  void dispose() {}
}

void main() {
  useMemoryStorage();

  Future<void> answers(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 1200));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('pertanyaan dari beranda dijawab server dengan data anak', (tester) async {
    final app = TestApp()..signInAs(UserRole.parent);
    serveParent(app.server);
    app.server.replies['POST /doobie/chat'] = (_) => (200, {'reply': 'Coba napas.\n\nLalu main.'});
    await app.pump(tester, '/beranda');
    await tester.write('Yuk tanya pada Doobie!', 'Anak saya sulit fokus');
    await tester.tapLabel('Kirim pertanyaan');
    expect(app.path, '/doobie'); // pertanyaannya tidak masuk alamat
    expect(app.server.bodyOf('POST /doobie/chat'), {
      'message': 'Anak saya sulit fokus',
      'childId': 'c1',
    });
    expect(find.text('Sedang mengetik...'), findsOneWidget);
    await answers(tester);
    expect(find.text('Coba napas.'), findsOneWidget);
    expect(find.text('Lalu main.'), findsOneWidget);
    expect(find.text('Asisten Dubidu'), findsOneWidget);

    await tester.tapLabel('Hapus percakapan');
    await tester.tapText('Hapus');
    expect(find.text('Coba napas.'), findsNothing);
  });

  testWidgets('topik dijawab tanpa server; server mati diberi tahu', (tester) async {
    final app = TestApp()..signInAs(UserRole.teacher);
    await app.pump(tester, '/doobie');
    await tester.tapText('Jadwal sesi');
    expect(find.text('Bagaimana cara mengatur jadwal sesi?'), findsOneWidget);
    await answers(tester);
    expect(find.textContaining('Semua sesi kamu ada di tab Jadwal'), findsOneWidget);
    expect(app.server.routes, isNot(contains('POST /doobie/chat')));

    await tester.write('Tanya pada Doobie...', 'Halo');
    await tester.tapLabel('Kirim');
    await answers(tester);
    expect(find.textContaining('belum bisa Doobie jawab'), findsOneWidget);
  });

  testWidgets('percakapan yang dihapus tidak dilanjutkan', (tester) async {
    final app = TestApp()..signInAs(UserRole.teacher);
    await app.pump(tester, '/doobie');
    await tester.tapText('Jadwal sesi');
    await tester.tapLabel('Hapus percakapan');
    await tester.tapText('Hapus');
    await answers(tester);
    expect(find.textContaining('Semua sesi kamu'), findsNothing);
    expect(find.text('Asisten Dubidu'), findsOneWidget);
  });

  testWidgets('voice note: izin ditolak, dibatalkan, terlalu pendek', (tester) async {
    final recorder = FakeRecorder()..allowed = false;
    final app = TestApp(overrides: [voiceRecorderProvider.overrideWithValue(recorder)])
      ..signInAs(UserRole.parent);
    await app.pump(tester, '/doobie');
    await tester.tapLabel('Rekam voice note');
    expect(find.text('Izin mikrofon dibutuhkan'), findsOneWidget);
    await tester.tapText('OK');

    recorder.allowed = true;
    await tester.tapLabel('Rekam voice note');
    expect(find.text('Merekam voice note...'), findsOneWidget);
    await tester.tapLabel('Batalkan rekaman');
    expect(recorder.cancelled, isTrue);
    expect(find.text('Merekam voice note...'), findsNothing);

    await tester.tapLabel('Rekam voice note');
    await tester.tapLabel('Kirim voice note');
    expect(find.text('Voice note terlalu pendek'), findsOneWidget);
  });

  testWidgets('voice note terkirim', (tester) async {
    final app = TestApp(overrides: [voiceRecorderProvider.overrideWithValue(FakeRecorder())])
      ..signInAs(UserRole.parent);
    await app.pump(tester, '/doobie');
    await tester.tapLabel('Rekam voice note');
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('0:07'), findsOneWidget);
    await tester.tapLabel('Kirim voice note');
    expect(find.bySemanticsLabel('Putar voice note'), findsOneWidget);
    await answers(tester);
    expect(find.textContaining('Doobie sudah dengar voice note'), findsOneWidget);
  });

  testWidgets('muat di HP kecil dengan huruf besar', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = TestApp(overrides: [voiceRecorderProvider.overrideWithValue(FakeRecorder())])
      ..signInAs(UserRole.parent);
    await app.pump(tester, '/doobie', size: const Size(320, 640));
    await tester.tapLabel('Rekam voice note');
    expect(tester.takeException(), isNull);
  });
}
