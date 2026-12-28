import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/teacher_home.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/engagements.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stars.dart';
import '../../widgets/upload_box.dart';

const _activities = [
  'Membaca',
  'Interaksi Sosial',
  'Fokus Belajar',
  'Motorik Halus',
  'Menghitung',
  'Menulis',
];

/// Laporan observasi satu sesi.
class DailyReportScreen extends ConsumerStatefulWidget {
  const DailyReportScreen({super.key, required this.sessionId});

  final String? sessionId;

  @override
  ConsumerState<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends ConsumerState<DailyReportScreen> {
  static const _minNote = 10;

  final _note = TextEditingController();
  final _selected = <String>{};
  final Map<String, int> _scores = {'Fokus': 0, 'Komunikasi': 0, 'Regulasi Diri': 0};
  String? _noteError;
  XFile? _photo;

  /// Alamat [_photo] kalau sudah terunggah, supaya percobaan ulang tidak mengunggah lagi.
  String? _photoUrl;
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send(TeacherSession session, String childName, String parentName) async {
    final note = _note.text.trim();
    if (note.length < _minNote) {
      setState(() => _noteError = 'Ceritakan momen penting hari ini minimal $_minNote karakter.');
      await showAlert(context, 'Catatan terlalu singkat', _noteError!);
      return;
    }
    final reports = ref.read(sessionReportsProvider);
    setState(() => _sending = true);
    try {
      if (_photo case final photo?) _photoUrl ??= await reports.uploadPhoto(photo);
      await reports.send(
        session,
        activities: _activities.where(_selected.contains).toList(),
        scores: _scores,
        note: note,
        photoUrl: _photoUrl,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      await showAlert(context, 'Laporan belum terkirim', errorMessage(error));
      return;
    }
    if (!mounted) return;
    // layar ini ditutup dulu, pemberitahuannya tampil di halaman sebelumnya
    final root = Navigator.of(context, rootNavigator: true).context;
    context.canPop() ? context.pop() : context.go('/teacher/jadwal');
    if (!root.mounted) return;
    await showAlert(
      root,
      'Laporan terkirim',
      'Laporan sesi ke-${session.number} $childName sudah dikirim ke $parentName.',
      kind: AlertKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Laporan Harian');
    final sessions = ref.watch(teacherSessionsProvider);
    final engagements = ref.watch(engagementsProvider);
    if (!sessions.hasValue || !engagements.hasValue) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: sessions.isLoading || engagements.isLoading
                ? null
                : sessions.error ?? engagements.error,
            onRetry: () => ref
              ..invalidate(teacherSessionsProvider)
              ..invalidate(engagementsProvider),
          ),
        ],
      );
    }
    final session = sessions.requireValue
        .where((session) => session.id == widget.sessionId)
        .firstOrNull;
    final engagement = engagements.requireValue
        .where((engagement) => engagement.childId == session?.childId)
        .firstOrNull;
    if (session == null || engagement == null || !session.canReport(todayWib())) {
      return AppScreen(
        header: header,
        children: [
          EmptyState(
            title: session == null || engagement == null
                ? 'Sesi tidak ditemukan'
                : session.reported
                ? 'Laporan sudah dikirim'
                : 'Sesi belum berlangsung',
            subtitle: session != null && !session.reported
                ? 'Laporan bisa ditulis setelah sesi berlangsung.'
                : 'Pilih sesi lain dari tab Jadwal.',
          ),
          if (session?.reportId case final reportId?)
            PrimaryButton(
              title: 'Lihat Laporan',
              onPressed: () => context.push('/report-card/$reportId'),
            ),
        ],
      );
    }

    final name = engagement.childName;
    final ready = _selected.isNotEmpty && _scores.values.every((score) => score > 0);
    return AppScreen(
      header: header,
      footer: PrimaryButton(
        title: _sending ? 'Mengirim...' : 'Kirim Laporan',
        icon: Feather.send,
        onPressed: !ready || _sending ? null : () => _send(session, name, engagement.parentName),
      ),
      children: [
        ClayCard.tone(
          Tone.blue,
          child: Row(
            spacing: 14,
            children: [
              BearAvatar(gender: engagement.childGender, size: 60),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      '$name · Sesi ke-${session.number}',
                      style: AppFonts.heading(18, height: 25),
                    ),
                    AppText(
                      '${formatLongDate(session.date)} · ${session.time}',
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('Aktivitas hari ini'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final activity in _activities)
              TogglePill(
                activity,
                selected: _selected.contains(activity),
                onChanged: (selected) =>
                    setState(() => selected ? _selected.add(activity) : _selected.remove(activity)),
              ),
          ],
        ),
        const SectionHeader('Penilaian'),
        ClayCard(
          child: Column(
            spacing: 14,
            children: [
              for (final MapEntry(:key, :value) in _scores.entries)
                RatingRow(
                  key,
                  value: value,
                  onChanged: (score) => setState(() => _scores[key] = score),
                ),
            ],
          ),
        ),
        AppTextField(
          label: 'Catatan pengamatan',
          controller: _note,
          multiline: true,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          placeholder: 'Contoh: $name mulai mau bergantian saat bermain balok bersama temannya.',
          error: _noteError,
          onChanged: (_) {
            if (_noteError != null) setState(() => _noteError = null);
          },
        ),
        UploadBox(
          title: 'Foto kegiatan (opsional)',
          icon: Feather.camera,
          file: _photo,
          onChanged: (photo) => setState(() {
            _photo = photo;
            _photoUrl = null;
          }),
        ),
        if (!ready)
          const AppText(
            'Pilih minimal satu aktivitas dan isi semua penilaian untuk mengirim laporan.',
            variant: AppTextVariant.caption,
          ),
      ],
    );
  }
}

/// Pilihan yang bisa dinyalakan dan dimatikan.
class TogglePill extends StatelessWidget {
  const TogglePill(
    this.label, {
    super.key,
    required this.selected,
    required this.onChanged,
    this.tone = Tone.blue,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    child: Pill(
      label,
      tone: tone,
      large: true,
      solid: selected,
      icon: selected ? Feather.check : null,
      background: selected ? null : Colors.white,
      onTap: () => onChanged(!selected),
    ),
  );
}

/// Nama aspek dengan bintang di bawahnya.
class RatingRow extends StatelessWidget {
  const RatingRow(this.label, {super.key, required this.value, required this.onChanged});

  final String label;

  /// 0 = belum dinilai.
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 10,
    runSpacing: 4,
    children: [
      SizedBox(width: 130, child: AppText(label, style: AppFonts.bodyBold(14))),
      StarInput(value: value, size: 26, onChanged: onChanged),
    ],
  );
}
