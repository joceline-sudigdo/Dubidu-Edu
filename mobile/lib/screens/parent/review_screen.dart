import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/engagements.dart';
import '../../services/matching.dart';
import '../../services/parent_home.dart';
import '../../services/reports.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/fish_celebration.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stars.dart';

const _ratingLabels = [
  'Ketuk bintang untuk menilai',
  'Kurang',
  'Cukup',
  'Baik',
  'Sangat baik',
  'Luar biasa!',
];

const _praises = [
  'Sabar',
  'Komunikatif',
  'Tepat waktu',
  'Laporan detail',
  'Kreatif',
  'Anak nyaman',
];

/// Ulasan orang tua untuk shadow teacher.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, this.reportId});

  /// Yang diulas adalah teacher di laporan ini. Tanpa laporan: teacher dari kontrak terbaru.
  final String? reportId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  static const _maxLength = 500;

  final _text = TextEditingController();
  final _selected = <String>{};
  int _rating = 0;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(Engagement engagement) async {
    final actions = ref.read(engagementActionsProvider);
    // layar ini ditutup dulu, ucapan terima kasihnya tampil di halaman sebelumnya
    final root = Navigator.of(context, rootNavigator: true).context;
    final praises = _praises.where(_selected.contains).join(', ');
    setState(() => _sending = true);
    final int? reward;
    try {
      await actions.review(
        engagement.teacherId,
        rating: _rating,
        comment: [if (praises.isNotEmpty) '$praises.', _text.text.trim()].join(' ').trim(),
      );
      reward = await actions.claimReviewReward();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      await showAlert(context, 'Ulasan belum terkirim', errorMessage(error));
      return;
    }
    if (!mounted) return;
    ref.invalidate(teacherProfileProvider(engagement.teacherId));
    if (reward != null) ref.invalidate(parentHomeProvider);
    context.pop();
    if (!root.mounted) return;
    if (reward != null) {
      await showFishCelebration(root, reward, 'Terima kasih atas ulasannya!');
    } else {
      await showAlert(
        root,
        'Ulasan terkirim',
        'Ulasanmu membantu ${withoutTitle(engagement.teacherName)} dan orang tua lain.',
        kind: AlertKind.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Beri Ulasan');
    final reportId = widget.reportId;
    final report = reportId == null ? null : ref.watch(reportProvider(reportId));
    final engagements = ref.watch(engagementsProvider);
    final rows = engagements.value;
    if (rows == null || (report != null && report.value == null)) {
      final failed = [
        engagements,
        ?report,
      ].where((value) => !value.isLoading && value.hasError).firstOrNull;
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: failed?.error,
            onRetry: () {
              ref.invalidate(engagementsProvider);
              if (reportId != null) ref.invalidate(reportProvider(reportId));
            },
          ),
        ],
      );
    }

    final teacher = report?.value?.summary.teacher;
    final engagement = rows
        .where((engagement) => teacher == null || engagement.teacherName == teacher)
        .firstOrNull;
    if (engagement == null) {
      return const AppScreen(
        header: header,
        children: [
          EmptyState(
            title: 'Belum bisa memberi ulasan',
            subtitle: 'Ulasan bisa diberikan untuk teacher yang mendampingi anakmu.',
          ),
        ],
      );
    }

    final name = withoutTitle(engagement.teacherName);
    return AppScreen(
      header: header,
      footer: PrimaryButton(
        title: _sending ? 'Mengirim...' : 'Kirim Ulasan',
        icon: Feather.send,
        onPressed: _rating == 0 || _sending ? null : () => _send(engagement),
      ),
      children: [
        ClayCard.tone(
          Tone.blue,
          child: Column(
            spacing: 4,
            children: [
              Avatar(
                name: engagement.teacherName,
                url: engagement.teacherAvatarUrl,
                size: 72,
                ring: Colors.white,
              ),
              AppText(name, textAlign: TextAlign.center, style: AppFonts.heading(20, height: 28)),
              AppText(
                'Bagaimana pendampingan $name sejauh ini?',
                variant: AppTextVariant.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              StarInput(value: _rating, onChanged: (rating) => setState(() => _rating = rating)),
              AppText(
                _ratingLabels[_rating],
                style: AppFonts.bodyBold(14, color: AppColors.primaryDark),
              ),
            ],
          ),
        ),
        const SectionHeader('Apa yang paling berkesan?'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final praise in _praises)
              if (_selected.contains(praise))
                Pill(
                  praise,
                  tone: Tone.blue,
                  large: true,
                  solid: true,
                  icon: Feather.check,
                  onTap: () => setState(() => _selected.remove(praise)),
                )
              else
                Pill(
                  praise,
                  tone: Tone.blue,
                  large: true,
                  background: Colors.white,
                  onTap: () => setState(() => _selected.add(praise)),
                ),
          ],
        ),
        const SectionHeader('Ceritakan pengalamanmu'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: TextField(
            controller: _text,
            minLines: 5,
            maxLines: 10,
            maxLength: _maxLength,
            textCapitalization: TextCapitalization.sentences,
            style: AppFonts.body(15, height: 22),
            decoration: InputDecoration(
              border: InputBorder.none,
              isCollapsed: true,
              counterText: '',
              hintText: 'Contoh: $name sabar sekali, anak jadi lebih fokus di kelas...',
              hintMaxLines: 3,
              hintStyle: AppFonts.body(15, height: 22, color: AppColors.placeholder),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, value, _) => AppText(
            '${value.text.characters.length}/$_maxLength',
            variant: AppTextVariant.caption,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
