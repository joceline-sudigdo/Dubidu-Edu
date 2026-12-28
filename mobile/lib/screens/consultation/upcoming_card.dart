import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/consult_session.dart';
import '../../models/consultation.dart';
import '../../models/tone.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import 'consult_room.dart';

/// Konsultasi orang tua yang akan datang, dengan tombol masuk ke ruangnya.
class UpcomingCard extends ConsumerStatefulWidget {
  const UpcomingCard(this.session, {super.key});

  final ConsultSession session;

  @override
  ConsumerState<UpcomingCard> createState() => _UpcomingCardState();
}

class _UpcomingCardState extends ConsumerState<UpcomingCard> {
  bool _busy = false;

  Future<void> _open() async {
    final session = widget.session;
    setState(() => _busy = true);
    if (session.type == ConsultationType.chat) {
      await openConsultChat(context, ref, (thread) => thread.name == session.psychologist);
    } else {
      await openConsultRoom(context, ref, session);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final now = clock.now();
    final chat = session.type == ConsultationType.chat;
    return ClayCard.tone(
      Tone.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(name: session.psychologist, url: session.psychologistAvatar, size: 48),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      withoutTitle(session.psychologist),
                      style: AppFonts.headingSemiBold(16),
                    ),
                    if (session.child case final child?)
                      AppText(
                        'Untuk $child',
                        variant: AppTextVariant.caption,
                        color: AppColors.text,
                      ),
                  ],
                ),
              ),
              Pill(session.day(now), tone: Tone.yellow),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill('${session.hours} WIB', icon: Feather.clock, background: Colors.white),
              Pill(session.type.label, icon: session.type.icon, background: Colors.white),
            ],
          ),
          PrimaryButton(
            title: _busy
                ? 'Membuka…'
                : chat
                ? 'Buka Chat'
                : 'Masuk Ruang Konsultasi',
            height: 48,
            leading: Icon(session.type.icon, size: 18, color: Colors.white),
            onPressed: _busy ? null : _open,
          ),
          if (!chat && now.isBefore(session.opensAt))
            const AppText(
              'Ruangnya dibuka 15 menit sebelum jadwal.',
              textAlign: TextAlign.center,
              variant: AppTextVariant.caption,
              color: AppColors.text,
            ),
        ],
      ),
    );
  }
}
