import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/report.dart';
import '../../models/tone.dart';
import '../../services/parent_home.dart';
import '../../services/reports.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/child_switcher.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';

const _maxScore = 5;

/// Perkembangan anak dari minggu ke minggu.
class GrowthTimelineScreen extends ConsumerStatefulWidget {
  const GrowthTimelineScreen({super.key, this.childId});

  /// Anak yang ditampilkan pertama kali.
  final String? childId;

  @override
  ConsumerState<GrowthTimelineScreen> createState() => _GrowthTimelineScreenState();
}

class _GrowthTimelineScreenState extends ConsumerState<GrowthTimelineScreen> {
  late String? _childId = widget.childId;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(parentHomeProvider);
    final home = async.value;
    final child =
        home?.children.where((child) => child.id == _childId).firstOrNull ??
        home?.children.firstOrNull;
    final reports = child == null ? null : ref.watch(childReportsProvider(child.id));
    const empty = EmptyState(
      title: 'Belum ada data perkembangan',
      subtitle: 'Grafik muncul setelah shadow teacher mengirim report card sesi pertama.',
    );

    return AppScreen(
      header: const ScreenHeader(title: 'Growth Timeline'),
      children: [
        if (home == null)
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(parentHomeProvider),
          )
        else if (child == null)
          empty
        else ...[
          ChildSwitcher(
            value: child,
            children: home.children,
            onChanged: (child) => setState(() => _childId = child.id),
          ),
          ...switch (reports?.value) {
            null => [
              LoadState(
                error: reports!.isLoading ? null : reports.error,
                onRetry: () => ref.invalidate(childReportsProvider(child.id)),
              ),
            ],
            [] => const [empty],
            final rows => _build(child.name, Growth.from(rows)),
          },
        ],
      ],
    );
  }

  List<Widget> _build(String name, Growth growth) {
    final up = growth.percent >= 0;
    return [
      ClayCard.tone(
        Tone.blue,
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('Skor holistik $name', variant: AppTextVariant.caption),
                  Text.rich(
                    TextSpan(
                      text: '${growth.weeks.last.value.toStringAsFixed(1)} ',
                      style: AppFonts.heading(30, height: 40, color: AppColors.primaryDark),
                      children: [
                        TextSpan(
                          text: '/ $_maxScore.0',
                          style: AppFonts.body(13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  AppText(
                    '${growth.weeks.length} minggu terakhir',
                    variant: AppTextVariant.caption,
                  ),
                ],
              ),
            ),
            Pill(
              '${up ? '+' : ''}${growth.percent}%',
              tone: up ? Tone.green : Tone.red,
              solid: true,
              large: true,
              icon: up ? Feather.trendingUp : Feather.trendingDown,
            ),
          ],
        ),
      ),
      const SectionHeader('Skor Mingguan'),
      ClayCard(child: _WeeklyChart(growth.weeks)),
      const SectionHeader('Per Aspek'),
      ClayCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            for (final aspect in growth.aspects) _AspectBar(aspect),
            const Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                _Legend(color: AppColors.textMuted, label: 'Sesi pertama', height: 4),
                _Legend(color: AppColors.primary, label: 'Sekarang', height: 10),
              ],
            ),
          ],
        ),
      ),
      if (growth.milestones.isNotEmpty) ...[
        const SectionHeader('Momen Penting'),
        Column(
          children: [
            for (final (i, milestone) in growth.milestones.indexed)
              _MilestoneRow(milestone, last: i == growth.milestones.length - 1),
          ],
        ),
      ],
    ];
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart(this.weeks);

  final List<WeeklyScore> weeks;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      for (final (i, week) in weeks.indexed)
        Expanded(
          child: MergeSemantics(
            child: Column(
              spacing: 6,
              children: [
                AppText(
                  week.value.toStringAsFixed(1),
                  style: AppFonts.bodyBold(
                    11,
                    color: i == weeks.length - 1 ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
                Container(
                  width: 22,
                  height: _height * week.value / _maxScore,
                  decoration: BoxDecoration(
                    color: i == weeks.length - 1 ? AppColors.primary : AppColors.blueMid,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(
                    week.label,
                    style: AppFonts.body(11, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _AspectBar extends StatelessWidget {
  const _AspectBar(this.aspect);

  final AspectGrowth aspect;

  @override
  Widget build(BuildContext context) {
    final AspectGrowth(:label, :start, :now, :tone) = aspect;
    return Semantics(
      label: '$label, dari ${start.toStringAsFixed(1)} menjadi ${now.toStringAsFixed(1)}',
      excludeSemantics: true,
      child: Column(
        spacing: 6,
        children: [
          Row(
            spacing: 4,
            children: [
              Expanded(child: AppText(label, style: AppFonts.bodyBold(14))),
              AppText(start.toStringAsFixed(1), variant: AppTextVariant.caption),
              const Icon(Feather.arrowRight, size: 12, color: AppColors.textSecondary),
              AppText(now.toStringAsFixed(1), style: AppFonts.bodyBold(13, color: tone.foreground)),
            ],
          ),
          // batang tebal = sekarang, garis tipis di atasnya = sesi pertama
          Container(
            width: double.infinity,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                for (final (value, height, color) in [
                  (now, 10.0, tone.solid),
                  (start, 4.0, AppColors.textMuted),
                ])
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (value / _maxScore).clamp(0, 1),
                    child: Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(height / 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, required this.height});

  final Color color;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Container(
        width: 16,
        height: height,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height / 2)),
      ),
      AppText(label, variant: AppTextVariant.caption),
    ],
  );
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow(this.milestone, {required this.last});

  final Milestone milestone;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final Milestone(:date, :title, :text, :tone) = milestone;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(radius: 5, backgroundColor: tone.solid),
              if (!last)
                const Expanded(
                  child: SizedBox(width: 2, child: ColoredBox(color: AppColors.border)),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClayCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 2,
                  children: [
                    AppText(date, variant: AppTextVariant.caption, color: tone.foreground),
                    AppText(title, style: AppFonts.bodyBold(15)),
                    AppText(text, variant: AppTextVariant.caption),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
