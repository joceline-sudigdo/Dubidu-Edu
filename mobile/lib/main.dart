import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'services/auth_service.dart';
import 'services/push.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);

  final container = ProviderContainer();
  // sesi tersimpan dibaca dulu supaya halaman yang dibuka langsung tidak terlempar ke login,
  // lalu dicocokkan dengan server di belakang layar
  await container.read(authProvider).restore();
  unawaited(container.read(authProvider).refresh());
  unawaited(container.read(pushProvider).start());
  runApp(UncontrolledProviderScope(container: container, child: const DubiduApp()));
}
