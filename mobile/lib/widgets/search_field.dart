import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'tappable.dart';

/// Kolom cari dengan tombol hapus.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: AppColors.blueMid, width: 1.5),
      boxShadow: AppShadow.soft,
    ),
    child: Row(
      spacing: 12,
      children: [
        const Icon(Feather.search, size: 20, color: AppColors.textSecondary),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            textInputAction: TextInputAction.search,
            style: AppFonts.body(15),
            decoration: InputDecoration.collapsed(
              hintText: hint,
              hintStyle: AppFonts.body(15, color: AppColors.placeholder),
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          Tappable(
            label: 'Hapus pencarian',
            onTap: () {
              controller.clear();
              onChanged();
            },
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Feather.xCircle, size: 18, color: AppColors.textSecondary),
            ),
          ),
      ],
    ),
  );
}
