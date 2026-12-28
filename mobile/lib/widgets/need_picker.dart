import 'package:material_ui/material_ui.dart';

import '../data/needs.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'choice_chip.dart';
import 'tappable.dart';

/// Daftar kebutuhan per kategori; satu kategori terbuka pada satu waktu.
class NeedPicker extends StatefulWidget {
  const NeedPicker({super.key, required this.selected, required this.onToggle});

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  State<NeedPicker> createState() => _NeedPickerState();
}

class _NeedPickerState extends State<NeedPicker> {
  String? _open = needGroups.first.title;

  @override
  Widget build(BuildContext context) {
    return Column(spacing: 12, children: [for (final group in needGroups) _buildGroup(group)]);
  }

  Widget _buildGroup(NeedGroup group) {
    final expanded = _open == group.title;
    final count = group.options.where(widget.selected.contains).length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tappable(
            expanded: expanded,
            onTap: () => setState(() => _open = expanded ? null : group.title),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                spacing: 12,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: group.color,
                    child: Icon(group.icon, size: 20, color: Colors.white),
                  ),
                  Expanded(child: AppText(group.title, style: AppFonts.bodyBold(17))),
                  if (count > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 24),
                      height: 24,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AppText(
                        '$count',
                        style: AppFonts.bodyBold(13, color: AppColors.primary),
                      ),
                    ),
                  Icon(
                    expanded ? Feather.chevronUp : Feather.chevronDown,
                    size: 22,
                    color: AppColors.text,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: !expanded
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        for (final option in group.options)
                          AppChoiceChip(
                            tag: true,
                            label: option,
                            selected: widget.selected.contains(option),
                            onTap: () => widget.onToggle(option),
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
