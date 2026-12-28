import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/registration.dart';
import '../../models/report.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/engagements.dart';
import '../../services/parent_home.dart';
import '../../services/pdf.dart';
import '../../services/reports.dart';
import '../../services/session.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/arrow_link.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/image_viewer.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stars.dart';
import '../../widgets/tappable.dart';

const _aspectIcons = {
  'Fokus': Mci.headLightbulbOutline,
  'Sosial': Mci.accountGroupOutline,
  'Sensori': Mci.earHearing,
  'Komunikasi': Mci.accountVoice,
  'Kemandirian': Mci.humanChild,
  'Regulasi Emosi': Mci.emoticonConfusedOutline,
  'Akademik': Mci.bookOpenPageVariantOutline,
};

/// Potongan `**tebal**` di catatan teacher.
final _bold = RegExp(r'\*\*([^*]+)\*\*');

/// Report card lengkap satu sesi.
class ReportCardScreen extends ConsumerStatefulWidget {
  const ReportCardScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ReportCardScreen> createState() => _ReportCardScreenState();
}

class _ReportCardScreenState extends ConsumerState<ReportCardScreen> {
  bool _exporting = false;

  Future<void> _export(ReportDetail report, Child? child) async {
    setState(() => _exporting = true);
    try {
      final SessionReport(:number, :date, :teacher, :time, :achievement) = report.summary;
      final name = child?.fullName ?? report.childName;
      final title = 'Report Card $name';
      final bytes = await buildPdf(title, 'Sesi ke-$number · ${formatLongDate(date)} · $teacher', [
        pdfSection(
          'Ringkasan Sesi',
          rows: [
            ('Anak', child == null ? name : '$name (${child.grade})'),
            ('Shadow Teacher', teacher),
            ('Waktu', time),
            ('Progres minggu ini', report.progressLabel),
          ],
        ),
        if (report.notes.isNotEmpty)
          pdfSection(
            'Catatan dari ${firstName(teacher)}',
            paragraphs: [
              for (final note in report.notes) note.replaceAllMapped(_bold, (m) => m[1]!),
            ],
          ),
        if (report.improved.isNotEmpty || achievement != null)
          pdfSection('Yang Meningkat', bullets: report.improved, paragraphs: [?achievement]),
        if (report.attention.isNotEmpty || report.homeTip != null)
          pdfSection(
            'Perlu Perhatian',
            bullets: report.attention,
            paragraphs: [if (report.homeTip case final tip?) 'Tips di rumah: $tip'],
          ),
        pdfSection(
          'Penilaian Aspek Perkembangan',
          rows: [
            for (final aspect in report.aspects)
              (aspect.label, '${aspect.value.toStringAsFixed(1)} / 5 · ${aspect.trend}'),
          ],
        ),
      ]);
      await ref.read(pdfSaverProvider).save(bytes, pdfFilename(title, date));
    } on Object {
      if (mounted) {
        await showAlert(context, 'Gagal membuat PDF', 'Coba lagi beberapa saat lagi.');
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(reportProvider(widget.id));
    final report = async.value;
    if (report == null) {
      return AppScreen(
        header: const ScreenHeader(title: 'Report Card'),
        children: [
          switch (async.error) {
            ApiException(status: 403 || 404) when !async.isLoading => const EmptyState(
              title: 'Report card tidak ditemukan',
            ),
            final error => LoadState(
              error: async.isLoading ? null : error,
              onRetry: () => ref.invalidate(reportProvider(widget.id)),
            ),
          },
        ],
      );
    }

    // teacher membuka laporan yang ditulisnya sendiri
    final parent = ref.watch(sessionProvider)?.role == UserRole.parent;
    final children = parent
        ? ref.watch(parentHomeProvider).value?.children
        : ref.watch(teacherHomeProvider).value?.children;
    final child = children?.where((child) => child.name == report.childName).firstOrNull;
    final summary = report.summary;
    return AppScreen(
      header: const ScreenHeader(title: 'Report Card'),
      footer: Row(
        spacing: 12,
        children: [
          Expanded(
            child: SoftButton(
              title: 'Unduh PDF',
              icon: Feather.download,
              color: AppColors.primary,
              height: 56,
              onTap: _exporting ? null : () => _export(report, child),
            ),
          ),
          if (parent)
            Expanded(
              child: PrimaryButton(
                title: 'Beri Ulasan',
                leading: const Icon(Feather.edit3, size: 20, color: Colors.white),
                onPressed: () => context.push('/beri-ulasan?laporan=${widget.id}'),
              ),
            ),
        ],
      ),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            const Pill('Laporan Resmi Terverifikasi', tone: Tone.green, icon: Feather.checkCircle),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                const Icon(Feather.clock, size: 12, color: AppColors.textSecondary),
                Flexible(
                  child: AppText(
                    'Diverifikasi ${formatShortDate(report.sentAt)}, '
                    '${formatTime(report.sentAt)} WIB',
                    variant: AppTextVariant.caption,
                  ),
                ),
              ],
            ),
          ],
        ),
        _ChildCard(report: report, child: child),
        if (report.notes.isNotEmpty) _NotesCard(report),
        if (report.improved.isNotEmpty || summary.achievement != null)
          _PointsCard(
            tone: Tone.green,
            icon: Feather.trendingUp,
            title: 'Yang Meningkat',
            bullet: Feather.check,
            points: report.improved,
            footer: summary.achievement == null
                ? null
                : AppText(
                    summary.achievement!,
                    variant: AppTextVariant.caption,
                    color: AppColors.text,
                  ),
          ),
        if (report.attention.isNotEmpty || report.homeTip != null)
          _PointsCard(
            tone: Tone.red,
            icon: Feather.alertCircle,
            title: 'Perlu Perhatian',
            bullet: Feather.alertCircle,
            points: report.attention,
            footer: report.homeTip == null ? null : _HomeTip(report.homeTip!),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('Penilaian Aspek Perkembangan'),
            AppText(
              'Evaluasi holistik sesi belajar ke-${summary.number} (Skala 1 - 5)',
              variant: AppTextVariant.caption,
            ),
          ],
        ),
        for (final aspect in report.aspects) _AspectCard(aspect),
        _GrowthCard(report: report, child: child),
        if (report.photos.isNotEmpty) _PhotosCard(report.photos),
      ],
    );
  }
}

class _ChildCard extends ConsumerWidget {
  const _ChildCard({required this.report, required this.child});

  final ReportDetail report;

  /// `null` selama data anak belum termuat.
  final Child? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SessionReport(:number, :date, :teacher, :achievement) = report.summary;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              BearAvatar(gender: child?.gender ?? Gender.female, size: 60),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Flexible(
                          child: AppText(
                            child?.fullName ?? report.childName,
                            style: AppFonts.heading(18, height: 25),
                          ),
                        ),
                        if (child case final child?) Pill(child.grade, tone: Tone.blue),
                      ],
                    ),
                    Row(
                      spacing: 6,
                      children: [
                        const Icon(Feather.calendar, size: 13, color: AppColors.textSecondary),
                        Expanded(
                          child: AppText(
                            'Sesi ke-$number · ${formatDate(date)}',
                            variant: AppTextVariant.caption,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Pill('Laporan Mingguan', tone: Tone.blue, solid: true),
          _TintBox(
            tone: Tone.blue,
            children: [
              Avatar(name: teacher, url: ref.watch(teacherAvatarProvider(teacher)), size: 38),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText('Shadow Teacher', variant: AppTextVariant.caption),
                    Row(
                      spacing: 6,
                      children: [
                        Flexible(child: AppText(teacher, style: AppFonts.bodyBold(15))),
                        const Icon(Mci.checkDecagram, size: 15, color: AppColors.primary),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          _TintBox(
            tone: Tone.green,
            children: [
              const Icon(Mci.partyPopper, size: 26, color: AppColors.green),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Progres ${report.childName} minggu ini: ${report.progressLabel}',
                      style: AppFonts.bodyBold(15),
                    ),
                    if (achievement != null) AppText(achievement, variant: AppTextVariant.caption),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TintBox extends StatelessWidget {
  const _TintBox({required this.tone, required this.children});

  final Tone tone;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border(bottom: BorderSide(color: tone.edge, width: 3)),
    ),
    child: Row(spacing: 10, children: children),
  );
}

class _NotesCard extends ConsumerWidget {
  const _NotesCard(this.report);

  final ReportDetail report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacher = report.summary.teacher;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 10,
            children: [
              Avatar(name: teacher, url: ref.watch(teacherAvatarProvider(teacher)), size: 40),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Catatan dari ${firstName(teacher)}',
                      style: AppFonts.headingSemiBold(16),
                    ),
                    const AppText(
                      'Observasi Mendalam & Refleksi Perkembangan Sesi',
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final note in report.notes)
            Text.rich(TextSpan(style: AppFonts.body(15, height: 24), children: _spans(note))),
        ],
      ),
    );
  }

  static List<InlineSpan> _spans(String note) {
    final spans = <InlineSpan>[];
    note.splitMapJoin(
      _bold,
      onMatch: (match) {
        spans.add(
          TextSpan(
            text: match[1],
            style: AppFonts.bodyBold(15, height: 24, color: AppColors.primary),
          ),
        );
        return '';
      },
      onNonMatch: (text) {
        spans.add(TextSpan(text: text));
        return '';
      },
    );
    return spans;
  }
}

class _IconTitle extends StatelessWidget {
  const _IconTitle({required this.icon, required this.tone, required this.title, this.trailing});

  final IconData icon;
  final Tone tone;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      CircleAvatar(
        radius: 14,
        backgroundColor: tone.solid,
        child: Icon(icon, size: 15, color: Colors.white),
      ),
      Expanded(child: AppText(title, style: AppFonts.headingSemiBold(16))),
      ?trailing,
    ],
  );
}

class _PointsCard extends StatelessWidget {
  const _PointsCard({
    required this.tone,
    required this.icon,
    required this.title,
    required this.bullet,
    required this.points,
    required this.footer,
  });

  final Tone tone;
  final IconData icon;
  final String title;

  /// Ikon kecil di depan tiap poin.
  final IconData bullet;
  final List<String> points;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    tone,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        _IconTitle(icon: icon, tone: tone, title: title),
        if (points.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final point in points)
                // kalimatnya bisa panjang, jadi boleh turun baris (Pill memotongnya)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      Icon(bullet, size: 12, color: tone.foreground),
                      Flexible(
                        child: AppText(
                          point,
                          style: AppFonts.bodyBold(12, height: 16, color: tone.foreground),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ?footer,
      ],
    ),
  );
}

class _HomeTip extends StatelessWidget {
  const _HomeTip(this.tip);

  final String tip;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: Row(
      spacing: 8,
      children: [
        const Icon(Feather.zap, size: 14, color: AppColors.yellowDark),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Tips di rumah: ',
              style: AppFonts.bodyBold(13, height: 18, color: AppColors.red),
              children: [TextSpan(text: tip, style: AppFonts.body(13, height: 18))],
            ),
          ),
        ),
      ],
    ),
  );
}

class _AspectCard extends StatelessWidget {
  const _AspectCard(this.aspect);

  final AspectTrend aspect;

  @override
  Widget build(BuildContext context) {
    final tone = aspect.tone;
    return ClayCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: tone.background,
            child: Icon(
              _aspectIcons[aspect.label] ?? Mci.starCircleOutline,
              size: 22,
              color: tone.foreground,
            ),
          ),
          Expanded(
            // label tren turun ke bawah kalau tidak muat di samping
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    AppText(aspect.label, style: AppFonts.bodyBold(15)),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Stars(aspect.value, size: 14),
                        AppText(
                          '${aspect.value.toStringAsFixed(1)} / 5',
                          variant: AppTextVariant.caption,
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  spacing: 2,
                  children: [
                    Pill(
                      aspect.trend,
                      tone: tone,
                      icon: switch (tone) {
                        Tone.green => Feather.trendingUp,
                        Tone.red => Feather.alertCircle,
                        _ => Feather.minus,
                      },
                    ),
                    if (aspect.delta.isNotEmpty)
                      AppText(aspect.delta, style: AppFonts.body(11, color: tone.foreground)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GrowthCard extends ConsumerWidget {
  const _GrowthCard({required this.report, required this.child});

  final ReportDetail report;
  final Child? child;

  static const _points = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final delta = report.growthDelta;
    final child = this.child;
    // skor beberapa sesi terakhir sampai laporan ini
    final history = child == null
        ? const <SessionReport>[]
        : ref.watch(childReportsProvider(child.id)).value ?? const [];
    final scores = history
        .where((other) => !other.date.isAfter(report.summary.date))
        .take(_points)
        .map((other) => other.average)
        .toList()
        .reversed
        .toList();
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          _IconTitle(
            icon: Feather.activity,
            tone: Tone.green,
            title: 'Grafik Pertumbuhan',
            trailing: delta.isEmpty
                ? null
                : Pill(delta, tone: delta.startsWith('-') ? Tone.red : Tone.green),
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: 'Skor ${report.growthScore.toStringAsFixed(1)} ',
                        style: AppFonts.heading(22, color: AppColors.green),
                        children: [
                          TextSpan(
                            text: '/ 5.0',
                            style: AppFonts.body(13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const AppText(
                      'Rata-rata perkembangan holistik',
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
              if (scores.length > 1)
                Semantics(
                  label:
                      'Skor ${scores.length} sesi terakhir: '
                      '${scores.map((score) => score.toStringAsFixed(1)).join(', ')}',
                  child: CustomPaint(size: const Size(100, 38), painter: _Sparkline(scores)),
                ),
            ],
          ),
          if (child != null && ref.watch(sessionProvider)?.role == UserRole.parent)
            ArrowLink(
              'Lihat Growth Timeline Lengkap',
              size: 14,
              onTap: () => context.push('/growth-timeline?anak=${child.id}'),
            ),
        ],
      ),
    );
  }
}

class _Sparkline extends CustomPainter {
  const _Sparkline(this.scores);

  final List<double> scores;

  @override
  void paint(Canvas canvas, Size size) {
    final low = scores.reduce((a, b) => a < b ? a : b);
    final range = scores.reduce((a, b) => a > b ? a : b) - low;
    final area = (Offset.zero & size).deflate(4);
    final points = [
      for (final (i, score) in scores.indexed)
        Offset(
          area.left + area.width * i / (scores.length - 1),
          // semua sama → garis lurus di tengah
          area.bottom - area.height * (range == 0 ? 0.5 : (score - low) / range),
        ),
    ];
    final paint = Paint()
      ..color = AppColors.green
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas
      ..drawPath(Path()..addPolygon(points, false), paint)
      ..drawCircle(points.last, 4, Paint()..color = AppColors.green);
  }

  @override
  bool shouldRepaint(_Sparkline oldDelegate) => oldDelegate.scores != scores;
}

class _PhotosCard extends StatelessWidget {
  const _PhotosCard(this.photos);

  final List<ReportPhoto> photos;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _IconTitle(
            icon: Feather.camera,
            tone: Tone.blue,
            title: 'Dokumentasi Sesi',
            trailing: AppText('${photos.length} foto', variant: AppTextVariant.caption),
          ),
          EdgeScroll(
            gutter: 17,
            children: [
              for (final (i, photo) in photos.indexed)
                Tappable(
                  label: 'Lihat foto ${photo.caption}',
                  onTap: () => showImages(
                    context,
                    [for (final photo in photos) NetworkImage(photo.url)],
                    index: i,
                    captions: [for (final photo in photos) photo.caption],
                  ),
                  child: _Photo(photo, color: i.isOdd ? AppColors.yellowSoft : AppColors.blueMid),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.photo, {required this.color});

  final ReportPhoto photo;

  /// Terlihat selama fotonya dimuat.
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: Container(
      width: 220,
      height: 150,
      color: color,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            photo.url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const Icon(Feather.image, size: 28, color: AppColors.textSecondary),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: const Color(0x8C22324A),
              child: AppText(
                photo.caption,
                maxLines: 2,
                style: AppFonts.bodyBold(13, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
