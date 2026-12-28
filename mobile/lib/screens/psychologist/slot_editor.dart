import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/consultation.dart';
import '../../services/api_errors.dart';
import '../../services/my_psychologist.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

const _hours = [
  '08:00',
  '09:00',
  '10:00',
  '11:00',
  '13:00',
  '14:00',
  '15:00',
  '16:00',
  '18:00',
  '19:00',
];

/// Kartu untuk membuka dan menutup jam yang bisa dipesan orang tua.
class SlotEditor extends ConsumerStatefulWidget {
  const SlotEditor({super.key});

  @override
  ConsumerState<SlotEditor> createState() => _SlotEditorState();
}

class _SlotEditorState extends ConsumerState<SlotEditor> {
  final List<DateTime> _days = practiceDates();
  late DateTime _day = _days.first;

  /// Jam yang akan dibuka, boleh di beberapa tanggal: "2026-12-29 09:00".
  final Set<String> _picked = {};
  bool _saving = false;

  static String _key(DateTime day) =>
      '${day.year}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}';

  PracticeHours get _practice => ref.read(practiceHoursProvider.notifier);

  Future<void> _tap(String time, ConsultationSlot? slot) async {
    if (_saving) return;
    if (slot == null) {
      final pick = '${_key(_day)} $time';
      setState(() => _picked.remove(pick) || _picked.add(pick));
      return;
    }
    if (slot.status == SlotStatus.full) {
      return showAlert(
        context,
        'Sudah dipesan',
        'Jam ini sudah dibooking orang tua dan tidak bisa diubah.',
      );
    }
    final yes = await showConfirm(
      context,
      'Tutup jam $time?',
      'Jam ini tidak akan bisa dipesan lagi.',
      confirm: 'Tutup',
      destructive: true,
    );
    if (!yes || !mounted) return;
    setState(() => _saving = true);
    try {
      await _practice.close(slot.id);
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Jam belum ditutup', errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _open() async {
    setState(() => _saving = true);
    final int count;
    try {
      count = await _practice.open([
        for (final pick in _picked) '${pick.replaceFirst(' ', 'T')}:00+07:00',
      ]);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showAlert(context, 'Jadwal belum dibuka', errorMessage(error));
      return;
    }
    if (!mounted) return;
    setState(() {
      _picked.clear();
      _saving = false;
    });
    await showAlert(
      context,
      'Jadwal dibuka',
      '$count jam konsultasi sekarang bisa dipesan orang tua.',
      kind: AlertKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(practiceHoursProvider);
    final hours = async.value;
    final minutes = ref.watch(myPsychologistProvider).value?.minutes;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 10,
            children: [
              const Icon(Feather.clock, size: 20, color: AppColors.primary),
              Expanded(
                child: AppText('Buka jam konsultasi', style: AppFonts.heading(17, height: 24)),
              ),
            ],
          ),
          AppText(
            'Pilih tanggal lalu ketuk jam yang ingin dibuka '
            '(${minutes == null ? '' : 'sesi $minutes menit, '}WIB). '
            'Ketuk jam biru untuk menutupnya lagi.',
            variant: AppTextVariant.caption,
          ),
          if (hours == null)
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref
                ..invalidate(myPsychologistProvider)
                ..invalidate(practiceHoursProvider),
            )
          else
            ..._buildHours(hours),
        ],
      ),
    );
  }

  List<Widget> _buildHours(Map<String, List<ConsultationSlot>> hours) {
    final slots = {
      for (final slot in hours[_key(_day)] ?? const <ConsultationSlot>[]) slot.time: slot,
    };
    final times = {..._hours, ...slots.keys}.toList()..sort();
    return [
      EdgeScroll(
        spacing: 8,
        gutter: 18,
        children: [
          for (final day in _days)
            _DayTile(
              day: day,
              open: (hours[_key(day)] ?? const []).length,
              selected: day == _day,
              onTap: () => setState(() => _day = day),
            ),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final time in times)
            _HourChip(
              time,
              state: switch (slots[time]?.status) {
                SlotStatus.full => _HourState.booked,
                SlotStatus.open || SlotStatus.last => _HourState.open,
                null when _picked.contains('${_key(_day)} $time') => _HourState.picked,
                null => _HourState.closed,
              },
              onTap: () => _tap(time, slots[time]),
            ),
        ],
      ),
      Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          for (final state in [_HourState.open, _HourState.picked, _HourState.booked])
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                CircleAvatar(radius: 5, backgroundColor: state.color),
                AppText(state.label, variant: AppTextVariant.caption),
              ],
            ),
        ],
      ),
      PrimaryButton(
        title: _saving
            ? 'Menyimpan…'
            : _picked.isEmpty
            ? 'Pilih jam dulu'
            : 'Buka ${_picked.length} jam',
        height: 48,
        onPressed: _saving || _picked.isEmpty ? null : _open,
      ),
    ];
  }
}

enum _HourState {
  closed('Belum dibuka', AppColors.inputBackground),
  open('Dibuka', AppColors.primary),
  picked('Akan dibuka', AppColors.green),
  booked('Sudah dipesan', AppColors.red);

  const _HourState(this.label, this.color);

  final String label;
  final Color color;
}

class _HourChip extends StatelessWidget {
  const _HourChip(this.time, {required this.state, required this.onTap});

  final String time;
  final _HourState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    label: '$time, ${state.label}',
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: state.color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: AppText(
        time,
        style: AppFonts.bodyBold(14, color: state == _HourState.closed ? null : Colors.white),
      ),
    ),
  );
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.open,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;

  /// Jumlah jam yang sudah dibuka, termasuk yang sudah dipesan.
  final int open;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.textSecondary;
    return Tappable(
      label: '${dayName(day)}, ${formatDate(day)}${open > 0 ? ', $open jam dibuka' : ''}',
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
            AppText(dayName(day).substring(0, 3), style: AppFonts.body(11, color: color)),
            AppText(
              '${day.day}',
              style: AppFonts.heading(18, height: 24, color: selected ? Colors.white : null),
            ),
            AppText(
              open > 0 ? '$open jam' : monthName(day).substring(0, 3),
              style: open > 0
                  ? AppFonts.bodyBold(11, color: selected ? Colors.white : AppColors.primary)
                  : AppFonts.body(11, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
