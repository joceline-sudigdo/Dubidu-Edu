import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/doobie_topics.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'parent_home.dart';
import 'session.dart';

/// Percakapan dengan Doobie, tersimpan selama aplikasi berjalan.
final doobieProvider = NotifierProvider<DoobieNotifier, DoobieChat>(DoobieNotifier.new);

typedef DoobieChat = ({List<DoobieMessage> messages, bool typing});

sealed class DoobieMessage {
  const DoobieMessage();
}

class DoobieText extends DoobieMessage {
  const DoobieText(this.text, {required this.mine});

  final String text;
  final bool mine;
}

/// Rekaman suara pengguna, tersimpan di perangkat ([path]) dan tidak dikirim ke server.
class DoobieVoice extends DoobieMessage {
  const DoobieVoice(this.path, this.duration);

  final String path;
  final Duration duration;
}

const _voiceReply = [
  'Doobie sudah dengar voice note kamu! 🎧',
  'Fitur jawaban suara masih disiapkan. Untuk sekarang, coba pilih salah satu topik di bawah '
      'supaya Doobie bisa bantu lebih tepat.',
];

const _failedReply = [
  'Maaf, pertanyaanmu belum bisa Doobie jawab sekarang. 🐻 Coba kirim lagi sebentar lagi ya.',
  'Sambil menunggu, kamu bisa pilih salah satu topik di bawah. Doobie siap bantu jelaskan.',
];

class DoobieNotifier extends Notifier<DoobieChat> {
  static const _thinking = Duration(milliseconds: 900);
  static const _nextBubble = Duration(milliseconds: 1100);

  static const DoobieChat _empty = (messages: [], typing: false);

  // naik setiap percakapan dikosongkan, supaya jawaban yang tertunda tidak muncul lagi
  int _round = 0;

  @override
  DoobieChat build() {
    ref.watch(sessionProvider.select((session) => session?.id));
    _round++;
    return _empty;
  }

  /// Topik siap pakai dijawab langsung tanpa server.
  Future<void> askTopic(DoobieTopic topic) async {
    if (state.typing) return;
    _push(DoobieText(topic.question, mine: true));
    await _reply(topic.answer);
  }

  Future<void> ask(String text) async {
    if (state.typing || text.trim().isEmpty) return;
    final round = _round;
    _push(DoobieText(text.trim(), mine: true));
    state = (messages: state.messages, typing: true);
    List<String> answer;
    try {
      final childId = ref.read(sessionProvider)?.role == UserRole.parent
          ? ref.read(parentHomeProvider).value?.children.firstOrNull?.id
          : null;
      final data = await ref.read(apiProvider).post('/doobie/chat', {
        'message': text.trim(),
        'childId': ?childId,
      });
      answer = [
        // satu paragraf = satu gelembung chat
        for (final part in (data['reply'] as String).split(RegExp(r'\n\s*\n')))
          if (part.trim().isNotEmpty) part.trim(),
      ];
    } on ApiException {
      answer = _failedReply;
    }
    if (ref.mounted && round == _round) await _reply(answer);
  }

  Future<void> sendVoice(String path, Duration duration) async {
    if (state.typing) return;
    _push(DoobieVoice(path, duration));
    await _reply(_voiceReply);
  }

  void clear() {
    _round++;
    state = _empty;
  }

  void _push(DoobieMessage message) =>
      state = (messages: [...state.messages, message], typing: state.typing);

  /// Doobie "mengetik" dulu, lalu menjawab satu per satu.
  Future<void> _reply(List<String> parts) async {
    final round = _round;
    state = (messages: state.messages, typing: true);
    for (final (i, part) in parts.indexed) {
      await Future<void>.delayed(i == 0 ? _thinking : _nextBubble);
      if (!ref.mounted || round != _round) return;
      _push(DoobieText(part, mine: false));
    }
    state = (messages: state.messages, typing: false);
  }
}
