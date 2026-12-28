import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

class DubiduApp extends StatefulWidget {
  const DubiduApp({super.key, this.router});

  /// Hanya diisi saat pengujian.
  final GoRouter? router;

  @override
  State<DubiduApp> createState() => _DubiduAppState();
}

class _DubiduAppState extends State<DubiduApp> {
  late final _router = widget.router ?? createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Dubidu',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _router,
    );
  }
}
