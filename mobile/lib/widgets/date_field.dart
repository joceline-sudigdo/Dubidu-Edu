import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Kolom tanggal yang sudah lewat (misalnya tanggal lahir), dipilih dari kalender atau diketik.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String placeholder;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  static String format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime(2018),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
      initialDatePickerMode: value == null ? DatePickerMode.year : DatePickerMode.day,
      helpText: label,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final date = value;
    return Tappable(
      label: '$label, ${date == null ? 'belum dipilih' : format(date)}',
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(28),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          spacing: 14,
          children: [
            const Icon(Feather.calendar, size: 22, color: AppColors.textSecondary),
            Expanded(
              child: AppText(
                date == null ? placeholder : format(date),
                maxLines: 1,
                style: AppFonts.body(
                  16,
                  color: date == null ? AppColors.placeholder : AppColors.text,
                ),
              ),
            ),
            const Icon(Feather.chevronDown, size: 20, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
