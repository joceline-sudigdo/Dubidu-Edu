import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../models/seeking_child.dart';
import '../../models/tone.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/matching.dart';
import '../../widgets/pill.dart';
import '../../widgets/tappable.dart';
import 'connect_child.dart';

class ChildMatchCard extends StatelessWidget {
  const ChildMatchCard({
    super.key,
    required this.child,
    required this.match,
    required this.comparing,
    required this.connected,
    required this.connecting,
    required this.onToggleCompare,
    required this.onOpenProfile,
    required this.onSkip,
    required this.onConnect,
  });

  final SeekingChild child;

  /// Kecocokan 0–99.
  final int match;
  final bool comparing;
  final bool connected;

  /// Pesan perkenalan sedang dikirim.
  final bool connecting;
  final VoidCallback onToggleCompare;
  final VoidCallback onOpenProfile;

  /// `null` = jatah skip habis.
  final VoidCallback? onSkip;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final SeekingChild(:initials, :age, :grade, :city, :distanceKm) = child;
    return ClayCard(
      padding: EdgeInsets.zero,
      edge: comparing ? AppColors.primary : AppColors.border,
      edgeWidth: comparing
          ? const EdgeInsets.fromLTRB(2, 2, 2, 4)
          : const EdgeInsets.fromLTRB(1, 1, 1, 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: childColor(child.gender),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg - 1)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                BearAvatar(gender: child.gender, size: 110),
                MatchBadges(match: match, comparing: comparing, onToggleCompare: onToggleCompare),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: AppText(
                        age == null ? initials : '$initials ($age tahun)',
                        style: AppFonts.heading(18, height: 26),
                      ),
                    ),
                    if (grade != null) Pill(grade, tone: Tone.blue),
                  ],
                ),
                if (city != null)
                  Row(
                    spacing: 6,
                    children: [
                      const Icon(Feather.mapPin, size: 15, color: AppColors.primary),
                      Expanded(
                        child: AppText(
                          distanceKm == null ? city : '$city · ${formatDistance(distanceKm)}',
                          variant: AppTextVariant.caption,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                TagRow(child.tags),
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
                MatchActions(
                  title: connectLabel(child),
                  busyTitle: 'Mengirim...',
                  connected: connected,
                  connecting: connecting,
                  onSkip: onSkip,
                  onConnect: onConnect,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Latar foto anak.
Color childColor(Gender gender) =>
    gender == Gender.female ? const Color(0xFFF28B82) : const Color(0xFFB8CBE8);

/// 4.2 → "4,2 km"
String formatDistance(num km) =>
    '${km.toStringAsFixed(1).replaceFirst('.0', '').replaceFirst('.', ',')} km';
