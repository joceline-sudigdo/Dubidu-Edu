import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/teacher_home.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/engagements.dart';
import '../../services/session.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/checkin_card.dart';
import '../../widgets/child_chip.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/doobie_card.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/pill.dart';
import '../../widgets/plus_card.dart';
import '../../widgets/tappable.dart';

/// Beranda shadow teacher.
class TeacherHomeScreen extends ConsumerStatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  ConsumerState<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends ConsumerState<TeacherHomeScreen> {
  static const _maxApplications = 10;

  Future<int?> _claim() async {
    if (ref.read(teacherHomeProvider).requireValue.children.isEmpty) {
      await showAlert(
        context,
        'Check-in belum tersedia',
        'Check-in harian bisa dimulai setelah kamu mendampingi anak pertamamu.',
      );
      return null;
    }
    try {
      return await ref.read(teacherHomeProvider.notifier).claimCheckin();
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Check-in belum berhasil', errorMessage(error));
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(teacherHomeProvider);
    final home = async.value;
    final applications = ref.watch(applicationsProvider).value ?? const <Application>[];

    return AppScreen(
      children: [
        _Greeting(home),
        if (home == null)
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(teacherHomeProvider),
          )
        else ...[
          if (home.children.isNotEmpty)
            EdgeScroll(
              children: [
                for (final child in home.children)
                  ChildChip(
                    child: child,
                    selected: false,
                    onTap: () => context.push('/teacher/anak/${child.id}'),
                  ),
              ],
            ),
          HeroBanner(
            title: 'Yuk, cari anak yang butuh bantuan!',
            subtitle: 'Lihat profil kebutuhan anak dan ajukan diri sekarang.',
            image: const AssetImage('assets/images/heroes/teacher-hero.jpeg'),
            onTap: () => context.push('/teacher/cari-anak'),
          ),
          CheckinCard(week: home.checkin, points: home.points, onClaim: _claim),
          const SectionHeader('Jadwal kamu'),
          _TodayCard(home.today),
          if (applications.isNotEmpty) ...[
            const SectionHeader('Pengajuan Aktif'),
            EdgeScroll(
              spacing: 12,
              children: [
                for (final application in applications.take(_maxApplications))
                  _ApplicationCard(application),
              ],
            ),
          ],
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(child: _EarningsCard(home)),
                Expanded(child: _SessionsCard(home)),
              ],
            ),
          ),
          const DoobieCard(
            message:
                'Cek rekomendasi murid baru, kelola laporan harian, atau konsultasi modul belajar '
                'bersama Doobie AI.',
          ),
          PlusCard(active: home.plus, highlights: teacherPlusHighlights),
        ],
      ],
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting(this.home);

  /// `null` selama datanya dimuat.
  final TeacherHome? home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final verified = home?.verified;
    final unread = (home?.unread ?? 0) > 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: Text.rich(
                          TextSpan(
                            text: 'Halo, ',
                            children: [
                              TextSpan(
                                text: home?.name ?? session?.nickname ?? '',
                                style: const TextStyle(color: AppColors.primary),
                              ),
                            ],
                          ),
                          style: AppFonts.heading(28, height: 36),
                        ),
                      ),
                    ),
                    if (verified ?? false)
                      const Icon(
                        Mci.checkDecagram,
                        size: 22,
                        color: AppColors.primary,
                        semanticLabel: 'Terverifikasi',
                      ),
                  ],
                ),
                AppText(
                  verified ?? true
                      ? 'Siap membantu anak-anak hari ini?'
                      : 'Profilmu sedang diverifikasi tim Dubidu. Lengkapi profil & dokumen sambil '
                            'menunggu.',
                  variant: AppTextVariant.caption,
                ),
              ],
            ),
          ),
          CircleIconButton(
            icon: Feather.bell,
            label: unread ? 'Notifikasi, ada yang baru' : 'Notifikasi',
            color: AppColors.primary,
            dot: unread,
            onTap: () => context.push('/notifikasi'),
          ),
          Tappable(
            label: 'Profil',
            onTap: () => context.push('/teacher/profil'),
            child: Avatar(
              name: session?.name ?? '',
              url: session?.avatarUrl,
              size: 40,
              ring: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard(this.sessions);

  final List<TodaySession> sessions;

  @override
  Widget build(BuildContext context) => ClayCard(
    onTap: () => context.go('/teacher/jadwal'),
    child: Row(
      spacing: 12,
      children: [
        const CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primarySoft,
          child: Icon(Feather.calendar, size: 20, color: AppColors.primary),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              AppText('Jadwal Hari Ini', style: AppFonts.bodyBold(15)),
              if (sessions.isEmpty)
                const AppText(
                  'Belum ada sesi hari ini. Waktunya istirahat!',
                  variant: AppTextVariant.caption,
                ),
              for (final session in sessions)
                AppText(
                  '${session.time} • Sesi dengan ${session.childName}!',
                  variant: AppTextVariant.caption,
                ),
            ],
          ),
        ),
        const Pill('Detail', tone: Tone.blue, trailingIcon: Feather.arrowRight),
      ],
    ),
  );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard(this.application);

  final Application application;

  @override
  Widget build(BuildContext context) {
    final info = [
      ?application.childGrade,
      ?application.childCondition,
    ].where((text) => text != '-').join(' · ');
    return Tappable(
      onTap: () => application.awaitsTeacher
          ? context.push('/teacher/permintaan/${application.id}')
          : context.go('/teacher/riwayat'),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadow.button,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Row(
              spacing: 8,
              children: [
                BearAvatar(gender: application.childGender, size: 34),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        application.childName,
                        maxLines: 1,
                        style: AppFonts.bodyBold(16, color: Colors.white),
                      ),
                      if (info.isNotEmpty)
                        AppText(
                          info,
                          maxLines: 1,
                          style: AppFonts.body(11, color: const Color(0xCCFFFFFF)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Pill(
              application.awaitsTeacher ? 'Perlu Jawabanmu' : application.status.label,
              tone: application.status.tone,
              background: Colors.white,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  const _EarningsCard(this.home);

  final TeacherHome home;

  @override
  Widget build(BuildContext context) {
    final growth = home.growthPercent;
    final down = growth < 0;
    final color = down ? AppColors.red : AppColors.green;
    return ClayCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/pencairan'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          const AppText('Pendapatan', variant: AppTextVariant.caption),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AppText(
              formatRupiahShort(home.earnings),
              style: AppFonts.heading(22, height: 30, color: AppColors.primaryDark),
            ),
          ),
          Row(
            spacing: 4,
            children: [
              Icon(down ? Feather.trendingDown : Feather.trendingUp, size: 13, color: color),
              Expanded(
                child: AppText(
                  '${down ? '' : '+'}$growth% minggu ini',
                  style: AppFonts.body(12, color: color),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionsCard extends StatelessWidget {
  const _SessionsCard(this.home);

  final TeacherHome home;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.all(14),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          const AppText('Sesi selesai', variant: AppTextVariant.caption),
          AppText(
            '${home.done}',
            style: AppFonts.heading(22, height: 30, color: AppColors.primaryDark),
          ),
          Row(
            children: [
              Expanded(
                child: AppText(
                  'Target: ${home.target} sesi',
                  style: AppFonts.body(12, color: AppColors.textSecondary),
                ),
              ),
              AppText(
                '${(home.progress * 100).round()}%',
                style: AppFonts.bodyBold(12, color: AppColors.primary),
              ),
            ],
          ),
          LinearProgressIndicator(
            value: home.progress,
            minHeight: 7,
            color: AppColors.primary,
            backgroundColor: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    ),
  );
}
