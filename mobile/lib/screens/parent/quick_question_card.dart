import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/parent_home.dart';
import '../../services/api_errors.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/primary_button.dart';

/// Pertanyaan ya/tidak dari teacher.
class QuickQuestionCard extends ConsumerStatefulWidget {
  const QuickQuestionCard({super.key, required this.question});

  final QuickQuestion question;

  @override
  ConsumerState<QuickQuestionCard> createState() => _QuickQuestionCardState();
}

class _QuickQuestionCardState extends ConsumerState<QuickQuestionCard> {
  static const _yes = 'Ya, boleh!';
  static const _no = 'Tidak hari ini';

  String? _answer;
  Timer? _close;

  @override
  void dispose() {
    _close?.cancel();
    super.dispose();
  }

  Future<void> _send(String answer) async {
    final notifier = ref.read(parentHomeProvider.notifier);
    setState(() => _answer = answer);
    try {
      await notifier.answerQuestion(widget.question, yes: answer == _yes);
      if (!mounted) return;
      // "Jawaban terkirim" dibaca sebentar sebelum kartunya berganti
      _close = Timer(const Duration(milliseconds: 1200), notifier.clearQuestion);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _answer = null);
      await showAlert(context, 'Jawaban belum terkirim', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Respon cepat'),
        const SizedBox(height: 16),
        ClayCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Row(
                spacing: 12,
                children: [
                  Avatar(name: question.from, url: question.avatarUrl, size: 40),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText('${question.from}, bertanya', variant: AppTextVariant.caption),
                        AppText(question.text, style: AppFonts.bodyBold(15, height: 21)),
                      ],
                    ),
                  ),
                ],
              ),
              if (_answer case final answer?)
                Row(
                  spacing: 6,
                  children: [
                    const Icon(Feather.checkCircle, size: 16, color: AppColors.green),
                    Expanded(
                      child: AppText(
                        'Jawaban terkirim: $answer',
                        variant: AppTextVariant.caption,
                        color: AppColors.green,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: PrimaryButton(title: _yes, height: 46, onPressed: () => _send(_yes)),
                    ),
                    Expanded(
                      child: SoftButton(
                        title: _no,
                        height: 46,
                        color: AppColors.text,
                        onTap: () => _send(_no),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Row(
            spacing: 6,
            children: [
              Icon(Feather.info, size: 13, color: AppColors.textSecondary),
              Expanded(
                child: AppText(
                  'Check-in harian (klaim ikan) muncul setelah respon cepat ini kamu jawab.',
                  variant: AppTextVariant.caption,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
