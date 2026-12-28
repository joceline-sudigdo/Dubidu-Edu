import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/consult_session.dart';
import '../../models/tone.dart';
import '../../services/consult_sessions.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../consultation/consult_room.dart';

/// Ringkasan satu konsultasi; ketuk untuk membuka detailnya.
class SessionCard extends ConsumerWidget {
  const SessionCard(this.session, {super.key, this.showAction = false});

  final ConsultSession session;

  /// Tombol langkah berikutnya: mulai sesi atau tulis hasil.
  final bool showAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = clock.now();
    final finished = ref.watch(finishedSessionsProvider).contains(session.id);
    final phase = session.phase(now, finished: finished);
    void open() => context.push('/psikolog/konsultasi/${session.id}');
    return ClayCard(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(name: session.parent, size: 48),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(session.parent, maxLines: 1, style: AppFonts.headingSemiBold(16)),
                    if (session.child case final child?)
                      AppText('Orang tua $child', maxLines: 1, variant: AppTextVariant.caption),
                  ],
                ),
              ),
              switch (phase) {
                SessionPhase.done => const Pill('Selesai', tone: Tone.green),
                SessionPhase.needsReport => const Pill('Isi laporan', tone: Tone.red),
                SessionPhase.upcoming => Pill(session.day(now), tone: Tone.yellow),
              },
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (phase != SessionPhase.upcoming)
                Pill(session.day(now), icon: Feather.calendar, tone: Tone.blue),
              Pill('${session.hours} WIB', icon: Feather.clock, tone: Tone.blue),
              Pill(session.type.label, icon: session.type.icon, tone: Tone.blue),
            ],
          ),
          if (showAction && phase == SessionPhase.upcoming)
            PrimaryButton(
              title: 'Mulai Sesi',
              height: 48,
              leading: Icon(session.type.icon, size: 18, color: Colors.white),
              onPressed: open,
            )
          else if (showAction && phase == SessionPhase.needsReport)
            PrimaryButton(
              title: 'Tulis Hasil Observasi',
              height: 48,
              leading: const Icon(Feather.edit3, size: 18, color: Colors.white),
              onPressed: open,
            ),
        ],
      ),
    );
  }
}
