import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/engagement.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'arrow_link.dart';
import 'chat_icon.dart';
import 'tappable.dart';

/// Batang kemajuan sesi; angkanya selalu tertulis di dekatnya.
class EngagementProgress extends StatelessWidget {
  const EngagementProgress(this.engagement, {super.key});

  final Engagement engagement;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: engagement.progress,
      minHeight: 12,
      color: AppColors.primary,
      backgroundColor: AppColors.inputBackground,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

/// Kemajuan, tombol chat, dan tautan kontrak di bawah kartu pendampingan.
class EngagementFooter extends StatelessWidget {
  const EngagementFooter(this.engagement, {super.key, required this.partner});

  final Engagement engagement;

  /// Nama lawan bicara di chat.
  final String partner;

  @override
  Widget build(BuildContext context) {
    final chatId = engagement.chatId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          children: [
            const Expanded(child: AppText('Progres Pendampingan', color: AppColors.textSecondary)),
            AppText(
              engagement.progressLabel,
              style: AppFonts.bodyBold(16, color: AppColors.primary),
            ),
          ],
        ),
        EngagementProgress(engagement),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12,
          children: [
            if (chatId != null)
              Tappable(
                label: 'Chat dengan $partner',
                onTap: () => context.push('/chat/$chatId'),
                borderRadius: BorderRadius.circular(26),
                child: const CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.yellow,
                  child: ChatIcon(size: 24, color: AppColors.text),
                ),
              ),
            Flexible(
              child: ArrowLink(
                'Lihat Detail Kontrak',
                onTap: () => context.push('/kontrak/${engagement.id}'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Satu baris keterangan dengan ikon bulat.
class InfoLine extends StatelessWidget {
  const InfoLine({
    super.key,
    required this.icon,
    required this.value,
    this.label = '',
    this.suffix = '',
  });

  final IconData icon;
  final String label;
  final String value;
  final String suffix;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      CircleAvatar(
        radius: 15,
        backgroundColor: AppColors.primary,
        child: Icon(icon, size: 15, color: Colors.white),
      ),
      Expanded(
        child: Text.rich(
          TextSpan(
            text: label,
            style: AppFonts.body(15),
            children: [
              TextSpan(text: value, style: AppFonts.bodyBold(15)),
              TextSpan(text: suffix),
            ],
          ),
        ),
      ),
    ],
  );
}
