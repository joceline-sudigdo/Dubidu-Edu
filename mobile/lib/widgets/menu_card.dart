import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'clay_card.dart';
import 'tappable.dart';

/// Kartu berisi baris-baris menu yang dipisahkan garis tipis.
class MenuCard extends StatelessWidget {
  const MenuCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const Divider(height: 1, color: AppColors.border),
          child,
        ],
      ],
    ),
  );
}

class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;

  /// Keterangan di kanan, misalnya nomor versi.
  final String? value;

  /// `null` = hanya informasi.
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        spacing: 14,
        children: [
          Icon(icon, size: 20, color: destructive ? AppColors.red : AppColors.primary),
          Expanded(
            child: AppText(
              label,
              style: AppFonts.bodyBold(15, height: 20, color: destructive ? AppColors.red : null),
            ),
          ),
          if (value != null) AppText(value!, variant: AppTextVariant.caption),
          if (onTap != null)
            const Icon(Feather.chevronRight, size: 20, color: AppColors.textSecondary),
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Tappable(onTap: onTap, borderRadius: BorderRadius.circular(8), child: row);
  }
}
