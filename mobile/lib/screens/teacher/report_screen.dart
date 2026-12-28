import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/engagement.dart';
import '../../models/progress_report.dart';
import '../../models/report.dart';
import '../../models/teacher_home.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/engagements.dart';
import '../../services/pdf.dart';
import '../../services/reports.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/child_switcher.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/segmented.dart';
import '../../widgets/upload_box.dart';
import 'daily_report_screen.dart';

const _minNote = 10;

/// Isian laporan satu anak yang belum dikirim.
class _Draft {
  final note = TextEditingController();
  final summary = TextEditingController();
  final homeTip = TextEditingController();
  final improved = <String>[];
  final attention = <String>[];
  final ratings = <String, int>{};
  final List<XFile?> photos = [null, null];

  final highlight = TextEditingController();
  final finalSummary = TextEditingController();
  final closing = TextEditingController();
  final recommendationNote = TextEditingController();
  Recommendation? recommendation;

  void dispose() {
    for (final controller in [
      note,
      summary,
      homeTip,
      highlight,
      finalSummary,
      closing,
      recommendationNote,
    ]) {
      controller.dispose();
    }
  }
}

/// Laporan mingguan dan laporan akhir pendampingan, dikirim ke chat orang tua.
class TeacherReportScreen extends ConsumerStatefulWidget {
  const TeacherReportScreen({super.key, this.childId});

  /// Anak yang dipilih lebih dulu.
  final String? childId;

  @override
  ConsumerState<TeacherReportScreen> createState() => _TeacherReportScreenState();
}

class _TeacherReportScreenState extends ConsumerState<TeacherReportScreen> {
  late String? _childId = widget.childId;
  int _tab = 0;
  bool _busy = false;

  /// Per anak, jadi berpindah anak tidak menghapus isian.
  final _drafts = <String, _Draft>{};

  @override
  void dispose() {
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<bool> _noteOk(TextEditingController note, String name) async {
    if (note.text.trim().length >= _minNote) return true;
    await showAlert(context, '$name terlalu singkat', 'Tulis minimal $_minNote karakter.');
    return false;
  }

  Future<void> _sendWeekly(Child child, Engagement? engagement, _Draft draft) async {
    if (!await _noteOk(draft.note, 'Catatan observasi')) return;
    final sent = await _send(
      child,
      engagement,
      weeklyMessage(
        childName: child.name,
        date: todayWib(),
        note: draft.note.text.trim(),
        improved: draft.improved,
        summary: draft.summary.text.trim(),
        attention: draft.attention,
        homeTip: draft.homeTip.text.trim(),
        ratings: draft.ratings,
      ),
      photos: draft.photos.nonNulls.toList(),
      title: 'Laporan terkirim',
      name: 'Laporan mingguan',
    );
    if (sent) _finish(child);
  }

  Future<void> _sendFinal(Child child, Engagement? engagement, _Draft draft) async {
    if (!await _noteOk(draft.closing, 'Catatan penutup') || !mounted) return;
    final recommendation = draft.recommendation;
    if (recommendation == null) {
      await showAlert(
        context,
        'Rekomendasi belum dipilih',
        'Pilih satu rekomendasi lanjutan untuk ${child.name}.',
      );
      return;
    }
    final sent = await _send(
      child,
      engagement,
      finalMessage(
        childName: child.name,
        date: todayWib(),
        highlight: draft.highlight.text.trim(),
        summary: draft.finalSummary.text.trim(),
        growth: _growth(child),
        closing: draft.closing.text.trim(),
        recommendation: recommendation,
        recommendationNote: draft.recommendationNote.text.trim(),
      ),
      title: 'Laporan akhir terkirim',
      name: 'Laporan akhir',
    );
    if (sent) _finish(child);
  }

  Future<bool> _send(
    Child child,
    Engagement? engagement,
    String message, {
    required String title,
    required String name,
    List<XFile> photos = const [],
  }) async {
    if (!mounted) return false;
    final chatId = engagement?.chatId;
    if (chatId == null) {
      await showAlert(
        context,
        'Chat belum tersedia',
        'Laporan dikirim lewat chat, tapi kamu belum punya percakapan dengan orang tua '
            '${child.name}.',
      );
      return false;
    }
    setState(() => _busy = true);
    final bool photosSent;
    try {
      photosSent = await ref.read(sessionReportsProvider).sendToChat(chatId, message, photos);
    } on Exception catch (error) {
      if (!mounted) return false;
      setState(() => _busy = false);
      await showAlert(context, 'Laporan belum terkirim', errorMessage(error));
      return false;
    }
    if (!mounted) return false;
    setState(() => _busy = false);
    await showAlert(
      context,
      photosSent ? title : 'Fotonya belum terkirim',
      photosSent
          ? '$name ${child.name} sudah dikirim ke chat ${engagement!.parentName}.'
          : '$name ${child.name} sudah masuk ke chat ${engagement!.parentName}, tapi fotonya '
                'belum. Kirim ulang fotonya dari ruang chat.',
      kind: photosSent ? AlertKind.success : AlertKind.info,
    );
    return true;
  }

  void _finish(Child child) {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/teacher/jadwal');
    }
  }

  Future<void> _export(Child child, _Draft draft) async {
    setState(() => _busy = true);
    try {
      final date = todayWib();
      final title = 'Laporan Akhir ${child.name}';
      final growth = _growth(child);
      List<String> filled(List<TextEditingController> controllers) => [
        for (final controller in controllers)
          if (controller.text.trim() case final text when text.isNotEmpty) text,
      ];
      final bytes = await buildPdf(title, formatLongDate(date), [
        pdfSection(
          'Ringkasan',
          rows: [('Anak', '${child.fullName} (${child.grade})')],
          paragraphs: filled([draft.highlight, draft.finalSummary]),
        ),
        if (growth.isNotEmpty)
          pdfSection(
            'Perbandingan Sesi Awal vs Akhir',
            rows: [for (final aspect in growth) (aspect.label, growthLabel(aspect))],
          ),
        if (filled([draft.closing]) case final closing when closing.isNotEmpty)
          pdfSection('Catatan Penutup', paragraphs: closing),
        if (draft.recommendation case final recommendation?)
          pdfSection(
            'Rekomendasi Lanjutan',
            bullets: [recommendation.label],
            paragraphs: filled([draft.recommendationNote]),
          ),
      ]);
      await ref.read(pdfSaverProvider).save(bytes, pdfFilename(title, date));
    } on Object {
      if (mounted) {
        await showAlert(context, 'Gagal membuat PDF', 'Coba lagi beberapa saat lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Kosong selama laporan sesinya belum cukup untuk dibandingkan.
  List<AspectGrowth> _growth(Child child) {
    final reports = ref.read(childReportsProvider(child.id)).value ?? const [];
    return reports.length < 2 ? const [] : Growth.from(reports).aspects;
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Report Card');
    final async = ref.watch(teacherHomeProvider);
    final home = async.value;
    if (home == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(teacherHomeProvider),
          ),
        ],
      );
    }
    final child =
        home.children.where((child) => child.id == _childId).firstOrNull ??
        home.children.firstOrNull;
    if (child == null) {
      return const AppScreen(
        header: header,
        children: [
          EmptyState(
            title: 'Belum ada anak yang diasuh',
            subtitle: 'Laporan bisa dibuat setelah kontrak disetujui orang tua.',
          ),
        ],
      );
    }

    final engagement = ref
        .watch(engagementsProvider)
        .value
        ?.where(
          (engagement) =>
              engagement.childId == child.id && engagement.status == EngagementStatus.active,
        )
        .firstOrNull;
    final reports = ref.watch(childReportsProvider(child.id));
    final draft = _drafts.putIfAbsent(child.id, _Draft.new);
    return AppScreen(
      header: header,
      footer: _tab == 0
          ? PrimaryButton(
              title: _busy ? 'Mengirim...' : 'Kirim Laporan',
              icon: Feather.send,
              onPressed: _busy ? null : () => _sendWeekly(child, engagement, draft),
            )
          : Row(
              spacing: 10,
              children: [
                Expanded(
                  flex: 2,
                  child: SoftButton(
                    title: 'Unduh PDF',
                    icon: Feather.download,
                    color: AppColors.primary,
                    height: 56,
                    onTap: _busy ? null : () => _export(child, draft),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: PrimaryButton(
                    title: 'Buat Laporan Akhir',
                    onPressed: _busy ? null : () => _sendFinal(child, engagement, draft),
                  ),
                ),
              ],
            ),
      children: [
        ChildSwitcher(
          value: child,
          children: home.children,
          onChanged: (child) => setState(() => _childId = child.id),
        ),
        Segmented(
          labels: const ['Laporan Mingguan', 'Pendampingan Selesai'],
          index: _tab,
          onChanged: (tab) => setState(() => _tab = tab),
        ),
        AppText(
          'Laporan ini dikirim sebagai pesan ke chat ${engagement?.parentName ?? 'orang tua'}.',
          variant: AppTextVariant.caption,
        ),
        // isian tiap anak dan tab punya kolomnya sendiri
        KeyedSubtree(
          key: ValueKey((child.id, _tab)),
          child: _tab == 0
              ? _WeeklyForm(child, draft)
              : _FinalForm(child, draft, reports: reports.value, growth: _growth(child)),
        ),
      ],
    );
  }
}

class _WeeklyForm extends StatefulWidget {
  const _WeeklyForm(this.child, this.draft);

  final Child child;
  final _Draft draft;

  @override
  State<_WeeklyForm> createState() => _WeeklyFormState();
}

class _WeeklyFormState extends State<_WeeklyForm> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final name = widget.child.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        AppTextField(
          label: 'Catatan Observasi',
          controller: draft.note,
          multiline: true,
          maxLength: 1500,
          textCapitalization: TextCapitalization.sentences,
          placeholder:
              'Contoh: Minggu ini $name lebih tenang saat transisi antar kegiatan dan mulai '
              'menyelesaikan tugas tanpa diingatkan.',
        ),
        _PointsEditor(
          tone: Tone.green,
          icon: Feather.trendingUp,
          title: 'Yang Meningkat',
          points: draft.improved,
          example: 'Contoh: kontak mata lebih lama',
          field: AppTextField(
            label: 'Ringkasan kemajuan (opsional)',
            controller: draft.summary,
            multiline: true,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            placeholder: 'Contoh: bisa duduk fokus 15 menit, sebelumnya 8 menit.',
          ),
        ),
        _PointsEditor(
          tone: Tone.red,
          icon: Feather.alertCircle,
          title: 'Perlu Perhatian',
          points: draft.attention,
          example: 'Contoh: sensitif suara keras',
          field: AppTextField(
            label: 'Tips untuk di rumah (opsional)',
            controller: draft.homeTip,
            multiline: true,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            placeholder: 'Contoh: beri tahu 5 menit sebelum berganti kegiatan.',
          ),
        ),
        const SectionHeader('Penilaian Aspek Perkembangan'),
        ClayCard(
          child: Column(
            spacing: 14,
            children: [
              for (final aspect in weeklyAspects)
                RatingRow(
                  aspect,
                  value: draft.ratings[aspect] ?? 0,
                  onChanged: (rating) => setState(() => draft.ratings[aspect] = rating),
                ),
            ],
          ),
        ),
        const SectionHeader('Foto Kegiatan'),
        for (final (i, photo) in draft.photos.indexed)
          UploadBox(
            title: 'Foto ${i + 1} (opsional)',
            icon: Feather.camera,
            file: photo,
            onChanged: (photo) => setState(() => draft.photos[i] = photo),
          ),
      ],
    );
  }
}

/// Daftar poin yang bisa ditambah dan dihapus, dengan satu isian di bawahnya.
class _PointsEditor extends StatefulWidget {
  const _PointsEditor({
    required this.tone,
    required this.icon,
    required this.title,
    required this.points,
    required this.example,
    required this.field,
  });

  final Tone tone;
  final IconData icon;
  final String title;
  final List<String> points;
  final String example;
  final Widget field;

  @override
  State<_PointsEditor> createState() => _PointsEditorState();
}

class _PointsEditorState extends State<_PointsEditor> {
  Future<void> _add() async {
    final point = await showPrompt(
      context,
      title: widget.title,
      label: 'Poin baru',
      placeholder: widget.example,
      submit: 'Tambah',
      maxLength: 60,
      validate: (value) => value.isEmpty
          ? 'Tulis poinnya dulu.'
          : widget.points.contains(value)
          ? 'Poin ini sudah ada.'
          : null,
    );
    if (point != null && mounted) setState(() => widget.points.add(point));
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone;
    return ClayCard.tone(
      tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(widget.icon, size: 20, color: tone.foreground),
              Expanded(
                child: AppText(
                  widget.title,
                  style: AppFonts.headingSemiBold(16, color: tone.foreground),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final point in widget.points)
                Semantics(
                  hint: 'Ketuk untuk menghapus',
                  child: Pill(
                    point,
                    tone: tone,
                    large: true,
                    background: Colors.white,
                    trailingIcon: Feather.x,
                    onTap: () => setState(() => widget.points.remove(point)),
                  ),
                ),
              Pill('Tambah', tone: tone, large: true, solid: true, icon: Feather.plus, onTap: _add),
            ],
          ),
          widget.field,
        ],
      ),
    );
  }
}

class _FinalForm extends StatefulWidget {
  const _FinalForm(this.child, this.draft, {required this.reports, required this.growth});

  final Child child;
  final _Draft draft;

  /// `null` = belum termuat.
  final List<SessionReport>? reports;
  final List<AspectGrowth> growth;

  @override
  State<_FinalForm> createState() => _FinalFormState();
}

class _FinalFormState extends State<_FinalForm> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final name = widget.child.name;
    final reports = widget.reports;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const SectionHeader('Ringkasan'),
        AppTextField(
          label: 'Pencapaian utama (opsional)',
          controller: draft.highlight,
          maxLength: 120,
          textCapitalization: TextCapitalization.sentences,
          placeholder: 'Contoh: $name berani memulai percakapan',
        ),
        AppTextField(
          label: 'Ringkasan perkembangan (opsional)',
          controller: draft.finalSummary,
          multiline: true,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          placeholder: 'Contoh: selama 3 bulan $name makin mandiri mengikuti rutinitas kelas.',
        ),
        const SectionHeader('Sesi Awal vs Sesi Akhir'),
        ClayCard(
          child: widget.growth.isEmpty
              ? AppText(
                  reports == null
                      ? 'Memuat laporan sesi...'
                      : 'Perbandingan muncul setelah ada minimal dua laporan sesi.',
                  variant: AppTextVariant.caption,
                )
              : Column(
                  spacing: 14,
                  children: [for (final aspect in widget.growth) _GrowthRow(aspect)],
                ),
        ),
        AppTextField(
          label: 'Catatan Penutup',
          controller: draft.closing,
          multiline: true,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          placeholder:
              'Contoh: terima kasih atas kepercayaannya. $name siap belajar lebih mandiri.',
        ),
        const SectionHeader('Rekomendasi Lanjutan'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in Recommendation.values)
              TogglePill(
                option.label,
                tone: option == Recommendation.psychologist ? Tone.red : Tone.blue,
                selected: draft.recommendation == option,
                onChanged: (_) => setState(() => draft.recommendation = option),
              ),
          ],
        ),
        AppTextField(
          label: 'Catatan rekomendasi (opsional)',
          controller: draft.recommendationNote,
          multiline: true,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          placeholder: 'Contoh: cukup satu sesi per minggu untuk menjaga kebiasaannya.',
        ),
      ],
    );
  }
}

class _GrowthRow extends StatelessWidget {
  const _GrowthRow(this.aspect);

  final AspectGrowth aspect;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      spacing: 6,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(child: AppText(aspect.label, style: AppFonts.bodyBold(14))),
            AppText(
              growthLabel(aspect),
              style: AppFonts.bodyBold(14, color: aspect.tone.foreground),
            ),
          ],
        ),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: aspect.now / 5,
            minHeight: 8,
            color: aspect.tone.foreground,
            backgroundColor: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    ),
  );
}
