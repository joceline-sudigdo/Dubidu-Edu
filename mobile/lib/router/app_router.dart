import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/registration.dart';
import '../screens/account/help_screen.dart';
import '../screens/account/payment_methods_screen.dart';
import '../screens/account/profile_screen.dart';
import '../screens/account/settings_screen.dart';
import '../screens/auth/child_data_screen.dart';
import '../screens/auth/child_needs_screen.dart';
import '../screens/auth/identity_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/auth/teacher_agreement_screen.dart';
import '../screens/auth/teacher_education_screen.dart';
import '../screens/auth/teacher_experience_screen.dart';
import '../screens/auth/teacher_terms_screen.dart';
import '../screens/chat/chat_list_screen.dart';
import '../screens/chat/chat_room_screen.dart';
import '../screens/community/community_screen.dart';
import '../screens/community/post_screen.dart';
import '../screens/community/saved_posts_screen.dart';
import '../screens/consultation/booking_screen.dart';
import '../screens/consultation/observation_screen.dart';
import '../screens/consultation/observations_screen.dart';
import '../screens/consultation/psychologists_screen.dart';
import '../screens/contract/contract_screen.dart';
import '../screens/doobie/doobie_screen.dart';
import '../screens/legal/legal_screen.dart';
import '../screens/notification/notifications_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/parent/compare_teachers_screen.dart';
import '../screens/parent/find_teacher_screen.dart';
import '../screens/parent/growth_timeline_screen.dart';
import '../screens/parent/history_screen.dart';
import '../screens/parent/home_screen.dart';
import '../screens/parent/report_calendar.dart';
import '../screens/parent/report_card_screen.dart';
import '../screens/parent/review_screen.dart';
import '../screens/parent/teacher_profile_screen.dart';
import '../screens/payment/payment_screen.dart';
import '../screens/payment/payout_account_screen.dart';
import '../screens/payment/payout_screen.dart';
import '../screens/payment/transactions_screen.dart';
import '../screens/plus/plus_screen.dart';
import '../screens/psychologist/home_screen.dart';
import '../screens/psychologist/my_profile_screen.dart';
import '../screens/psychologist/review_applicant_screen.dart';
import '../screens/psychologist/schedule_screen.dart';
import '../screens/psychologist/session_screen.dart';
import '../screens/psychologist/verification_screen.dart';
import '../screens/rewards/rewards_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/teacher/child_screen.dart';
import '../screens/teacher/compare_children_screen.dart';
import '../screens/teacher/daily_report_screen.dart';
import '../screens/teacher/find_child_screen.dart';
import '../screens/teacher/history_screen.dart';
import '../screens/teacher/home_screen.dart';
import '../screens/teacher/my_profile_screen.dart';
import '../screens/teacher/report_screen.dart';
import '../screens/teacher/request_screen.dart';
import '../screens/teacher/reviews_screen.dart';
import '../screens/teacher/schedule_screen.dart';
import '../services/onboarding_storage.dart';
import '../services/session.dart';
import '../widgets/app_screen.dart';
import '../widgets/doobie_card.dart';
import '../widgets/role_tab_bar.dart';
import 'role_tabs.dart';

/// Diganti di pengujian. Di web alamat di browser yang dipakai.
final initialLocationProvider = Provider((ref) => '/');

final routerProvider = Provider<GoRouter>((ref) {
  // sesi berubah (masuk, keluar, token habis) → aturan akses diperiksa lagi
  final sessionChanged = ValueNotifier(0);
  ref
    ..listen(sessionProvider.select((session) => session?.role), (_, _) => sessionChanged.value++)
    ..onDispose(sessionChanged.dispose);

  final router = GoRouter(
    initialLocation: ref.watch(initialLocationProvider),
    refreshListenable: sessionChanged,
    redirect: (context, state) => _guard(
      state.matchedLocation,
      ref.read(sessionProvider)?.role,
      hasAccountForm: ref.read(registrationProvider).hasAccount,
    ),
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => NoTransitionPage(
          child: SplashScreen(
            onFinish: () async {
              final role = ref.read(sessionProvider)?.role;
              final next = role != null
                  ? role.tabs.home
                  : await hasSeenOnboarding()
                  ? '/login'
                  : '/onboarding';
              if (context.mounted) context.go(next);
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
      GoRoute(path: '/login', pageBuilder: (context, state) => _fade(const LoginScreen())),
      GoRoute(path: '/lupa-sandi', builder: (context, state) => const ResetPasswordScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(
        path: '/parent/identity',
        builder: (context, state) =>
            IdentityScreen(teacher: state.uri.queryParameters['role'] == 'teacher'),
      ),
      GoRoute(path: '/parent/child-data', builder: (context, state) => const ChildDataScreen()),
      GoRoute(path: '/parent/child-needs', builder: (context, state) => const ChildNeedsScreen()),
      GoRoute(
        path: '/daftar-teacher/syarat',
        builder: (context, state) => const TeacherTermsScreen(),
      ),
      GoRoute(
        path: '/daftar-teacher/pendidikan',
        builder: (context, state) => const TeacherEducationScreen(),
      ),
      GoRoute(
        path: '/daftar-teacher/pengalaman',
        builder: (context, state) => const TeacherExperienceScreen(),
      ),
      GoRoute(
        path: '/daftar-teacher/persetujuan',
        builder: (context, state) => const TeacherAgreementScreen(),
      ),
      GoRoute(
        path: '/legal/:type',
        builder: (context, state) => LegalScreen(
          type: LegalType.values.asNameMap()[state.pathParameters['type']] ?? LegalType.terms,
        ),
      ),
      GoRoute(path: '/cari-teacher', builder: (context, state) => const FindTeacherScreen()),
      GoRoute(
        path: '/profil-teacher/:id',
        builder: (context, state) => TeacherProfileScreen(
          id: state.pathParameters['id']!,
          childId: state.uri.queryParameters['child'],
        ),
      ),
      GoRoute(
        path: '/bandingkan-teacher',
        builder: (context, state) => CompareTeachersScreen(
          teacherIds: (state.uri.queryParameters['a'] ?? '', state.uri.queryParameters['b'] ?? ''),
          childId: state.uri.queryParameters['child'],
        ),
      ),
      GoRoute(
        path: '/tambah-anak',
        builder: (context, state) => const ChildDataScreen(adding: true),
      ),
      GoRoute(
        path: '/tambah-anak/kebutuhan',
        builder: (context, state) => const ChildNeedsScreen(adding: true),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => ChatRoomScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/postingan/:id',
        builder: (context, state) => PostScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/tersimpan', builder: (context, state) => const SavedPostsScreen()),
      GoRoute(
        path: '/doobie',
        builder: (context, state) => DoobieScreen(
          request: switch (state.extra) {
            final DoobieRequest request => request,
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: '/kontrak/:id',
        builder: (context, state) => ContractScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/report-card',
        builder: (context, state) =>
            const ReportCalendarScreen(header: ScreenHeader(title: 'Report Card')),
      ),
      GoRoute(
        path: '/report-card/:id',
        builder: (context, state) => ReportCardScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/growth-timeline',
        builder: (context, state) =>
            GrowthTimelineScreen(childId: state.uri.queryParameters['anak']),
      ),
      GoRoute(
        path: '/beri-ulasan',
        builder: (context, state) => ReviewScreen(reportId: state.uri.queryParameters['laporan']),
      ),
      GoRoute(path: '/plus', builder: (context, state) => const PlusScreen()),
      GoRoute(path: '/rewards', builder: (context, state) => const RewardsScreen()),
      GoRoute(
        path: '/pembayaran/:id',
        builder: (context, state) => PaymentScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/riwayat-transaksi', builder: (context, state) => const TransactionsScreen()),
      GoRoute(path: '/notifikasi', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/profil', builder: (context, state) => const ProfileScreen()),
      GoRoute(path: '/pengaturan', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: '/bantuan', builder: (context, state) => const HelpScreen()),
      GoRoute(
        path: '/metode-pembayaran',
        builder: (context, state) => ref.read(sessionProvider)?.role == UserRole.parent
            ? const PaymentMethodsScreen()
            : const PayoutAccountScreen(),
      ),
      GoRoute(path: '/konsultasi', builder: (context, state) => const PsychologistsScreen()),
      // tautan notifikasi "hasil konsultasi sudah ada"
      GoRoute(
        path: '/konsultasi/:id',
        redirect: (context, state) => '/observasi/${state.pathParameters['id']}',
      ),
      GoRoute(
        path: '/pesan-konsultasi/:id',
        builder: (context, state) => BookingScreen(psychologistId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/observasi', builder: (context, state) => const ObservationsScreen()),
      GoRoute(
        path: '/observasi/:id',
        builder: (context, state) => ObservationScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/teacher/cari-anak', builder: (context, state) => const FindChildScreen()),
      GoRoute(
        path: '/teacher/bandingkan-anak',
        builder: (context, state) => CompareChildrenScreen(
          childIds: (state.uri.queryParameters['a'] ?? '', state.uri.queryParameters['b'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/teacher/anak/:id',
        builder: (context, state) => ChildScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/teacher/permintaan/:id',
        builder: (context, state) => RequestScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/teacher/laporan',
        builder: (context, state) =>
            TeacherReportScreen(childId: state.uri.queryParameters['anak']),
      ),
      GoRoute(
        path: '/teacher/laporan-harian',
        builder: (context, state) =>
            DailyReportScreen(sessionId: state.uri.queryParameters['sesi']),
      ),
      GoRoute(path: '/teacher/profil', builder: (context, state) => const MyProfileScreen()),
      GoRoute(path: '/teacher/ulasan', builder: (context, state) => const ReviewsScreen()),
      GoRoute(path: '/pencairan', builder: (context, state) => const PayoutScreen()),
      GoRoute(
        path: '/psikolog/konsultasi/:id',
        builder: (context, state) => SessionScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/psikolog/tinjau/:id',
        builder: (context, state) => ReviewApplicantScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/psikolog/profil',
        builder: (context, state) => const PsychologistProfileScreen(),
      ),
      for (final role in RoleTabs.values) _tabs(role),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Alamat pengganti kalau halaman tidak boleh dibuka, atau `null` kalau boleh.
String? _guard(String path, UserRole? role, {required bool hasAccountForm}) {
  // langkah pendaftaran butuh data akun dari layar daftar (hilang kalau web dimuat ulang)
  if (path.startsWith('/parent/') || path.startsWith('/daftar-teacher/')) {
    return hasAccountForm ? null : '/register';
  }
  const open = {'/', '/onboarding', '/login', '/lupa-sandi', '/register'};
  if (open.contains(path) || path.startsWith('/legal/')) return null;
  if (role == null) return '/login';

  // halaman milik peran lain → beranda peran sendiri
  final owner = path.startsWith('/teacher/')
      ? RoleTabs.teacher
      : path.startsWith('/psikolog/')
      ? RoleTabs.psychologist
      : RoleTabs.parent.paths.contains(path) ||
            path == '/report-card' ||
            _parentOnly.any(path.startsWith)
      ? RoleTabs.parent
      : null;
  if (path == '/pencairan' && role == UserRole.parent) return role.tabs.home;
  return owner == null || owner == role.tabs ? null : role.tabs.home;
}

/// Awalan alamat halaman khusus orang tua, selain tabnya.
const _parentOnly = [
  '/cari-teacher',
  '/profil-teacher/',
  '/bandingkan-teacher',
  '/tambah-anak',
  '/growth-timeline',
  '/beri-ulasan',
  '/profil',
  '/konsultasi',
  '/pesan-konsultasi/',
  '/observasi',
];

StatefulShellRoute _tabs(RoleTabs role) => StatefulShellRoute.indexedStack(
  pageBuilder: (context, state, shell) => _fade(_TabShell(role: role, shell: shell)),
  branches: [
    for (final tab in role.tabs)
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '${role.prefix}/${tab.name}',
            builder: (context, state) => switch (tab) {
              AppTab.beranda => switch (role) {
                RoleTabs.parent => const ParentHomeScreen(),
                RoleTabs.teacher => const TeacherHomeScreen(),
                RoleTabs.psychologist => const PsychologistHomeScreen(),
              },
              AppTab.jadwal => switch (role) {
                RoleTabs.parent => const ReportCalendarScreen(title: 'Jadwal'),
                RoleTabs.teacher => const TeacherScheduleScreen(),
                RoleTabs.psychologist => const PsychologistScheduleScreen(),
              },
              AppTab.riwayat =>
                role == RoleTabs.parent
                    ? const ParentHistoryScreen()
                    : const TeacherHistoryScreen(),
              AppTab.verifikasi => const VerificationScreen(),
              AppTab.chat => const ChatListScreen(),
              AppTab.komunitas => const CommunityScreen(),
            },
          ),
        ],
      ),
  ],
);

class _TabShell extends StatefulWidget {
  const _TabShell({required this.role, required this.shell});

  final RoleTabs role;
  final StatefulNavigationShell shell;

  @override
  State<_TabShell> createState() => _TabShellState();
}

class _TabShellState extends State<_TabShell> {
  final _reselected = ValueNotifier(0);

  @override
  void dispose() {
    _reselected.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    return TabReselect(
      notifier: _reselected,
      child: Scaffold(
        body: shell,
        bottomNavigationBar: RoleTabBar(
          tabs: widget.role.tabs,
          index: shell.currentIndex,
          onSelect: (index) {
            if (index == shell.currentIndex) _reselected.value++;
            shell.goBranch(index);
          },
        ),
      ),
    );
  }
}

CustomTransitionPage<void> _fade(Widget child) => CustomTransitionPage(
  child: child,
  transitionsBuilder: (context, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);
