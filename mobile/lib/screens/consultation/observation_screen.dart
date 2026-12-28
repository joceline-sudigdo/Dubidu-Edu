import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/recommendations.dart';
import '../../models/chat.dart';
import '../../models/consultation.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/chat.dart';
import '../../services/consultations.dart';
import '../../services/parent_home.dart';
import '../../services/pdf.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/arrow_link.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

typedef _Kind = ({IconData icon, Tone tone, String label, String? action, String? path});

extension on RecommendationKind {
  /// Ikon, warna, dan tautan lanjutan tiap jenis saran.
  _Kind get info => switch (this) {
    RecommendationKind.rumah => (
      icon: Mci.homeHeart,
      tone: Tone.green,
      label: 'Di rumah',
      action: null,
      path: null,
    ),
    RecommendationKind.sekolah => (
      icon: Mci.schoolOutline,
      tone: Tone.blue,
      label: 'Di sekolah',
      action: null,
      path: null,
    ),
    RecommendationKind.teacher => (
      icon: Mci.accountHeartOutline,
      tone: Tone.blue,
      label: 'Shadow teacher',
      action: 'Cari shadow teacher',
      path: '/cari-teacher',
    ),
    RecommendationKind.terapi => (
      icon: Mci.handHeartOutline,
      tone: Tone.red,
      label: 'Terapi',
      action: 'Jadwalkan konsultasi',
      path: '/konsultasi',
    ),
    RecommendationKind.asesmen => (
      icon: Mci.clipboardSearchOutline,
      tone: Tone.yellow,
      label: 'Asesmen',
      action: 'Jadwalkan asesmen',
      path: '/konsultasi',
    ),
  };
}

/// Laporan observasi dari satu sesi konsultasi.
class ObservationScreen extends ConsumerStatefulWidget {
  const ObservationScreen({super.key, required this.id});

  /// Id konsultasinya.
  final String id;

  @override
  ConsumerState<ObservationScreen> createState() => _ObservationScreenState();
}

class _ObservationScreenState extends ConsumerState<ObservationScreen> {
  bool _exporting = false;
  bool _sharing = false;

  Future<void> _export(Observation report) async {
    setState(() => _exporting = true);
    try {
      final title = ['Laporan Observasi', ?report.child].join(' ');
      final bytes = await buildPdf(
        title,
        '${report.psychologist} · ${report.date} · ${report.type.label}',
        [
          if (report.complaint case final complaint?)
            pdfSection('Keluhan awal', paragraphs: [complaint]),
          pdfSection('Ringkasan psikolog', paragraphs: [report.summary]),
          if (report.recommendations.isNotEmpty)
            pdfSection(
              'Rekomendasi',
              bullets: [
                for (final item in report.recommendations)
                  item.detail.isEmpty ? item.title : '${item.title}: ${item.detail}',
              ],
            ),
          if (report.nextStep case final next?)
            pdfSection('Langkah selanjutnya', paragraphs: [next]),
        ],
      );
      await ref.read(pdfSaverProvider).save(bytes, pdfFilename(title, DateTime.now()));
    } on Object {
      if (mounted) {
        await showAlert(context, 'Gagal membuat PDF', 'Coba lagi beberapa saat lagi.');
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// Kirim ringkasannya lewat chat supaya strategi di sekolah dan di rumah sama.
  Future<void> _share(Observation report, List<ChatThread> teachers) async {
    final teacher = await showOptions(
      context,
      title: 'Bagikan ke shadow teacher',
      options: [
        for (final thread in teachers)
          SheetOption(
            value: thread,
            label: withoutTitle(thread.name),
            sublabel: thread.child == null ? null : 'Pendamping ${thread.child}',
            icon: Feather.send,
          ),
      ],
    );
    if (teacher == null || !mounted) return;
    setState(() => _sharing = true);
    final forChild = report.child == null ? '' : ' untuk ${report.child}';
    final text = [
      'Kak, ini ringkasan hasil observasi psikolog$forChild (${report.date}):\n${report.summary}',
      if (report.recommendations.isNotEmpty)
        'Rekomendasi: ${report.recommendations.map((item) => item.title).join(', ')}.',
    ].join('\n\n');
    try {
      await ref.read(chatThreadsProvider.notifier).sendText(teacher.id, text);
      if (!mounted) return;
      final open = await showConfirm(
        context,
        'Laporan terkirim',
        'Ringkasan laporan sudah dikirim ke ${withoutTitle(teacher.name)}.',
        confirm: 'Buka chat',
        cancel: 'Tutup',
        kind: AlertKind.success,
      );
      if (open && mounted) await context.push('/chat/${teacher.id}');
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Laporan belum terkirim', errorMessage(error));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Laporan Observasi');
    final provider = observationProvider(widget.id);
    ref.listen(provider, (_, next) {
      if (next.hasValue) ref.read(readObservationsProvider.notifier).markRead(widget.id);
    });
    final async = ref.watch(provider);
    final report = async.value;
    if (report == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(provider),
          ),
        ],
      );
    }

    final threads = ref.watch(chatThreadsProvider).value ?? const <ChatThread>[];
    final teachers = [
      for (final thread in threads)
        if (!thread.withPsychologist && thread.role.toLowerCase().contains('teacher')) thread,
    ];
    final chat = threads
        .where((thread) => thread.withPsychologist && thread.name == report.psychologist)
        .firstOrNull;
    return AppScreen(
      header: header,
      footer: Row(
        spacing: 12,
        children: [
          Expanded(
            child: SoftButton(
              title: _exporting ? 'Menyiapkan…' : 'Unduh PDF',
              icon: Feather.download,
              color: AppColors.primary,
              height: 56,
              onTap: _exporting ? null : () => _export(report),
            ),
          ),
          Expanded(
            child: PrimaryButton(
              title: _sharing ? 'Mengirim…' : 'Bagikan ke Teacher',
              leading: const Icon(Feather.send, size: 18, color: Colors.white),
              onPressed: teachers.isEmpty || _sharing ? null : () => _share(report, teachers),
            ),
          ),
        ],
      ),
      children: [
        _Hero(report, chatId: chat?.id),
        ClayCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              AppText('Ringkasan psikolog', style: AppFonts.heading(16, height: 22)),
              Container(
                padding: const EdgeInsets.only(left: 12),
                decoration: const BoxDecoration(
                  border: Border(left: BorderSide(color: AppColors.primary, width: 3)),
                ),
                child: AppText('“${report.summary}”', style: AppFonts.body(15, height: 23)),
              ),
            ],
          ),
        ),
        if (report.complaint case final complaint?)
          _NoteCard(
            tone: Tone.gray,
            icon: Feather.messageSquare,
            title: 'Keluhan yang kamu sampaikan',
            text: complaint,
          ),
        if (report.recommendations.isNotEmpty) const SectionHeader('Rekomendasi'),
        for (final recommendation in report.recommendations) _RecommendationCard(recommendation),
        if (report.nextStep case final next?)
          _NoteCard(
            tone: Tone.yellow,
            icon: Mci.calendarArrowRight,
            title: 'Langkah selanjutnya',
            text: next,
          ),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Feather.lock, size: 14, color: AppColors.textSecondary),
            ),
            Expanded(
              child: AppText(
                'Laporan ini hanya bisa dilihat oleh kamu dan psikolognya. Shadow teacher baru '
                'menerimanya kalau kamu bagikan.',
                variant: AppTextVariant.caption,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero(this.report, {required this.chatId});

  final Observation report;

  /// `null` = belum ada percakapan dengan psikolognya.
  final String? chatId;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    Tone.blue,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          spacing: 12,
          children: [
            Avatar(
              name: report.psychologist,
              url: report.avatarUrl,
              size: 56,
              ring: Colors.white,
              viewable: true,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    withoutTitle(report.psychologist),
                    style: AppFonts.heading(18, height: 24),
                  ),
                  AppText(
                    report.psychologistTitle,
                    variant: AppTextVariant.caption,
                    color: AppColors.text,
                  ),
                ],
              ),
            ),
            if (chatId != null)
              Tappable(
                label: 'Chat psikolog',
                onTap: () => context.push('/chat/$chatId'),
                child: Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppShadow.soft,
                  ),
                  child: const ChatIcon(color: AppColors.primary),
                ),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (report.child case final child?) _Meta(Mci.accountChildOutline, child),
            _Meta(Mci.calendarBlankOutline, report.date),
            _Meta(Mci.clockOutline, '${report.time} · ${report.minutes} menit'),
            _Meta(Mci.videoOutline, report.type.label),
          ],
        ),
      ],
    ),
  );
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xBFFFFFFF),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        Icon(icon, size: 15, color: AppColors.primaryDark),
        Flexible(
          child: AppText(text, style: AppFonts.bodyBold(12, color: AppColors.primaryDark)),
        ),
      ],
    ),
  );
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.tone,
    required this.icon,
    required this.title,
    required this.text,
  });

  final Tone tone;
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    tone,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Icon(icon, size: 20, color: tone.foreground),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              AppText(title, style: AppFonts.bodyBold(14)),
              AppText(text, variant: AppTextVariant.caption, color: AppColors.text),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard(this.recommendation);

  final Recommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final (:icon, :tone, :label, :action, :path) = recommendation.kind.info;
    return ClayCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: tone.background,
            child: Icon(icon, size: 22, color: tone.foreground),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  label.toUpperCase(),
                  style: AppFonts.bodyBold(11, color: tone.foreground).copyWith(letterSpacing: 0.5),
                ),
                AppText(recommendation.title, style: AppFonts.bodyBold(15)),
                if (recommendation.detail.isNotEmpty)
                  AppText(recommendation.detail, variant: AppTextVariant.caption),
                if (action != null && path != null)
                  ArrowLink(action, size: 14, onTap: () => context.push(path)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
