import 'package:material_ui/material_ui.dart';

import '../models/tone.dart';
import '../services/matching.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'chat_icon.dart';
import 'clay_card.dart';
import 'pill.dart';
import 'primary_button.dart';
import 'tappable.dart';

/// Lama kartu yang di-skip bergeser keluar.
const matchLeaveDuration = Duration(milliseconds: 250);

/// Penjelasan di atas daftar pencocokan, dengan sisa skip hari ini.
class MatchIntro extends StatelessWidget {
  const MatchIntro({
    super.key,
    required this.title,
    required this.text,
    required this.skipsLeft,
    required this.onResetDemo,
  });

  final String title;
  final String text;
  final int? skipsLeft;
  final VoidCallback? onResetDemo;

  @override
  Widget build(BuildContext context) {
    final left = skipsLeft;
    return ClayCard.tone(
      Tone.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          AppText(title, style: AppFonts.heading(17, height: 24)),
          AppText(text, variant: AppTextVariant.caption, color: AppColors.text),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Pill(
                  left == null ? 'Skip tanpa batas · Plus' : 'Sisa skip hari ini: $left/$maxSkips',
                  tone: left == null || left > 1 ? Tone.blue : Tone.red,
                  icon: Feather.refreshCw,
                  background: Colors.white,
                ),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Icon(Feather.barChart2, size: 14, color: AppColors.primaryDark),
                    Flexible(
                      child: AppText(
                        'Centang 2 untuk bandingkan',
                        variant: AppTextVariant.caption,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onResetDemo != null)
            Tappable(
              onTap: onResetDemo,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    const Icon(Feather.rotateCcw, size: 14, color: AppColors.primary),
                    AppText(
                      'Ulang demo skip',
                      style: AppFonts.bodyBold(13, height: 18, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu muncul perlahan, dan saat di-skip bergeser ke kiri sambil menutup ruangnya.
class MatchCardMotion extends StatelessWidget {
  const MatchCardMotion({super.key, required this.leaving, required this.child});

  final bool leaving;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 350),
      builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
      child: AnimatedAlign(
        alignment: Alignment.topCenter,
        heightFactor: leaving ? 0 : 1,
        duration: matchLeaveDuration,
        curve: Curves.easeInOut,
        child: AnimatedSlide(
          offset: Offset(leaving ? -1.2 : 0, 0),
          duration: matchLeaveDuration,
          curve: Curves.easeIn,
          child: AnimatedOpacity(
            opacity: leaving ? 0 : 1,
            duration: matchLeaveDuration,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Batang bawah saat ada yang dicentang untuk dibandingkan.
class CompareBar extends StatelessWidget {
  const CompareBar({super.key, required this.count, required this.noun, required this.onCompare});

  /// Jumlah yang dicentang.
  final int count;

  /// "teacher" atau "anak".
  final String noun;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    final ready = count == 2;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: 12,
        children: [
          Expanded(
            child: AppText(
              ready ? '2 $noun siap dibandingkan' : 'Pilih 1 $noun lagi untuk dibandingkan',
              variant: AppTextVariant.caption,
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
            child: IntrinsicWidth(
              child: PrimaryButton(
                title: 'Bandingkan ($count/2)',
                icon: Feather.barChart2,
                onPressed: ready ? onCompare : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Persentase kecocokan dan centang "Bandingkan" di atas foto kartu. Dipakai di dalam [Stack].
class MatchBadges extends StatelessWidget {
  const MatchBadges({
    super.key,
    required this.match,
    required this.comparing,
    required this.onToggleCompare,
  });

  final int match;
  final bool comparing;
  final VoidCallback onToggleCompare;

  @override
  Widget build(BuildContext context) {
    return Positioned(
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
    );
  }
}

/// Tombol skip dan hubungkan di bawah kartu.
class MatchActions extends StatelessWidget {
  const MatchActions({
    super.key,
    required this.title,
    required this.busyTitle,
    required this.connected,
    required this.connecting,
    required this.onSkip,
    required this.onConnect,
  });

  /// Tulisan tombol selama belum terhubung.
  final String title;

  /// Tulisan tombol selama pesannya dikirim.
  final String busyTitle;
  final bool connected;
  final bool connecting;

  /// `null` = jatah skip habis.
  final VoidCallback? onSkip;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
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
                    ? busyTitle
                    : connected
                    ? 'Buka Chat'
                    : title,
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
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(
                label,
                maxLines: 1,
                style: AppFonts.bodyBold(14, height: 20, color: foreground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
