import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/parent_home.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/parent_home.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/checkin_card.dart';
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
import 'add_child.dart';
import 'quick_question_card.dart';

/// Beranda orang tua.
class ParentHomeScreen extends ConsumerStatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  ConsumerState<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends ConsumerState<ParentHomeScreen> {
  String? _childId;

  Future<int?> _claim() async {
    final notifier = ref.read(parentHomeProvider.notifier);
    if (ref.read(parentHomeProvider).requireValue.children.isEmpty) {
      await showAlert(
        context,
        'Check-in belum tersedia',
        'Tambahkan profil anak dulu untuk mulai check-in harian.',
      );
      return null;
    }
    try {
      return await notifier.claimCheckin();
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Check-in belum berhasil', errorMessage(error));
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(parentHomeProvider);
    final home = async.value;
    final child =
        home?.children.where((child) => child.id == _childId).firstOrNull ??
        home?.children.firstOrNull;

    return AppScreen(
      children: [
        _Greeting(name: home?.name, child: child, unread: (home?.unread ?? 0) > 0),
        if (home == null)
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(parentHomeProvider),
          )
        else ...[
          EdgeScroll(
            children: [
              for (final other in home.children)
                _ChildChip(
                  child: other,
                  selected: other == child,
                  onTap: () => setState(() => _childId = other.id),
                ),
              _AddChildButton(onTap: () => startAddChild(context, ref)),
            ],
          ),
          HeroBanner(
            title: 'Temukan shadow teacher untuk ${child?.name ?? 'si kecil'}!',
            image: const AssetImage('assets/images/heroes/parent-hero.jpg'),
            onTap: () => context.push('/cari-teacher'),
          ),
          // pertanyaan dari teacher tampil dulu; setelah dijawab berganti jadi check-in
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: switch (home.question) {
              final question? => QuickQuestionCard(key: ValueKey(question.id), question: question),
              null => CheckinCard(week: home.checkin, points: home.points, onClaim: _claim),
            },
          ),
          const SectionHeader('Teacher saat ini'),
          if (home.teachers.isEmpty)
            _NoTeacherCard(childName: child?.name ?? 'si kecil')
          else
            EdgeScroll(
              spacing: 12,
              children: [for (final teacher in home.teachers) _ActiveTeacherCard(teacher)],
            ),
          const _ConsultationCard(),
          if (home.observations
                  .where((report) => !ref.watch(readObservationsProvider).contains(report.id))
                  .firstOrNull
              case final report?)
            _ObservationCard(report),
          const DoobieCard(
            message:
                'Temukan pendamping yang tepat, pantau perkembangan si kecil dan dapatkan dukungan '
                'dalam setiap langkah tumbuh kembangnya.',
          ),
          PlusCard(active: home.plus, highlights: parentPlusHighlights),
        ],
      ],
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting({required this.name, required this.child, required this.unread});

  final String? name;
  final Child? child;
  final bool unread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final style = AppFonts.heading(28, height: 36);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      text: 'Halo, ',
                      children: [
                        TextSpan(
                          text: name ?? session?.nickname ?? '',
                          style: const TextStyle(color: AppColors.primary),
                        ),
                      ],
                    ),
                    style: style,
                  ),
                ),
                AppText(
                  child == null
                      ? 'Semoga harimu menyenangkan.'
                      : 'Semoga hari ini menyenangkan untuk ${child!.name}.',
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
            onTap: () => context.push('/profil'),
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

class _ChildChip extends StatelessWidget {
  const _ChildChip({required this.child, required this.selected, required this.onTap});

  final Child child;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      selected: selected,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : null,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: selected ? AppShadow.button : null,
        ),
        child: Row(
          spacing: 8,
          children: [
            BearAvatar(gender: child.gender, size: 30),
            AppText(
              child.name,
              style: AppFonts.bodyBold(15, color: selected ? Colors.white : null),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddChildButton extends StatelessWidget {
  const _AddChildButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      label: 'Tambah anak',
      onTap: onTap,
      child: const CustomPaint(
        painter: _DashedCircle(),
        child: SizedBox.square(
          dimension: 36,
          child: Icon(Feather.plus, size: 18, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _DashedCircle extends CustomPainter {
  const _DashedCircle();

  static const _dashes = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = (Offset.zero & size).deflate(0.75);
    const step = 6.283185 / _dashes;
    for (var i = 0; i < _dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle oldDelegate) => false;
}

class _NoTeacherCard extends StatelessWidget {
  const _NoTeacherCard({required this.childName});

  final String childName;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      onTap: () => context.push('/cari-teacher'),
      child: Row(
        spacing: 12,
        children: [
          const Icon(Mci.accountSearchOutline, size: 24, color: AppColors.primary),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText('Belum ada teacher aktif', style: AppFonts.bodyBold(15)),
                AppText(
                  'Cari shadow teacher yang cocok untuk $childName.',
                  variant: AppTextVariant.caption,
                ),
              ],
            ),
          ),
          const Icon(Feather.chevronRight, size: 20, color: AppColors.primary),
        ],
      ),
    );
  }
}

class _ActiveTeacherCard extends StatelessWidget {
  const _ActiveTeacherCard(this.teacher);

  final ActiveTeacher teacher;

  @override
  Widget build(BuildContext context) {
    final chatId = teacher.chatId;
    return Tappable(
      onTap: () => context.push(chatId == null ? '/profil-teacher/${teacher.id}' : '/chat/$chatId'),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadow.button,
        ),
        child: Column(
          spacing: 10,
          children: [
            Row(
              spacing: 8,
              children: [
                Avatar(name: teacher.name, url: teacher.avatarUrl, size: 34, ring: Colors.white),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 4,
                        children: [
                          Flexible(
                            child: AppText(
                              teacher.name,
                              maxLines: 1,
                              style: AppFonts.bodyBold(16, color: Colors.white),
                            ),
                          ),
                          const Icon(Mci.checkDecagram, size: 16, color: Colors.white),
                        ],
                      ),
                      AppText(
                        'Sesi berikutnya:',
                        style: AppFonts.body(11, color: const Color(0xCCFFFFFF)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  const Icon(Feather.calendar, size: 13, color: AppColors.primary),
                  Flexible(
                    child: AppText(
                      teacher.next,
                      maxLines: 1,
                      style: AppFonts.bodyBold(12, height: 16, color: AppColors.primaryDark),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  const _ConsultationCard();

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: () => context.push('/konsultasi'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.red,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: AppShadow.clay,
        ),
        child: Row(
          spacing: 14,
          children: [
            const CircleAvatar(
              radius: 23,
              backgroundColor: Colors.white,
              child: Icon(Mci.stethoscope, size: 24, color: AppColors.red),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'Konsultasi Psikolog',
                    style: AppFonts.headingSemiBold(17, color: Colors.white),
                  ),
                  AppText(
                    'Jadwalkan sesi evaluasi tumbuh kembang',
                    style: AppFonts.body(13, color: const Color(0xD9FFFFFF)),
                  ),
                ],
              ),
            ),
            const Icon(Feather.chevronRight, size: 22, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _ObservationCard extends StatelessWidget {
  const _ObservationCard(this.report);

  final ObservationSummary report;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      edge: AppColors.redSoft,
      onTap: () => context.push('/observasi/${report.id}'),
      child: Row(
        spacing: 12,
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.redSoft,
            child: Icon(Mci.clipboardTextOutline, size: 22, color: AppColors.red),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText('Laporan observasi baru', style: AppFonts.bodyBold(15)),
                AppText(
                  '${withoutTitle(report.psychologist)} · untuk ${report.child}',
                  maxLines: 1,
                  variant: AppTextVariant.caption,
                ),
              ],
            ),
          ),
          const Pill('Baca', tone: Tone.red, solid: true, trailingIcon: Feather.arrowRight),
        ],
      ),
    );
  }
}
