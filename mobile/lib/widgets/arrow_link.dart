import 'package:flutter/widgets.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Tautan dengan panah, misalnya "Lihat Detail Kontrak →".
class ArrowLink extends StatelessWidget {
  const ArrowLink(this.label, {super.key, required this.onTap, this.size = 15});

  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Flexible(
            child: AppText(label, style: AppFonts.bodyBold(size, color: AppColors.primary)),
          ),
          Icon(Feather.arrowRight, size: size, color: AppColors.primary),
        ],
      ),
    ),
  );
}
