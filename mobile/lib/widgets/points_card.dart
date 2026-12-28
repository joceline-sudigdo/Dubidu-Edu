import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/tone.dart';
import '../services/rewards.dart';
import '../services/session.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'app_text.dart';
import 'clay_card.dart';
import 'fish_celebration.dart';

/// Ringkasan ikan dan level di profil; diketuk untuk membuka Doobie Rewards.
class PointsCard extends ConsumerWidget {
  const PointsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(rewardsProvider).value;
    final title = ref.watch(sessionProvider)?.role == UserRole.teacher ? 'Pendamping' : 'Keluarga';
    final next = board?.nextLevel;
    return ClayCard.tone(
      Tone.yellow,
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/rewards'),
      child: Row(
        spacing: 12,
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: Colors.white,
            child: Image(image: fishImage, width: 34, height: 23),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  board == null
                      ? 'Ikan kamu'
                      : 'Ikan kamu · Lv ${board.level.number} $title ${board.level.name}',
                  variant: AppTextVariant.caption,
                  color: AppColors.yellowDark,
                ),
                AppText(
                  board == null ? '…' : '${formatNumber(board.points)} Ikan',
                  style: AppFonts.heading(20, height: 28),
                ),
                if (next != null)
                  AppText(
                    '${formatNumber(next.min - board!.collected)} lagi menuju Lv ${next.number}',
                    variant: AppTextVariant.caption,
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              spacing: 2,
              children: [
                AppText('Rewards', style: AppFonts.bodyBold(13, color: AppColors.yellowDark)),
                const Icon(Feather.chevronRight, size: 16, color: AppColors.yellowDark),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
