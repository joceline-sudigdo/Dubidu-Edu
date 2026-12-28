import 'dart:async';
import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'api_errors.dart';
import 'session.dart';
import 'token_store.dart';

/// Alamat backend. Ganti saat menjalankan: `--dart-define=API_URL=http://localhost:4000`.
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://dubidu-api.vercel.app');

/// Batas ukuran file, sama dengan batas server.
const maxUploadBytes = 4 * 1024 * 1024;

// server & database paket gratis bisa butuh beberapa detik untuk bangun; lebih dari ini dianggap gagal
const _timeout = Duration(seconds: 25);
const _uploadTimeout = Duration(seconds: 60);

// jeda sebelum mencoba lagi saat koneksi putus sesaat
const _retryDelays = [Duration(milliseconds: 700), Duration(milliseconds: 1800)];

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final apiProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    client: ref.watch(httpClientProvider),
    tokens: ref.watch(tokenStoreProvider),
    onUnauthorized: () => ref.read(sessionProvider.notifier).clear(),
  ),
);

class ApiClient {
  ApiClient({required this.client, required this.tokens, required this.onUnauthorized});

  final http.Client client;
  final TokenStore tokens;

  /// Token ditolak server (habis atau akun dinonaktifkan) → aplikasi kembali ke halaman masuk.
  final void Function() onUnauthorized;

  DateTime? _lastWarmUp;

  Future<dynamic> get(String path) => _send('GET', path, retry: true);

  /// [retry]: ulangi otomatis bila koneksi putus. Hanya untuk permintaan yang aman dikirim dua kali.
  Future<dynamic> post(String path, Object body, {bool retry = false}) =>
      _send('POST', path, body: body, retry: retry);

  Future<dynamic> patch(String path, Object body) => _send('PATCH', path, body: body);

  Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body: body);

  Future<dynamic> delete(String path, {Object? body}) => _send('DELETE', path, body: body);

  Future<dynamic> _send(String method, String path, {Object? body, bool retry = false}) async {
    final token = await tokens.read();

    http.Request build() {
      final request = http.Request(method, Uri.parse('$apiUrl/api$path'));
      request.headers['Accept'] = 'application/json';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      return request;
    }

    for (var attempt = 0; ; attempt++) {
      final canRetry = retry && attempt < _retryDelays.length;
      final http.Response response;
      try {
        response = await _deliver(build(), _timeout, timeoutMessage);
      } on ApiException {
        if (!canRetry) rethrow;
        await Future<void>.delayed(_retryDelays[attempt]);
        continue;
      }
      // server sedang bangun atau sibuk; GET juga diulang sekali saat 500 karena koneksi
      // database lama bisa sudah putus setelah server tidur
      final status = response.statusCode;
      final wakingUp = status >= 502 && status <= 504;
      final staleDatabase = method == 'GET' && status == 500 && attempt == 0;
      if (canRetry && (wakingUp || staleDatabase)) {
        await Future<void>.delayed(_retryDelays[attempt]);
        continue;
      }
      return _decode(response, hadToken: token != null);
    }
  }

  /// Unggah file dan kembalikan alamatnya di server.
  Future<String> upload(XFile file, String folder) async {
    final token = await tokens.read();
    final bytes = await file.readAsBytes();

    Future<http.Response> sendOnce() {
      final request =
          http.MultipartRequest(
              'POST',
              Uri.parse('$apiUrl/api/uploads').replace(queryParameters: {'folder': folder}),
            )
            ..headers['Accept'] = 'application/json'
            ..files.add(
              http.MultipartFile.fromBytes(
                'file',
                bytes,
                filename: file.name.isEmpty ? folder : file.name,
                contentType: MediaType.parse(mimeTypeOf(file)),
              ),
            );
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      return _deliver(request, _uploadTimeout, 'Upload terlalu lama. Coba file yang lebih kecil.');
    }

    http.Response response;
    try {
      response = await sendOnce();
    } on ApiException catch (error) {
      // koneksi putus sesaat → ulangi sekali; file yang sama aman diunggah lagi
      if (error.message != offlineMessage) rethrow;
      await Future<void>.delayed(_retryDelays.first);
      response = await sendOnce();
    }
    final data = await _decode(response, hadToken: token != null);
    if (data case {'url': final String url}) return url;
    throw ApiException(
      response.statusCode,
      'Upload gagal, coba file yang lebih kecil (maks. 4 MB).',
    );
  }

  /// Bangunkan server diam-diam begitu layar masuk/daftar dibuka, supaya saat tombol ditekan sudah siap.
  void warmUp() {
    final now = DateTime.now();
    if (_lastWarmUp != null && now.difference(_lastWarmUp!) < const Duration(minutes: 1)) return;
    _lastWarmUp = now;
    unawaited(client.get(Uri.parse('$apiUrl/api/health')).then((_) {}, onError: (_) {}));
  }

  Future<http.Response> _deliver(
    http.BaseRequest request,
    Duration timeout,
    String slowMessage,
  ) async {
    try {
      return await client.send(request).then(http.Response.fromStream).timeout(timeout);
    } on TimeoutException {
      throw ApiException(0, slowMessage);
    } catch (_) {
      throw const ApiException(0, offlineMessage);
    }
  }

  Future<dynamic> _decode(http.Response response, {required bool hadToken}) async {
    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // balasan kosong atau bukan JSON, misalnya file terlalu besar ditolak server
    }
    final status = response.statusCode;
    if (status >= 200 && status < 300) return data;
    if (status == 401 && hadToken) {
      await tokens.write(null);
      onUnauthorized();
    }
    if (status == 413) throw ApiException(status, 'Ukuran file terlalu besar (maks. 4 MB).');
    throw ApiException(status, messageFromResponse(status, data));
  }
}

String mimeTypeOf(XFile file) {
  if (file.mimeType case final String type when type.contains('/')) return type;
  return switch (file.name.toLowerCase().split('.').last) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    _ => 'image/jpeg',
  };
}
