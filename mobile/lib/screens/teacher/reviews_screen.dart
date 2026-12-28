import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/teacher.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/chat.dart';
import '../../services/engagements.dart';
import '../../services/my_teacher.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/review_card.dart';
import '../../widgets/stars.dart';

/// Ulasan yang diterima shadow teacher. Balasannya dikirim lewat chat.
class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  Future<void> _reply(BuildContext context, WidgetRef ref, String name, String chatId) async {
    final text = await showPrompt(
      context,
      title: 'Balas $name',
      message: 'Balasanmu dikirim lewat chat, tidak tampil di profil.',
      label: 'Balasan',
      placeholder: 'Contoh: terima kasih atas ulasannya, senang bisa mendampingi si kecil.',
      submit: 'Kirim',
      multiline: true,
      maxLength: 500,
      validate: (value) => value.isEmpty ? 'Tulis balasannya dulu.' : null,
    );
    if (text == null || !context.mounted) return;
    try {
      await ref.read(chatThreadsProvider.notifier).sendText(chatId, text);
      if (context.mounted) {
        await showAlert(
          context,
          'Balasan terkirim',
          'Balasanmu sudah masuk ke chat $name.',
          kind: AlertKind.success,
        );
      }
    } on Exception catch (error) {
      if (context.mounted) await showAlert(context, 'Balasan belum terkirim', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const header = ScreenHeader(title: 'Ulasan');
    final async = ref.watch(myTeacherProvider);
    final me = async.value;
    if (me == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(myTeacherProvider),
          ),
        ],
      );
    }
    if (me.reviews.isEmpty) {
      return const AppScreen(
        header: header,
        children: [
          EmptyState(
            title: 'Belum ada ulasan',
            subtitle: 'Ulasan dari orang tua anak yang kamu dampingi akan muncul di sini.',
          ),
        ],
      );
    }

    final engagements = ref.watch(engagementsProvider).value ?? const <Engagement>[];
    String? chatWith(TeacherReview review) =>
        engagements.where((engagement) => engagement.parentName == review.name).firstOrNull?.chatId;
    return AppScreen(
      header: header,
      children: [
        ClayCard.tone(
          Tone.yellow,
          child: Row(
            spacing: 16,
            children: [
              AppText(me.ratingText, style: AppFonts.heading(36, height: 44)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Stars(me.rating, size: 18),
                    AppText('Dari ${me.reviewCount} ulasan orang tua'),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final review in me.reviews)
          ReviewCard(
            review,
            footer: switch (chatWith(review)) {
              final chatId? => Align(
                alignment: Alignment.centerLeft,
                child: Pill(
                  'Balas lewat chat',
                  tone: Tone.blue,
                  large: true,
                  icon: Feather.cornerUpLeft,
                  onTap: () => _reply(context, ref, review.name, chatId),
                ),
              ),
              null => null,
            },
          ),
        if (me.reviewCount > me.reviews.length)
          AppText(
            'Menampilkan ${me.reviews.length} ulasan terbaru.',
            variant: AppTextVariant.caption,
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}
