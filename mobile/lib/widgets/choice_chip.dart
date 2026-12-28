import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Pilihan berbentuk pil. [tag] = lebih kecil dan boleh dipilih lebih dari satu.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.tag = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool tag;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.text;
    final radius = BorderRadius.circular(26);
    return Tappable(
      onTap: onTap,
      borderRadius: radius,
      checked: tag ? selected : null,
      selected: tag ? null : selected,
      child: Container(
        height: tag ? null : 52,
        padding: EdgeInsets.symmetric(horizontal: tag ? 16 : 8, vertical: tag ? 9 : 0),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.inputBackground,
          borderRadius: radius,
          boxShadow: selected ? AppShadow.button : null,
        ),
        child: Row(
          mainAxisSize: tag ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            if (icon != null) Icon(icon, size: 22, color: color),
            Flexible(
              child: tag
                  ? AppText(label, style: AppFonts.bodyBold(14, height: 22, color: color))
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AppText(label, style: AppFonts.body(16, height: 22, color: color)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
