import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/tone.dart';
import '../services/doobie_topics.dart';
import '../services/session.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'clay_card.dart';
import 'edge_scroll.dart';
import 'pill.dart';
import 'tappable.dart';

/// Cara membuka chat Doobie: dengan pertanyaan yang sudah diketik, topik, atau rekaman suara.
/// Dikirim lewat `extra`, bukan alamat, supaya pertanyaan tentang anak tidak tersimpan di riwayat
/// browser.
typedef DoobieRequest = ({String? question, String? topicId, bool voice});

class DoobieCard extends ConsumerStatefulWidget {
  const DoobieCard({super.key, required this.message});

  final String message;

  @override
  ConsumerState<DoobieCard> createState() => _DoobieCardState();
}

class _DoobieCardState extends ConsumerState<DoobieCard> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _open({String? question, String? topicId, bool voice = false}) {
    final DoobieRequest request = (question: question, topicId: topicId, voice: voice);
    context.push('/doobie', extra: request);
  }

  void _ask() {
    final question = _text.text.trim();
    if (question.isEmpty) return;
    _open(question: question);
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final topics =
        ref.watch(doobieTopicsProvider).value ?? bundledTopics(ref.watch(sessionProvider)?.role);
    return ClayCard.tone(
      Tone.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          AppText('Apa yang bisa Doobie bantu hari ini?', style: AppFonts.heading(17, height: 24)),
          Row(
            children: [
              // gambarnya punya ruang kosong di kiri-kanan, jadi dibiarkan melewati kotaknya
              const SizedBox(
                width: 122,
                height: 120,
                child: OverflowBox(
                  maxWidth: 150,
                  alignment: Alignment(0.3, 0),
                  child: Image(image: AssetImage('assets/images/mascot/wait.png'), width: 150),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: AppText(
                    widget.message,
                    variant: AppTextVariant.caption,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.fromLTRB(18, 0, 6, 0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    onSubmitted: (_) => _ask(),
                    textInputAction: TextInputAction.send,
                    style: AppFonts.body(15),
                    decoration: InputDecoration.collapsed(
                      hintText: 'Yuk tanya pada Doobie!',
                      hintStyle: AppFonts.body(15, color: AppColors.placeholder),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder(
                  valueListenable: _text,
                  builder: (context, value, _) {
                    final typed = value.text.trim().isNotEmpty;
                    return Tappable(
                      label: typed ? 'Kirim pertanyaan' : 'Kirim voice note',
                      onTap: typed ? _ask : () => _open(voice: true),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          typed ? Feather.send : Feather.mic,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          EdgeScroll(
            spacing: 8,
            gutter: 17,
            children: [
              for (final topic in topics)
                Pill(
                  topic.label,
                  tone: Tone.blue,
                  large: true,
                  background: Colors.white,
                  onTap: () => _open(topicId: topic.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
