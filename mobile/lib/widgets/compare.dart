import 'package:material_ui/material_ui.dart';

import '../models/tone.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'clay_card.dart';

const compareColorA = AppColors.primary;
const compareColorB = AppColors.yellow;

/// Dua kartu sama tinggi, dengan "VS" di tengah bila [versus].
class ComparePair extends StatelessWidget {
  const ComparePair(this.a, this.b, {super.key, this.versus = false});

  final Widget a;
  final Widget b;
  final bool versus;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: versus ? 8 : 10,
      children: [
        Expanded(child: a),
        if (versus)
          Center(
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryDark,
              child: AppText('VS', style: AppFonts.heading(13, color: Colors.white)),
            ),
          ),
        Expanded(child: b),
      ],
    ),
  );
}

class CompareHead extends StatelessWidget {
  const CompareHead({
    super.key,
    required this.avatar,
    required this.name,
    this.subtitle,
    required this.match,
    required this.color,
  });

  final Widget avatar;
  final String name;
  final String? subtitle;
  final int match;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
      edge: color,
      edgeWidth: const EdgeInsets.fromLTRB(2, 2, 2, 4),
      child: Column(
        spacing: 8,
        children: [
          avatar,
          AppText(
            name,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: AppFonts.headingSemiBold(14, height: 19),
          ),
          if (subtitle != null)
            AppText(subtitle!, textAlign: TextAlign.center, variant: AppTextVariant.caption),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: AppText(
              '$match% Match',
              style: AppFonts.bodyBold(
                13,
                // putih di atas kuning tidak terbaca
                color: color == compareColorB ? AppColors.text : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CompareRecommendation extends StatelessWidget {
  const CompareRecommendation({super.key, required this.name, required this.reason});

  final String name;

  /// Lanjutan kalimat setelah namanya.
  final String reason;

  @override
  Widget build(BuildContext context) {
    return ClayCard.tone(
      Tone.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              const Icon(Mci.starFourPoints, size: 20, color: AppColors.green),
              Expanded(
                child: AppText(
                  'Rekomendasi Dubidu',
                  style: AppFonts.headingSemiBold(16, color: AppColors.green),
                ),
              ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: name,
              style: AppFonts.bodyBold(15, height: 22),
              children: [TextSpan(text: ' $reason', style: AppFonts.body(15, height: 22))],
            ),
          ),
        ],
      ),
    );
  }
}

class CompareWins extends StatelessWidget {
  const CompareWins({
    super.key,
    required this.title,
    required this.wins,
    required this.empty,
    required this.color,
  });

  final String title;
  final List<String> wins;

  /// Tulisan kalau tidak ada yang lebih unggul.
  final String empty;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.all(14),
      edge: color,
      edgeWidth: const EdgeInsets.fromLTRB(1, 4, 1, 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AppText(title, style: AppFonts.bodyBold(14)),
          if (wins.isEmpty) AppText(empty, variant: AppTextVariant.caption),
          for (final win in wins)
            Row(
              spacing: 6,
              children: [
                const Icon(Feather.checkCircle, size: 14, color: AppColors.green),
                Expanded(
                  child: AppText(win, variant: AppTextVariant.caption, color: AppColors.text),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class CompareStat extends StatelessWidget {
  const CompareStat(
    this.label,
    this.a,
    this.b,
    this.format, {
    this.lowerIsBetter = false,
    this.neutral = false,
    this.last = false,
    super.key,
  });

  final String label;

  /// `null` = tidak diketahui.
  final num? a;
  final num? b;
  final String Function(num value) format;
  final bool lowerIsBetter;

  /// Tidak ada sisi yang lebih baik.
  final bool neutral;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final a = this.a;
    final b = this.b;
    final order = neutral || a == null || b == null ? 0 : a.compareTo(b) * (lowerIsBetter ? -1 : 1);

    Widget side(num? value, {required bool best, required bool left}) {
      final parts = [
        if (best) const Icon(Feather.check, size: 14, color: AppColors.green),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AppText(
              value == null ? '-' : format(value),
              maxLines: 1,
              style: best ? AppFonts.bodyBold(15) : AppFonts.body(15),
            ),
          ),
        ),
      ];
      return Expanded(
        child: Row(
          mainAxisAlignment: left ? MainAxisAlignment.end : MainAxisAlignment.start,
          spacing: 4,
          children: left ? parts : parts.reversed.toList(),
        ),
      );
    }

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            side(a, best: order > 0, left: true),
            SizedBox(
              width: 100,
              child: AppText(label, variant: AppTextVariant.caption, textAlign: TextAlign.center),
            ),
            side(b, best: order < 0, left: false),
          ],
        ),
      ),
    );
  }
}
