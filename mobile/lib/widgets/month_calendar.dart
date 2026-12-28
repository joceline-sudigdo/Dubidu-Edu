import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'app_text.dart';
import 'clay_card.dart';
import 'tappable.dart';

/// Tanda di satu tanggal: [filled] mewarnai harinya, [dot] titik kecil di bawah angkanya.
typedef DayMark = ({bool filled, Color? dot, String label});

/// Kalender satu bulan.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.marks,
    required this.onMonth,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final Map<DateTime, DayMark> marks;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onSelect;

  static const _weekdays = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    // kolom pertama hari Minggu
    final offset = month.weekday % 7;
    // hari bertanda sudah biru, jadi pilihan memakai biru yang lebih tua
    final darkSelection = marks.values.any((mark) => mark.filled);
    final weeks = ((offset + DateUtils.getDaysInMonth(month.year, month.month)) / 7).ceil();

    return ClayCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppText('${monthName(month)} ${month.year}', style: AppFonts.heading(22)),
                ),
              ),
              for (final (icon, label, delta) in const [
                (Feather.chevronLeft, 'Bulan sebelumnya', -1),
                (Feather.chevronRight, 'Bulan berikutnya', 1),
              ])
                Tappable(
                  label: label,
                  onTap: () => onMonth(DateTime(month.year, month.month + delta)),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primarySoft,
                    child: Icon(icon, size: 20, color: AppColors.text),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final (i, day) in _weekdays.indexed)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AppText(
                        day,
                        style: AppFonts.body(
                          13,
                          color: i == 0 ? AppColors.red : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var weekday = 0; weekday < 7; weekday++)
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 0.9,
                      child: Builder(
                        builder: (context) {
                          final date = DateTime(
                            month.year,
                            month.month,
                            week * 7 + weekday + 1 - offset,
                          );
                          if (date.month != month.month) return _OutsideDay(date.day);
                          return _Day(
                            date: date,
                            mark: marks[date],
                            selected: date == selected,
                            darkSelection: darkSelection,
                            today: date == today,
                            onTap: () => onSelect(date),
                          );
                        },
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

class _OutsideDay extends StatelessWidget {
  const _OutsideDay(this.day);

  final int day;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: AppText('$day', style: AppFonts.body(13, color: AppColors.textMuted)),
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.mark,
    required this.selected,
    required this.darkSelection,
    required this.today,
    required this.onTap,
  });

  final DateTime date;
  final DayMark? mark;
  final bool selected;
  final bool darkSelection;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mark = this.mark;
    final filled = mark?.filled ?? false;
    final strong = selected || filled;
    final edge = today
        ? AppColors.yellow
        : strong
        ? AppColors.primaryDark
        : AppColors.blueMid;
    final side = today ? BorderSide(color: edge, width: 2) : BorderSide.none;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Tappable(
        label: [formatLongDate(date), if (today) 'hari ini', ?mark?.label].join(', '),
        selected: selected,
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: selected && darkSelection
                ? AppColors.primaryDark
                : strong
                ? AppColors.primary
                : AppColors.primarySoft,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              top: side,
              left: side,
              right: side,
              bottom: BorderSide(color: edge, width: 3),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(
                  '${date.day}',
                  style: AppFonts.bodyBold(15, color: strong ? Colors.white : null),
                ),
              ),
              if (mark?.dot case final dot?)
                Positioned(
                  bottom: 3,
                  child: CircleAvatar(
                    radius: 3,
                    backgroundColor: selected && dot == AppColors.green ? Colors.white : dot,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keterangan warna kalender.
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key, required this.color, required this.label, this.ring = false});

  final Color color;
  final String label;
  final bool ring;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      boxShadow: AppShadow.soft,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ring ? null : color,
            border: ring ? Border.all(color: color, width: 2) : null,
          ),
        ),
        AppText(label, style: AppFonts.bodyBold(12)),
      ],
    ),
  );
}
