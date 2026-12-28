import 'package:material_ui/material_ui.dart';

import '../../models/teacher.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

class TeacherMatchCard extends StatelessWidget {
  const TeacherMatchCard({
    super.key,
    required this.teacher,
    required this.match,
    required this.comparing,
    required this.connected,
    required this.connecting,
    required this.onToggleCompare,
    required this.onOpenProfile,
    required this.onSkip,
    required this.onConnect,
  });

  final Teacher teacher;

  /// Kecocokan 0–99.
  final int match;
  final bool comparing;
  final bool connected;

  /// Penawaran sedang dikirim.
  final bool connecting;
  final VoidCallback onToggleCompare;
  final VoidCallback onOpenProfile;

  /// `null` = jatah skip habis.
  final VoidCallback? onSkip;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: EdgeInsets.zero,
      edge: comparing ? AppColors.primary : AppColors.border,
      edgeWidth: comparing
          ? const EdgeInsets.fromLTRB(2, 2, 2, 4)
          : const EdgeInsets.fromLTRB(1, 1, 1, 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPhoto(),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _buildName(),
                _buildMeta(),
                TagRow([for (final skill in teacher.rankedSkills.take(4)) skill.label]),
                if (teacher.reasons.isNotEmpty) _buildReasons(),
                Center(
                  child: Tappable(
                    onTap: onOpenProfile,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          AppText('Lihat profil lengkap', variant: AppTextVariant.link),
                          Icon(Feather.arrowRight, size: 16, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                ),
                _buildActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoto() {
    return Container(
      height: 200,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg - 1)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.blueSoft, AppColors.primarySoft],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Avatar(name: teacher.name, url: teacher.avatarUrl, size: 110, ring: Colors.white),
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Flexible(
                  child: _Badge(
                    label: '$match% Match',
                    icon: Mci.starFourPoints,
                    background: AppColors.primary,
                    foreground: Colors.white,
                    shadow: AppShadow.button,
                  ),
                ),
                Flexible(
                  child: Tappable(
                    checked: comparing,
                    onTap: onToggleCompare,
                    child: _Badge(
                      label: 'Bandingkan',
                      icon: comparing ? Feather.checkSquare : Feather.square,
                      background: comparing ? AppColors.primaryDark : Colors.white,
                      foreground: comparing ? Colors.white : AppColors.primary,
                      shadow: AppShadow.soft,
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

  Widget _buildName() {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: AppText(teacher.name, maxLines: 1, style: AppFonts.heading(18, height: 26)),
        ),
        Semantics(
          label: 'Rating ${teacher.ratingText} dari ${teacher.reviews} ulasan',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              boxShadow: AppShadow.soft,
            ),
            child: Row(
              spacing: 3,
              children: [
                const Icon(Mci.star, size: 15, color: AppColors.yellow),
                AppText(teacher.ratingText, style: AppFonts.bodyBold(14)),
                AppText('(${teacher.reviews})', variant: AppTextVariant.caption),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMeta() {
    Widget item(IconData icon, double size, String text, {bool bold = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: size, color: AppColors.primary),
        Flexible(
          child: AppText(
            text,
            variant: AppTextVariant.caption,
            color: AppColors.text,
            style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        item(Feather.mapPin, 15, teacher.city),
        item(Mci.cash, 17, '${formatRupiah(teacher.price)}/jam', bold: true),
      ],
    );
  }

  Widget _buildReasons() {
    Widget row(IconData icon, Color color, String text, {Color? textColor}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 14, color: color),
        ),
        Expanded(
          child: AppText(text, variant: AppTextVariant.caption, color: textColor),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AppText('Kenapa cocok?', style: AppFonts.bodyBold(13, color: AppColors.primaryDark)),
          for (final reason in teacher.reasons.take(3))
            row(Feather.checkCircle, AppColors.green, reason, textColor: AppColors.text),
          if (teacher.caution case final caution?) row(Feather.info, AppColors.yellowDark, caution),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: SoftButton(
            title: 'Skip',
            icon: Feather.x,
            height: 48,
            onTap: connecting ? null : onSkip,
          ),
        ),
        Expanded(
          flex: 2,
          child: Tappable(
            onTap: connecting ? null : onConnect,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: _buildConnect(),
          ),
        ),
      ],
    );
  }

  Widget _buildConnect() {
    final color = connected ? AppColors.green : Colors.white;
    return Opacity(
      opacity: connecting ? 0.8 : 1,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: connected ? AppColors.greenSoft : AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: connected ? null : AppShadow.button,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            if (connecting)
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            else if (connected)
              ChatIcon(size: 18, color: color)
            else
              Icon(Feather.send, size: 18, color: color),
            Flexible(
              child: AppText(
                connecting
                    ? 'Menghubungkan...'
                    : connected
                    ? 'Buka Chat'
                    : 'Connect',
                maxLines: 1,
                style: AppFonts.bodyBold(15, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.shadow,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: shadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 16, color: foreground),
          Flexible(
            child: AppText(
              label,
              maxLines: 1,
              style: AppFonts.bodyBold(14, height: 20, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
