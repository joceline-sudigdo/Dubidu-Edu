import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Pilihan berdampingan; penandanya bergeser ke pilihan yang aktif.
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: AppShadow.soft,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment(labels.length == 1 ? 0 : index / (labels.length - 1) * 2 - 1, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: AppShadow.button,
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(
                  child: Tappable(
                    selected: i == index,
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AppText(
                          label,
                          maxLines: 1,
                          // tebalnya sama supaya tulisan tidak bergeser saat berpindah
                          style: AppFonts.bodyBold(
                            14,
                            color: i == index ? const Color(0xFFFFFFFF) : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
