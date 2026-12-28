import 'package:material_ui/material_ui.dart';

import '../models/tone.dart';
import '../theme/app_theme.dart';
import 'tappable.dart';

/// Kartu gaya clay: sudut bulat, bayangan lembut, tepi bawah sedikit lebih tebal.
class ClayCard extends StatelessWidget {
  const ClayCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.color = Colors.white,
    this.edge = AppColors.border,
    this.edgeWidth = const EdgeInsets.fromLTRB(1, 1, 1, 3),
  });

  ClayCard.tone(
    Tone tone, {
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.edgeWidth = const EdgeInsets.fromLTRB(1, 1, 1, 3),
  }) : color = tone.background,
       edge = tone.edge;

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color color;
  final Color edge;
  final EdgeInsets edgeWidth;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: edge,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadow.clay,
      ),
      child: Container(
        margin: edgeWidth,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.lg - 1),
        ),
        child: child,
      ),
    );
    if (onTap == null) return card;
    return Tappable(onTap: onTap, borderRadius: BorderRadius.circular(AppRadius.lg), child: card);
  }
}
