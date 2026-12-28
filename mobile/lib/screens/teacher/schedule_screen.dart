import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/teacher_home.dart';
import '../../models/tone.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/child_switcher.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/month_calendar.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';

/// Tab Jadwal shadow teacher: kalender sesi per anak dan laporannya.
class TeacherScheduleScreen extends ConsumerStatefulWidget {
  const TeacherScheduleScreen({super.key});

  @override
  ConsumerState<TeacherScheduleScreen> createState() => _TeacherScheduleScreenState();
}

class _TeacherScheduleScreenState extends ConsumerState<TeacherScheduleScreen> {
  String? _childId;

  /// Pilihan pengguna; `null` = ikut sesi yang laporannya belum ditulis.
  DateTime? _month;
  DateTime? _date;

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(teacherHomeProvider);
    final sessionState = ref.watch(teacherSessionsProvider);
    final home = homeState.value;
    final sessions = sessionState.value;
    final child =
        home?.children.where((child) => child.id == _childId).firstOrNull ??
        home?.children.firstOrNull;

    return OnVisible(
      onVisible: () => ref.invalidate(teacherSessionsProvider),
      child: AppScreen(
        children: [
          const TabTitle('Jadwal'),
          if (home == null || (child != null && sessions == null))
            LoadState(
              error: homeState.isLoading || sessionState.isLoading
                  ? null
                  : homeState.error ?? sessionState.error,
              onRetry: () {
                if (home == null) ref.invalidate(teacherHomeProvider);
                ref.invalidate(teacherSessionsProvider);
              },
            )
          else if (child == null) ...[
            const ClayCard(
              child: EmptyState(
                title: 'Belum ada jadwal pendampingan',
                subtitle:
                    'Jadwal sesi muncul di sini setelah orang tua menyetujui kontrak pendampingan '
                    'denganmu.',
              ),
            ),
            PrimaryButton(
              title: 'Cari Anak',
              leading: const Icon(Feather.search, size: 20, color: Colors.white),
              onPressed: () => context.push('/teacher/cari-anak'),
            ),
          ] else ...[
            ChildSwitcher(
              value: child,
              children: home.children,
              onChanged: (child) => setState(() {
                _childId = child.id;
                _month = _date = null;
              }),
            ),
            ..._buildCalendar([
              for (final session in sessions!)
                if (session.childId == child.id) session,
            ]),
            SoftButton(
              title: 'Buat Laporan Mingguan',
              icon: Feather.fileText,
              color: AppColors.primary,
              onTap: () => context.push('/teacher/laporan?anak=${child.id}'),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildCalendar(List<TeacherSession> sessions) {
    final today = todayWib();
    final first =
        sessions.where((session) => session.canReport(today)).firstOrNull ??
        sessions.where((session) => !session.date.isBefore(today)).firstOrNull ??
        sessions.lastOrNull;
    final date = _date ?? first?.date ?? today;
    final selected = [
      for (final session in sessions)
        if (session.date == date) session,
    ];
    final previous = selected.isEmpty
        ? null
        : sessions.where((session) => session.date.isBefore(date)).lastOrNull;
    return [
      MonthCalendar(
        month: _month ?? DateTime(date.year, date.month),
        selected: date,
        marks: {
          for (final session in sessions)
            session.date: (
              filled: true,
              dot: session.needsAttention ? AppColors.red : null,
              label: session.needsAttention ? 'ada sesi, perlu perhatian' : 'ada sesi',
            ),
        },
        onMonth: (month) => setState(() => _month = month),
        onSelect: (date) => setState(() {
          _date = date;
          _month = DateTime(date.year, date.month);
        }),
      ),
      const Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          CalendarLegend(color: AppColors.primary, label: 'Sesi Ajar'),
          CalendarLegend(color: AppColors.red, label: 'Perlu Perhatian'),
          CalendarLegend(color: AppColors.yellow, label: 'Hari Ini', ring: true),
        ],
      ),
      _DateTitle(date),
      if (selected.isEmpty)
        const ClayCard(
          child: EmptyState(
            title: 'Tidak ada sesi',
            subtitle: 'Pilih tanggal yang ditandai biru untuk melihat sesi.',
          ),
        ),
      for (final session in selected) _SessionCard(session, today: today),
      if (previous != null) ...[_DateTitle(previous.date), _SessionCard(previous, today: today)],
    ];
  }
}

class _DateTitle extends StatelessWidget {
  const _DateTitle(this.date);

  final DateTime date;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      const Icon(Mci.calendarText, size: 22, color: AppColors.primary),
      Expanded(child: AppText(formatLongDate(date), style: AppFonts.heading(17, height: 24))),
    ],
  );
}

class _SessionCard extends StatelessWidget {
  const _SessionCard(this.session, {required this.today});

  final TeacherSession session;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final TeacherSession(:number, :reported, :reportId) = session;
    final canReport = session.canReport(today);
    final tone = reported ? Tone.green : (canReport ? Tone.yellow : Tone.blue);
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: tone.background,
                child: Icon(
                  reported ? Feather.checkCircle : (canReport ? Feather.edit3 : Feather.clock),
                  size: 20,
                  color: tone.foreground,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText('Sesi $number', style: AppFonts.heading(17, height: 24)),
                    AppText(
                      reported
                          ? 'Laporan observasi sudah dikirim'
                          : canReport
                          ? 'Laporan observasi belum dibuat'
                          : 'Laporan bisa ditulis setelah sesi berlangsung',
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
              Pill(session.time, tone: Tone.blue),
            ],
          ),
          if (reported)
            SoftButton(
              title: 'Lihat Laporan',
              icon: Feather.fileText,
              color: AppColors.primary,
              onTap: () => context.push('/report-card/$reportId'),
            )
          else if (canReport)
            PrimaryButton(
              title: 'Tulis Laporan Sekarang',
              leading: const Icon(Feather.edit3, size: 20, color: Colors.white),
              onPressed: () => context.push('/teacher/laporan-harian?sesi=${session.id}'),
            ),
        ],
      ),
    );
  }
}
