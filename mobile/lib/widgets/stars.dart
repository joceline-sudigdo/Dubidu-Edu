import 'package:flutter/widgets.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'tappable.dart';

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16});

  final num value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value dari 5 bintang',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 1,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              value >= i
                  ? Mci.star
                  : value >= i - 0.5
                  ? Mci.starHalfFull
                  : Mci.starOutline,
              size: size,
              color: value >= i - 0.5 ? AppColors.yellow : AppColors.disabled,
            ),
        ],
      ),
    );
  }
}

/// Bintang yang bisa dipilih.
class StarInput extends StatelessWidget {
  const StarInput({super.key, required this.value, required this.onChanged, this.size = 38});

  /// 0 = belum dipilih.
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Tappable(
          label: '$i bintang',
          selected: i == value,
          onTap: () => onChanged(i),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Icon(
              i <= value ? Mci.star : Mci.starOutline,
              size: size,
              color: i <= value ? AppColors.yellow : AppColors.disabled,
            ),
          ),
        ),
    ],
  );
}
