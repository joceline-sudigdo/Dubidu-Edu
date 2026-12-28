import 'package:material_ui/material_ui.dart';

import '../models/child.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'avatar.dart';
import 'tappable.dart';

/// Nama anak dengan beruangnya di atas beranda.
class ChildChip extends StatelessWidget {
  const ChildChip({super.key, required this.child, required this.selected, required this.onTap});

  final Child child;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      selected: selected,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : null,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: selected ? AppShadow.button : null,
        ),
        child: Row(
          spacing: 8,
          children: [
            BearAvatar(gender: child.gender, size: 30),
            AppText(
              child.name,
              style: AppFonts.bodyBold(15, color: selected ? Colors.white : null),
            ),
          ],
        ),
      ),
    );
  }
}
