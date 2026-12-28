import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/parent_home.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'app_text.dart';
import 'clay_card.dart';
import 'fish_celebration.dart';
import 'primary_button.dart';
import 'tappable.dart';

/// Check-in harian: klaim ikan sekali sehari.
class CheckinCard extends StatefulWidget {
  const CheckinCard({super.key, required this.week, required this.points, required this.onClaim});

  final CheckinWeek week;

  /// Jumlah ikan sekarang.
  final int points;

  /// Mengembalikan ikan yang didapat, atau `null` kalau gagal (pesannya ditampilkan pemanggil).
  final Future<int?> Function() onClaim;

  @override
  State<CheckinCard> createState() => _CheckinCardState();
}

class _CheckinCardState extends State<CheckinCard> {
  bool _claiming = false;

  Future<void> _claim() async {
    setState(() => _claiming = true);
    final earned = await widget.onClaim();
    if (!mounted) return;
    setState(() => _claiming = false);
    if (earned != null) await showFishCelebration(context, earned, 'Check-in hari ini berhasil!');
  }

  @override
  Widget build(BuildContext context) {
    final week = widget.week;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText('Check-in hari ini!', style: AppFonts.heading(20, height: 28)),
                    const AppText(
                      'Check-in setiap hari dan kumpulkan ikan sebanyak-banyaknya!',
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
              Tappable(
                label: '${formatNumber(widget.points)} ikan, buka Doobie Rewards',
                onTap: () => context.push('/rewards'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.yellowSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      const Image(image: fishImage, width: 22, height: 16),
                      AppText(
                        formatNumber(widget.points),
                        style: AppFonts.bodyBold(14, color: AppColors.yellowDark),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Row(
            spacing: 6,
            children: [
              for (final day in week.days)
                Expanded(child: _Day(day, done: day.done || (day.today && week.claimed))),
            ],
          ),
          PrimaryButton(
            title: week.claimed ? 'Sudah diklaim hari ini' : 'Klaim ikan hari ini!',
            onPressed: week.claimed || _claiming ? null : _claim,
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day, {required this.done});

  final CheckinDay day;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final color = day.today ? AppColors.yellowDark : AppColors.textSecondary;
    // tulisan mengecil sendiri di layar sempit atau huruf besar
    Widget text(String value) => FittedBox(
      fit: BoxFit.scaleDown,
      child: AppText(value, style: AppFonts.bodyBold(12, color: color)),
    );
    return Semantics(
      label: '${day.day}, ${day.reward} ikan${done ? ', sudah diklaim' : ''}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: day.today ? 6 : 8),
        decoration: BoxDecoration(
          color: day.today || day.bonus ? AppColors.yellowSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: day.today ? Border.all(color: AppColors.yellow, width: 2) : null,
        ),
        child: Column(
          spacing: 6,
          children: [
            text(day.day),
            CircleAvatar(
              radius: 14,
              backgroundColor: done ? AppColors.primary : Colors.white,
              child: done
                  ? const Icon(Feather.check, size: 14, color: Colors.white)
                  : day.bonus
                  ? const Text('🎁', style: TextStyle(fontSize: 14))
                  : const Image(image: fishImage, width: 22, height: 16),
            ),
            text('+${day.reward}'),
          ],
        ),
      ),
    );
  }
}
