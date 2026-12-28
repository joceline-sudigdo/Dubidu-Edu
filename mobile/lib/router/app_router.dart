import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/onboarding/onboarding_screen.dart';
import '../screens/pending_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../services/onboarding_storage.dart';
import '../widgets/role_tab_bar.dart';

/// Tab tiap peran. Alamatnya `<awalan>/<nama tab>`, misalnya `/teacher/jadwal`.
enum RoleTabs {
  parent('', [AppTab.beranda, AppTab.chat, AppTab.jadwal, AppTab.riwayat, AppTab.komunitas]),
  teacher('/teacher', [
    AppTab.beranda,
    AppTab.chat,
    AppTab.jadwal,
    AppTab.riwayat,
    AppTab.komunitas,
  ]),
  psychologist('/psikolog', [
    AppTab.beranda,
    AppTab.chat,
    AppTab.verifikasi,
    AppTab.jadwal,
    AppTab.komunitas,
  ]);

  const RoleTabs(this.prefix, this.tabs);

  final String prefix;
  final List<AppTab> tabs;

  String get home => '$prefix/beranda';
}

GoRouter createRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => NoTransitionPage(
        child: SplashScreen(
          onFinish: () async {
            final seen = await hasSeenOnboarding();
            if (context.mounted) context.go(seen ? '/login' : '/onboarding');
          },
        ),
      ),
    ),
    GoRoute(
      path: '/onboarding',
      pageBuilder: (context, state) => _fade(
        OnboardingScreen(
          onFinish: () async {
            await markOnboardingSeen();
            if (context.mounted) context.go('/login');
          },
        ),
      ),
    ),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) => _fade(
        PendingScreen(
          title: 'Masuk',
          links: {
            'Lihat tab orang tua': RoleTabs.parent.home,
            'Lihat tab shadow teacher': RoleTabs.teacher.home,
            'Lihat tab psikolog': RoleTabs.psychologist.home,
          },
        ),
      ),
    ),
    for (final role in RoleTabs.values) _tabs(role),
  ],
);

StatefulShellRoute _tabs(RoleTabs role) => StatefulShellRoute.indexedStack(
  pageBuilder: (context, state, shell) => _fade(
    Scaffold(
      body: shell,
      bottomNavigationBar: RoleTabBar(
        tabs: role.tabs,
        index: shell.currentIndex,
        // tab yang sedang aktif diketuk lagi → kembali ke halaman awal tab itu
        onSelect: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
      ),
    ),
  ),
  branches: [
    for (final tab in role.tabs)
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '${role.prefix}/${tab.name}',
            builder: (context, state) => PendingScreen(title: tab.label),
          ),
        ],
      ),
  ],
);

CustomTransitionPage<void> _fade(Widget child) => CustomTransitionPage(
  child: child,
  transitionsBuilder: (context, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);
