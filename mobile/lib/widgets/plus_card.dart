import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

typedef PlusHighlight = (IconData icon, String label);

const List<PlusHighlight> parentPlusHighlights = [
  (Feather.repeat, 'Unlimited skip'),
  (Feather.users, 'Multi anak'),
  (Feather.heart, 'Diskon 20%'),
];

const List<PlusHighlight> teacherPlusHighlights = [
  (Feather.repeat, 'Unlimited skip'),
  (Feather.trendingUp, 'Boost profil'),
  (Feather.percent, 'Komisi 5%'),
];

/// Warna emas khas Dubidu Plus.
const plusGold = Color(0xFF8A6A0C);

/// Kartu Dubidu Plus ringkas di beranda.
class PlusCard extends StatelessWidget {
  const PlusCard({super.key, required this.active, required this.highlights});

  final bool active;
  final List<PlusHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: () => context.push('/plus'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF6DB), Color(0xFFFFE39A)],
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: const Color(0xFFF6E2AE)),
          boxShadow: AppShadow.soft,
        ),
        child: Column(
          spacing: 10,
          children: [
            Row(
              spacing: 10,
              children: [
                const CircleAvatar(
                  radius: 17,
                  backgroundColor: Color(0xD9FFFFFF),
                  child: Icon(Mci.crown, size: 20, color: plusGold),
                ),
                Expanded(
                  child: AppText(
                    active ? 'Dubidu Plus aktif' : 'Upgrade ke Dubidu Plus',
                    maxLines: 1,
                    style: AppFonts.heading(15, height: 21, color: AppColors.primaryDark),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    spacing: 2,
                    children: [
                      AppText(
                        active ? 'Kelola' : 'Lihat',
                        style: AppFonts.bodyBold(12, color: plusGold),
                      ),
                      const Icon(Feather.chevronRight, size: 14, color: plusGold),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (icon, label) in highlights)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xB3FFFFFF),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(active ? Feather.check : icon, size: 11, color: plusGold),
                        AppText(
                          label,
                          style: AppFonts.bodyBold(11, color: const Color(0xFF6B5A2A)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
