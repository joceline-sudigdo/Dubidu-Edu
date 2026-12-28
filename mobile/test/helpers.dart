import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:dubidu/app.dart';
import 'package:dubidu/router/app_router.dart';
import 'package:dubidu/services/api_client.dart';
import 'package:dubidu/services/session.dart';
import 'package:dubidu/services/token_store.dart';
import 'package:dubidu/widgets/app_text_field.dart';
import 'package:dubidu/widgets/upload_box.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class MemoryTokenStore implements TokenStore {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String? value) async => token = value;
}

class FakeFilePicker extends FilePicker {
  const FakeFilePicker();

  @override
  Future<XFile?> photo() async => XFile.fromData(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    ),
    name: 'ktp.png',
    mimeType: 'image/png',
  );

  @override
  Future<List<XFile>> photos({required int limit}) async => [(await photo())!];

  @override
  Future<XFile?> pdf() async =>
      XFile.fromData(utf8.encode('%PDF-1.4'), name: 'dokumen.pdf', mimeType: 'application/pdf');
}

typedef Reply = (int status, Object? body);

/// Server tiruan di memori. Kunci [replies]: `'POST /auth/login'`. Permintaan lain dijawab 404.
class FakeServer {
  final Map<String, Reply Function(dynamic body)> replies = {};
  final List<(String route, dynamic body)> calls = [];

  late final client = MockClient((request) async {
    final route =
        '${request.method} ${request.url.path.replaceFirst('/api', '')}'
        '${request.url.hasQuery ? '?${request.url.query}' : ''}';
    final isJson = request.headers['Content-Type']?.contains('json') ?? false;
    final body = isJson ? jsonDecode(request.body) : null; // unggahan berisi data biner
    calls.add((route, body));
    final (status, data) = replies[route]?.call(body) ?? (404, {'error': 'Data tidak ditemukan.'});
    if (status == 0) throw http.ClientException('offline');
    return http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      status,
      headers: {'content-type': 'application/json'},
    );
  });

  Iterable<String> get routes => calls.map((call) => call.$1);

  dynamic bodyOf(String route) => calls.lastWhere((call) => call.$1 == route).$2;
}

Map<String, dynamic> userJson(UserRole role) => {
  'id': 'u1',
  'role': role.code,
  'fullName': 'Devi Lestari',
  'nickname': 'Devi',
};

class TestApp {
  TestApp({this.overrides = const []});

  final List<Override> overrides;
  final server = FakeServer();
  final tokens = MemoryTokenStore();
  late final ProviderContainer container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      httpClientProvider.overrideWithValue(server.client),
      tokenStoreProvider.overrideWithValue(tokens),
      filePickerProvider.overrideWithValue(const FakeFilePicker()),
      initialLocationProvider.overrideWith((ref) => _location),
      ...overrides,
    ],
  );
  String _location = '/';

  String get path => container.read(routerProvider).state.uri.toString();

  void go(String path) => container.read(routerProvider).go(path);

  void signInAs(UserRole role) {
    tokens.token = 'token';
    container.read(sessionProvider.notifier).set(Session.fromUser(userJson(role))!);
  }

  Future<void> pump(
    WidgetTester tester,
    String location, {
    Size size = const Size(390, 844),
  }) async {
    _location = location;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    // latar puzzle bergerak terus; dimatikan supaya pumpAndSettle bisa selesai
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.reset);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const DubiduApp()),
    );
    await tester.pumpAndSettle();
  }
}

void useMemoryStorage() => setUp(() {
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
});

extension FormTester on WidgetTester {
  /// Teks yang disalin selama pengujian, terbaru di akhir.
  List<String> watchClipboard() {
    final copied = <String>[];
    final messenger = binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add(call.arguments['text'] as String);
        return null;
      });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    return copied;
  }

  Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((widget) => widget is AppTextField && widget.label == label),
    matching: find.byType(EditableText),
  );

  Future<void> fill(String label, String text) async {
    await ensureVisible(field(label));
    await enterText(field(label), text);
    await pump();
  }

  Future<void> tapLabel(String label) async {
    final target = find.bySemanticsLabel(label).last;
    await ensureVisible(target);
    await pumpAndSettle();
    await tapAt(getCenter(target));
    await pumpAndSettle();
  }

  /// Isi kolom berdasarkan tulisan petunjuknya.
  Future<void> write(String hint, String text) async {
    await enterText(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.decoration?.hintText == hint,
      ),
      text,
    );
    await pump();
  }

  Future<void> tapText(String text) async {
    final target = find.text(text).last;
    await ensureVisible(target);
    await pumpAndSettle();
    await tapAt(getCenter(target)); // area ketuk (Tappable) berada di atas teksnya
    await pumpAndSettle();
  }
}
