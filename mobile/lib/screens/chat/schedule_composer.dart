import 'package:material_ui/material_ui.dart';

import '../../models/chat.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_text.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

const _types = ['Sesi Observasi Pertama', 'Sesi Uji Coba (Trial)', 'Sesi Pendampingan Rutin'];
const _slots = ['08:00 - 11:00', '09:00 - 12:00', '13:00 - 16:00', '15:00 - 17:00'];
const _places = ['Sekolah anak', 'Rumah anak', 'Online (video call)'];

/// Lembar teacher untuk menawarkan jadwal. `null` kalau ditutup tanpa mengirim.
Future<SessionOffer?> showScheduleComposer(BuildContext context) =>
    showAppSheet(context, (context) => const _ScheduleComposer());

class _ScheduleComposer extends StatefulWidget {
  const _ScheduleComposer();

  @override
  State<_ScheduleComposer> createState() => _ScheduleComposerState();
}

class _ScheduleComposerState extends State<_ScheduleComposer> {
  // 10 hari ke depan, mulai besok
  final List<DateTime> _days = [
    for (var i = 1; i <= 10; i++)
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + i),
  ];
  final _detail = TextEditingController();

  String _type = _types[1];
  late DateTime _day = _days.first;
  String _slot = _slots.first;
  String _place = _places.first;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  void _send() {
    final detail = _detail.text.trim();
    final SessionOffer offer = (
      title: _type,
      date: '${dayName(_day)}, ${formatDate(_day)}',
      hours: '$_slot WIB',
      place: detail.isEmpty ? _place : '$_place · $detail',
    );
    Navigator.of(context).pop(offer);
  }

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: 'Tawarkan Jadwal',
      footer: PrimaryButton(title: 'Kirim Tawaran', icon: Feather.send, onPressed: _send),
      children: [
        _choices('Jenis sesi', _types, _type, (value) => _type = value),
        const _Label('Tanggal'),
        EdgeScroll(
          spacing: 8,
          children: [
            for (final day in _days)
              _DayTile(day: day, selected: day == _day, onTap: () => setState(() => _day = day)),
          ],
        ),
        _choices('Jam', _slots, _slot, (value) => _slot = value),
        _choices('Lokasi', _places, _place, (value) => _place = value),
        Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: TextField(
            controller: _detail,
            maxLength: 100,
            style: AppFonts.body(14),
            decoration: InputDecoration(
              border: InputBorder.none,
              isCollapsed: true,
              counterText: '',
              hintText: 'Detail lokasi (opsional), misal SDN Klojen 01',
              hintStyle: AppFonts.body(14, color: AppColors.placeholder),
            ),
          ),
        ),
      ],
    );
  }

  Widget _choices(
    String label,
    List<String> options,
    String selected,
    ValueChanged<String> onSelect,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      _Label(label),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options)
            Tappable(
              selected: option == selected,
              onTap: () => setState(() => onSelect(option)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: option == selected ? AppColors.primary : AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: AppText(
                  option,
                  style: AppFonts.bodyBold(13, color: option == selected ? Colors.white : null),
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: AppText(text, style: AppFonts.bodyBold(14)),
  );
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.selected, required this.onTap});

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final small = AppFonts.body(11, color: selected ? Colors.white : AppColors.textSecondary);
    return Tappable(
      label: '${dayName(day)}, ${formatDate(day)}',
      selected: selected,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 58),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.inputBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            AppText(dayName(day).substring(0, 3), style: small),
            AppText(
              '${day.day}',
              style: AppFonts.heading(18, height: 24, color: selected ? Colors.white : null),
            ),
            AppText(monthName(day).substring(0, 3), style: small),
          ],
        ),
      ),
    );
  }
}
