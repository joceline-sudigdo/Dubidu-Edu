import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/consultation.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/consultations.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar.dart';
import '../../widgets/child_switcher.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import 'psychologists_screen.dart';

extension on ConsultationType {
  IconData get icon => switch (this) {
    ConsultationType.video => Feather.video,
    ConsultationType.call => Feather.phone,
    ConsultationType.chat => Feather.messageCircle,
  };
}

/// Pilih jenis sesi, tanggal, dan jam, lalu lanjut ke pembayaran.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.psychologistId});

  final String psychologistId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _note = TextEditingController();
  ConsultationType _type = ConsultationType.video;

  /// `null` = pilihan pertama yang masih kosong.
  DateTime? _date;
  String? _slotId;
  String? _childId;
  bool _booking = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _book(ConsultationSlot slot, Child? child) async {
    setState(() {
      _booking = true;
      // jam yang barusan dipesan atau direbut orang tidak diam-diam diganti jam lain
      _slotId = slot.id;
    });
    try {
      final paymentId = await ref
          .read(consultationActionsProvider)
          .book(
            psychologistId: widget.psychologistId,
            slotId: slot.id,
            type: _type,
            childId: child?.id,
            note: _note.text.trim(),
          );
      if (mounted) await context.push('/pembayaran/$paymentId');
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Jadwal belum bisa dipesan', errorMessage(error));
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Konsultasi Psikolog');
    final async = ref.watch(bookingProvider(widget.psychologistId));
    final booking = async.value;
    if (booking == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(bookingProvider(widget.psychologistId)),
          ),
        ],
      );
    }

    final (:psychologist, :price, :days) = booking;
    final day = _date == null
        ? days.where((day) => day.status != DayStatus.full).firstOrNull
        : days.where((day) => day.date == _date).firstOrNull;
    final open = [
      for (final slot in day?.slots ?? const <ConsultationSlot>[])
        if (slot.status != SlotStatus.full) slot,
    ];
    final slot = _slotId == null
        ? open.firstOrNull
        : open.where((slot) => slot.id == _slotId).firstOrNull;
    final children = ref.watch(parentHomeProvider).value?.children ?? const <Child>[];
    final child =
        children.where((child) => child.id == _childId).firstOrNull ?? children.firstOrNull;

    return AppScreen(
      header: header,
      footer: Row(
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText('Total Pembayaran', variant: AppTextVariant.caption),
              AppText(
                formatRupiah(price.total),
                style: AppFonts.heading(20, height: 28, color: AppColors.primary),
              ),
            ],
          ),
          Expanded(
            child: PrimaryButton(
              title: _booking ? 'Memesan…' : 'Lanjut Bayar',
              icon: Feather.arrowRight,
              onPressed: slot == null || _booking ? null : () => _book(slot, child),
            ),
          ),
        ],
      ),
      children: [
        const Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Pill('Langkah 2 dari 3: Waktu & Sesi', tone: Tone.blue),
            _Hint(icon: Feather.shield, text: 'Konsultasi Aman', color: AppColors.green),
          ],
        ),
        _PsychologistSummary(psychologist),
        if (children.length > 1) ...[
          const SectionHeader('Konsultasi untuk'),
          ChildSwitcher(
            value: child!,
            children: children,
            onChanged: (child) => setState(() => _childId = child.id),
          ),
        ],
        const SectionHeader('Jenis Sesi'),
        Row(
          spacing: 10,
          children: [
            for (final type in ConsultationType.values)
              Expanded(
                child: _Choice(
                  selected: type == _type,
                  onTap: () => setState(() => _type = type),
                  builder: (color, muted) => Column(
                    spacing: 4,
                    children: [
                      Icon(
                        type.icon,
                        size: 24,
                        color: type == _type ? Colors.white : AppColors.primary,
                      ),
                      _Fit(AppText(type.label, style: AppFonts.bodyBold(15, color: color))),
                      _Fit(AppText(type.hint, style: AppFonts.body(12, color: muted))),
                    ],
                  ),
                ),
              ),
          ],
        ),
        ClayCard.tone(
          Tone.gray,
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 12,
            children: [
              const Icon(Feather.clock, size: 20, color: AppColors.primary),
              Expanded(
                child: AppText(
                  'Durasi sesi ${psychologist.duration} menit, termasuk rangkuman observasi dan '
                  'rencana tindak lanjut tertulis.',
                  variant: AppTextVariant.caption,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
        SectionHeader(
          'Pilih Tanggal',
          right: day == null
              ? null
              : AppText('${monthName(day.date)} ${day.date.year}', variant: AppTextVariant.link),
        ),
        if (day == null)
          const AppText(
            'Belum ada jadwal kosong minggu ini. Coba lagi besok atau pilih psikolog lain.',
            variant: AppTextVariant.caption,
          ),
        Row(
          spacing: 8,
          children: [
            for (final other in days.take(7))
              Expanded(
                child: _DayCard(
                  other,
                  selected: other.date == day?.date,
                  onTap: () => setState(() {
                    _date = other.date;
                    _slotId = null;
                  }),
                ),
              ),
          ],
        ),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 4,
          children: [
            _Legend(AppColors.primary, 'Tersedia'),
            _Legend(AppColors.yellow, 'Hampir penuh'),
            _Legend(AppColors.red, 'Penuh / Libur'),
          ],
        ),
        if (day != null) ...[
          const SectionHeader(
            'Waktu Sesi',
            right: _Hint(icon: Feather.clock, text: 'WIB (UTC+7)'),
          ),
          _SlotGrid(
            slots: day.slots,
            selected: slot?.id,
            onSelect: (id) => setState(() => _slotId = id),
          ),
        ],
        AppTextField(
          label: 'Catatan untuk ${withoutTitle(psychologist.name)}',
          hint: 'Opsional',
          controller: _note,
          multiline: true,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          placeholder:
              'Contoh: sering tantrum saat bel sekolah berbunyi, tidak nyaman dengan '
              'tekstur pakaian tertentu...',
        ),
        const _Hint(icon: Feather.lock, text: 'Catatan hanya dibaca oleh psikolog terkait.'),
        _Bill(price, minutes: psychologist.duration),
      ],
    );
  }
}

/// Tulisan satu baris yang mengecil kalau tidak muat.
class _Fit extends StatelessWidget {
  const _Fit(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: child);
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text, this.color = AppColors.textSecondary});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 5,
    children: [
      Icon(icon, size: 14, color: color),
      Flexible(
        child: AppText(text, variant: AppTextVariant.caption, color: color),
      ),
    ],
  );
}

class _PsychologistSummary extends StatelessWidget {
  const _PsychologistSummary(this.psychologist);

  final Psychologist psychologist;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    Tone.blue,
    child: Row(
      spacing: 14,
      children: [
        Avatar(
          name: psychologist.name,
          url: psychologist.avatarUrl,
          size: 64,
          ring: Colors.white,
          viewable: true,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              AppText(psychologist.name, style: AppFonts.heading(18, height: 24)),
              AppText(psychologist.title, variant: AppTextVariant.caption),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PsychologistRating(psychologist),
                  Pill(
                    'Ganti',
                    trailingIcon: Feather.repeat,
                    background: Colors.white,
                    onTap: () => context.canPop() ? context.pop() : context.go('/konsultasi'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Kotak pilihan; biru saat dipilih.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.onTap,
    required this.builder,
    this.label,
    this.disabledColor = AppColors.surface,
  });

  final bool selected;

  /// `null` = tidak bisa dipilih.
  final VoidCallback? onTap;

  /// Isi dengan warna tulisan utama dan tulisan kecil.
  final Widget Function(Color color, Color muted) builder;
  final String? label;
  final Color disabledColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tappable(
      label: label,
      selected: selected,
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : enabled
              ? Colors.white
              : disabledColor,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: selected ? AppColors.primaryDark : AppColors.border),
          boxShadow: enabled || selected ? AppShadow.soft : null,
        ),
        child: selected
            ? builder(Colors.white, const Color(0xE6FFFFFF))
            : builder(enabled ? AppColors.text : AppColors.textMuted, AppColors.textSecondary),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard(this.day, {required this.selected, required this.onTap});

  final ConsultationDay day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final full = day.status == DayStatus.full;
    final strike = full ? TextDecoration.lineThrough : null;
    return _Choice(
      selected: selected,
      onTap: full ? null : onTap,
      label:
          '${formatLongDate(day.date)}${switch (day.status) {
            DayStatus.open => '',
            DayStatus.few => ', hampir penuh',
            DayStatus.full => ', penuh atau libur',
          }}',
      builder: (color, muted) => Column(
        spacing: 2,
        children: [
          _Fit(AppText(day.name, style: AppFonts.body(13, color: muted))),
          _Fit(
            AppText(
              '${day.date.day}',
              style: AppFonts.heading(20, height: 28, color: color).copyWith(decoration: strike),
            ),
          ),
          CircleAvatar(
            radius: 3,
            backgroundColor: selected
                ? Colors.white
                : switch (day.status) {
                    DayStatus.open => AppColors.primary,
                    DayStatus.few => AppColors.yellow,
                    DayStatus.full => AppColors.red,
                  },
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 5,
    children: [
      CircleAvatar(radius: 4.5, backgroundColor: color),
      AppText(label, variant: AppTextVariant.caption),
    ],
  );
}

class _SlotGrid extends StatelessWidget {
  const _SlotGrid({required this.slots, required this.selected, required this.onSelect});

  final List<ConsultationSlot> slots;
  final String? selected;
  final ValueChanged<String> onSelect;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: _gap,
      runSpacing: 16,
      children: [
        for (final (:id, :time, :status) in slots)
          SizedBox(
            width: ((constraints.maxWidth - _gap * 2) / 3).floorToDouble(),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                _Choice(
                  selected: id == selected,
                  onTap: status == SlotStatus.full ? null : () => onSelect(id),
                  label: switch (status) {
                    SlotStatus.open => time,
                    SlotStatus.last => '$time, sisa 1 slot',
                    SlotStatus.full => '$time, penuh',
                  },
                  disabledColor: AppColors.redSoft,
                  builder: (color, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 5,
                    children: [
                      AppText(
                        time,
                        style: status == SlotStatus.full
                            ? AppFonts.bodyBold(
                                17,
                                color: AppColors.red,
                              ).copyWith(decoration: TextDecoration.lineThrough)
                            : AppFonts.bodyBold(17, color: color),
                      ),
                      if (status == SlotStatus.full)
                        const Icon(Feather.lock, size: 13, color: AppColors.red),
                    ],
                  ),
                ),
                if (status == SlotStatus.last)
                  Positioned(
                    top: -10,
                    child: ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.yellow,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: AppText('Sisa 1 Slot', style: AppFonts.bodyBold(11)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Bill extends StatelessWidget {
  const _Bill(this.price, {required this.minutes});

  final ConsultationPrice price;
  final int minutes;

  @override
  Widget build(BuildContext context) => ClayCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 6,
          children: [
            const Icon(Mci.receipt, size: 22, color: AppColors.primary),
            Expanded(child: AppText('Rincian Biaya Sesi', style: AppFonts.headingSemiBold(17))),
          ],
        ),
        _row('Biaya sesi ($minutes menit)', formatRupiah(price.base)),
        if (price.percent > 0)
          _row(
            'Diskon (${price.percent}%)',
            '-${formatRupiah(price.base - price.total)}',
            color: AppColors.red,
          ),
        const Divider(height: 1, color: AppColors.border),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('Total Biaya', style: AppFonts.headingSemiBold(18)),
                  const AppText('Sudah termasuk PPN', variant: AppTextVariant.caption),
                ],
              ),
            ),
            AppText(
              formatRupiah(price.total),
              style: AppFonts.heading(22, height: 30, color: AppColors.primary),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.greenSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: const Row(
            spacing: 10,
            children: [
              Icon(Feather.checkCircle, size: 18, color: AppColors.green),
              Expanded(
                child: AppText(
                  'Garansi reschedule bebas biaya s.d. 2 jam sebelum sesi berlangsung. Dukungan '
                  'penuh untuk orang tua hebat!',
                  variant: AppTextVariant.caption,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row(String label, String value, {Color color = AppColors.text}) => Row(
    spacing: 8,
    children: [
      Expanded(child: AppText(label, color: color)),
      AppText(value, color: color),
    ],
  );
}
