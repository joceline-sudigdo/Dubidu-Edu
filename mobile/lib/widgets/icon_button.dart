import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'tappable.dart';

/// Tombol bulat putih berisi ikon.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.text,
    this.background = Colors.white,
    this.dot = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color background;

  /// Titik merah tanda ada yang baru.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      label: label,
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          boxShadow: AppShadow.soft,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            if (dot)
              const Positioned(
                top: 9,
                right: 10,
                child: CircleAvatar(radius: 4, backgroundColor: AppColors.red),
              ),
          ],
        ),
      ),
    );
  }
}
