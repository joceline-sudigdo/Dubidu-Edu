import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Kartu gaya clay: sudut bulat, bayangan lembut, tepi bawah sedikit lebih tebal.
class ClayCard extends StatelessWidget {
  const ClayCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = Colors.white,
    this.edge = AppColors.border,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color edge;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: edge,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadow.clay,
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(1, 1, 1, 3),
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.lg - 1),
        ),
        child: child,
      ),
    );
  }
}
