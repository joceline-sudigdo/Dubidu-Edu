import 'package:dubidu/services/api_client.dart';
import 'package:dubidu/services/api_errors.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/services/validation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  useMemoryStorage();

  late TestApp app;
  ApiClient api() => app.container.read(apiProvider);

  setUp(() {
    app = TestApp();
    addTearDown(app.container.dispose);
  });

  Future<ApiException> failure(Future<dynamic> request) async {
    try {
      await request;
    } on ApiException catch (error) {
      return error;
    }
    fail('seharusnya gagal');
  }

  test('GET diulang saat server baru bangun', () async {
    var tries = 0;
    app.server.replies['GET /children'] = (_) => ++tries < 3 ? (503, null) : (200, [1]);
    expect(await api().get('/children'), [1]);
    expect(tries, 3);
  });

  test('POST biasa tidak dikirim dua kali', () async {
    app.server.replies['POST /pesan'] = (_) => (0, null);
    final error = await failure(api().post('/pesan', {}));
    expect(error.message, offlineMessage);
    expect(app.server.calls, hasLength(1));
  });

  test('token ditolak → token dan sesi dihapus', () async {
    app.signInAs(UserRole.parent);
    app.server.replies['GET /auth/me'] = (_) => (401, {'error': 'Unauthorized'});
    await failure(api().get('/auth/me'));
    expect(app.tokens.token, isNull);
    expect(app.container.read(sessionProvider), isNull);
  });

  test('401 tanpa token (salah kata sandi) tetap menampilkan pesan server', () async {
    app.server.replies['POST /auth/login'] = (_) => (401, {'error': 'Kata sandi salah.'});
    expect((await failure(api().post('/auth/login', {}))).message, 'Kata sandi salah.');
  });

  test('pesan validasi server diterjemahkan', () {
    expect(
      messageFromResponse(400, {
        'details': [
          {'field': 'fullName', 'message': 'Too small: expected string to have >=2 characters'},
        ],
      }),
      'Nama lengkap minimal 2 karakter.',
    );
    expect(messageFromResponse(503, null), timeoutMessage);
    expect(messageFromResponse(500, {'error': 'Cannot read properties'}), contains('kesalahan'));
  });

  test('email dan nomor HP', () {
    expect(contactError('nama@email.com'), isNull);
    expect(contactError('+62 812-3456-7890'), isNull);
    expect(contactError(''), contains('wajib'));
    expect(contactError('nama@email'), contains('Format email'));
    expect(contactError('08123'), contains('9–15 digit'));
    expect(contactError('budi'), contains('angka'));
  });
}
