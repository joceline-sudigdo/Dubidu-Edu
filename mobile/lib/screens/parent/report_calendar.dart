import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/report.dart';
import '../../models/tone.dart';
import '../../services/engagements.dart';
import '../../services/parent_home.dart';
import '../../services/reports.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/child_switcher.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/month_calendar.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import 'add_child.dart';

/// Kalender sesi anak beserta ringkasan laporannya. Dipakai tab Jadwal dan halaman Report Card.
class ReportCalendarScreen extends ConsumerStatefulWidget {
  const ReportCalendarScreen({super.key, this.header, this.title});

  final Widget? header;

  /// Judul di dalam halaman, untuk tab.
  final String? title;

  @override
  ConsumerState<ReportCalendarScreen> createState() => _ReportCalendarScreenState();
}

class _ReportCalendarScreenState extends ConsumerState<ReportCalendarScreen> {
  String? _childId;

  /// Pilihan pengguna; `null` = ikut laporan terbaru.
  DateTime? _month;
  DateTime? _date;

  void _selectChild(String id) => setState(() {
    _childId = id;
    _month = _date = null;
  });

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(parentHomeProvider);
    final home = async.value;
    final child =
        home?.children.where((child) => child.id == _childId).firstOrNull ??
        home?.children.firstOrNull;
    final reports = child == null ? null : ref.watch(childReportsProvider(child.id));

    return OnVisible(
      onVisible: () {
        // laporan baru muncul tanpa memuat ulang aplikasi
        if (child != null) ref.invalidate(childReportsProvider(child.id));
      },
      child: AppScreen(
        header: widget.header,
        children: [
          if (widget.title case final title?) TabTitle(title),
          if (home == null)
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref.invalidate(parentHomeProvider),
            )
          else if (child == null) ...[
            const EmptyState(
              title: 'Belum ada profil anak',
              subtitle: 'Tambahkan profil anak untuk melihat jadwal dan laporannya.',
            ),
            PrimaryButton(title: 'Tambah Anak', onPressed: () => startAddChild(context, ref)),
          ] else ...[
            ChildSwitcher(
              value: child,
              children: home.children,
              onChanged: (child) => _selectChild(child.id),
            ),
            if (reports?.value case final rows?)
              ..._buildCalendar(rows)
            else
              LoadState(
                error: reports!.isLoading ? null : reports.error,
                onRetry: () => ref.invalidate(childReportsProvider(child.id)),
              ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildCalendar(List<SessionReport> reports) {
    final latest = reports.firstOrNull?.date ?? DateUtils.dateOnly(DateTime.now());
    final date = _date ?? latest;
    final month = _month ?? DateTime(latest.year, latest.month);
    final report = reports.where((report) => report.date == date).firstOrNull;
    return [
      MonthCalendar(
        month: month,
        selected: date,
        marks: {
          for (final report in reports.reversed)
            report.date: (
              filled: false,
              dot: report.needsAttention ? AppColors.red : AppColors.green,
              label: report.needsAttention ? 'laporan perlu perhatian' : 'ada laporan',
            ),
        },
        onMonth: (month) => setState(() => _month = month),
        onSelect: (date) => setState(() {
          _date = date;
          _month = month;
        }),
      ),
      const Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          CalendarLegend(color: AppColors.green, label: 'Laporan Tersedia'),
          CalendarLegend(color: AppColors.red, label: 'Perlu Perhatian'),
          CalendarLegend(color: AppColors.yellow, label: 'Hari Ini', ring: true),
        ],
      ),
      Row(
        spacing: 8,
        children: [
          const Icon(Mci.calendarText, size: 22, color: AppColors.primary),
          Expanded(child: AppText(formatLongDate(date), style: AppFonts.heading(17, height: 24))),
          if (report != null) Pill('Sesi #${report.number}', tone: Tone.red),
        ],
      ),
      if (report == null)
        const ClayCard(child: EmptyState(title: 'Tidak ada sesi'))
      else
        _SessionCard(report),
    ];
  }
}

class _SessionCard extends ConsumerWidget {
  const _SessionCard(this.report);

  final SessionReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(
                name: report.teacher,
                url: ref.watch(teacherAvatarProvider(report.teacher)),
                size: 52,
                ring: Colors.white,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(report.teacher, maxLines: 2, style: AppFonts.bodyBold(16)),
                    const AppText(
                      'Shadow Teacher',
                      variant: AppTextVariant.caption,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
              Pill(report.time, tone: Tone.blue),
            ],
          ),
          _Scores(report.scores),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: const Border(bottom: BorderSide(color: AppColors.border, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    const Icon(Mci.formatQuoteOpen, size: 18, color: AppColors.primary),
                    Expanded(
                      child: AppText(
                        'CATATAN PENGAMATAN HARIAN',
                        style: AppFonts.bodyBold(
                          12,
                          color: AppColors.primaryDark,
                        ).copyWith(letterSpacing: 1),
                      ),
                    ),
                  ],
                ),
                AppText(report.dailyNote, style: AppFonts.body(15, height: 23)),
              ],
            ),
          ),
          if (report.achievement case final text?)
            _Highlight(icon: Feather.trendingUp, tone: Tone.green, title: 'Pencapaian', text: text),
          if (report.sensoryNote case final text?)
            _Highlight(icon: Feather.volume2, tone: Tone.red, title: 'Catatan Sensori', text: text),
          PrimaryButton(
            title: 'Buka Laporan Lengkap',
            icon: Feather.arrowRight,
            onPressed: () => context.push('/report-card/${report.id}'),
          ),
        ],
      ),
    );
  }
}

/// Tiga kolom; sisa baris terakhir melebar.
class _Scores extends StatelessWidget {
  const _Scores(this.scores);

  final List<AspectScore> scores;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      for (var i = 0; i < scores.length; i += _columns)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (final score in scores.skip(i).take(_columns)) Expanded(child: _Score(score)),
            ],
          ),
        ),
    ],
  );
}

class _Score extends StatelessWidget {
  const _Score(this.score);

  final AspectScore score;

  @override
  Widget build(BuildContext context) {
    final tone = score.tone;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border(
            top: BorderSide(color: tone.edge),
            left: BorderSide(color: tone.edge),
            right: BorderSide(color: tone.edge),
            bottom: BorderSide(color: tone.edge, width: 3),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 2,
          children: [
            AppText(
              score.label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: AppFonts.body(13, height: 17),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Icon(Mci.star, size: 16, color: tone.foreground),
                AppText(
                  score.value.toStringAsFixed(1),
                  style: AppFonts.bodyBold(18, color: tone.foreground),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(score.status, style: AppFonts.body(13, color: tone.foreground)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.icon,
    required this.tone,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final Tone tone;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border(bottom: BorderSide(color: tone.edge, width: 3)),
    ),
    child: Row(
      spacing: 10,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: Colors.white,
          child: Icon(icon, size: 16, color: tone.foreground),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: '$title: ',
              style: AppFonts.bodyBold(13, height: 18),
              children: [TextSpan(text: text, style: AppFonts.body(13, height: 18))],
            ),
          ),
        ),
      ],
    ),
  );
}
