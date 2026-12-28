import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/consult_session.dart';
import '../../services/consult_sessions.dart';
import '../../services/my_psychologist.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/segmented.dart';
import 'session_card.dart';
import 'slot_editor.dart';

/// Tab Jadwal psikolog: jam praktik dan daftar konsultasi per hari.
class PsychologistScheduleScreen extends ConsumerStatefulWidget {
  const PsychologistScheduleScreen({super.key});

  @override
  ConsumerState<PsychologistScheduleScreen> createState() => _PsychologistScheduleScreenState();
}

class _PsychologistScheduleScreenState extends ConsumerState<PsychologistScheduleScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(consultSessionsProvider);
    final sessions = async.value;
    return OnVisible(
      onVisible: () => ref
        ..invalidate(consultSessionsProvider)
        ..invalidate(practiceHoursProvider),
      child: AppScreen(
        children: [
          const TabTitle('Jadwal'),
          const SlotEditor(),
          if (sessions == null)
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref.invalidate(consultSessionsProvider),
            )
          else
            ..._buildSessions(sessions),
        ],
      ),
    );
  }

  List<Widget> _buildSessions(List<ConsultSession> sessions) {
    final now = clock.now();
    final done = [
      for (final session in sessions)
        if (session.completed) session,
    ]..sort((a, b) => b.start.compareTo(a.start));
    final upcoming = [
      for (final session in sessions)
        if (!session.completed) session,
    ]..sort((a, b) => a.start.compareTo(b.start));

    final shown = _tab == 0 ? upcoming : done;
    String? previous;
    return [
      Segmented(
        labels: ['Mendatang (${upcoming.length})', 'Selesai (${done.length})'],
        index: _tab,
        onChanged: (tab) => setState(() => _tab = tab),
      ),
      if (shown.isEmpty)
        EmptyState(
          title: _tab == 0 ? 'Belum ada jadwal' : 'Belum ada sesi selesai',
          subtitle: 'Booking konsultasi dari orang tua akan muncul di sini.',
        ),
      for (final session in shown) ...[
        if (formatLongDate(session.startWib) case final day when day != previous)
          _DayTitle(previous = day),
        SessionCard(
          session,
          key: ValueKey(session.id),
          // yang sudah lewat tetapi belum ditulis hasilnya ikut diberi tombol
          showAction: _tab == 0 && (session.isToday(now) || session.started(now)),
        ),
      ],
    ];
  }
}

class _DayTitle extends StatelessWidget {
  const _DayTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      const Icon(Mci.calendarText, size: 22, color: AppColors.primary),
      Expanded(child: AppText(text, style: AppFonts.heading(17, height: 24))),
    ],
  );
}
