import 'package:material_ui/material_ui.dart';

import '../models/child.dart';
import '../models/tone.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'avatar.dart';
import 'clay_card.dart';
import 'pill.dart';
import 'tappable.dart';

/// Anak yang sedang dipilih; diketuk untuk berganti ke anak lain.
class ChildSwitcher extends StatefulWidget {
  const ChildSwitcher({
    super.key,
    required this.value,
    required this.children,
    required this.onChanged,
  });

  final Child value;
  final List<Child> children;
  final ValueChanged<Child> onChanged;

  @override
  State<ChildSwitcher> createState() => _ChildSwitcherState();
}

class _ChildSwitcherState extends State<ChildSwitcher> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    return ClayCard.tone(
      Tone.blue,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tappable(
            expanded: _open,
            onTap: () => setState(() => _open = !_open),
            child: Row(
              spacing: 12,
              children: [
                BearAvatar(gender: value.gender),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Flexible(
                            child: AppText(value.name, maxLines: 1, style: AppFonts.heading(20)),
                          ),
                          Pill(value.grade, tone: Tone.blue, background: AppColors.blueSoft),
                          Icon(
                            _open ? Feather.chevronUp : Feather.chevronDown,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      AppText(
                        value.condition,
                        variant: AppTextVariant.caption,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_open)
            for (final child in widget.children)
              if (child.id != value.id)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.blueMid)),
                  ),
                  child: Tappable(
                    onTap: () {
                      setState(() => _open = false);
                      widget.onChanged(child);
                    },
                    child: Row(
                      spacing: 12,
                      children: [
                        BearAvatar(gender: child.gender, size: 36),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(child.name, style: AppFonts.bodyBold(15)),
                              AppText(child.condition, variant: AppTextVariant.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
