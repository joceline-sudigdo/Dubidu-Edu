import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/doobie_topics.dart';
import '../../services/doobie.dart';
import '../../services/doobie_topics.dart';
import '../../services/session.dart';
import '../../services/voice_recorder.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/chat_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/doobie_card.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/looping.dart';
import '../../widgets/tappable.dart';
import 'voice_bubble.dart';

/// Chat dengan Doobie: pilih topik, ketik pertanyaan, atau kirim voice note.
class DoobieScreen extends ConsumerStatefulWidget {
  const DoobieScreen({super.key, this.request});

  /// Pertanyaan dari kartu Doobie di beranda, langsung dijalankan sekali.
  final DoobieRequest? request;

  @override
  ConsumerState<DoobieScreen> createState() => _DoobieScreenState();
}

class _DoobieScreenState extends ConsumerState<DoobieScreen> {
  static const _shortestVoice = Duration(milliseconds: 600);

  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _recorded = clock.stopwatch();
  Timer? _ticker;
  bool _recording = false;

  DoobieNotifier get _doobie => ref.read(doobieProvider.notifier);

  List<DoobieTopic> get _topics =>
      ref.read(doobieTopicsProvider).value ?? bundledTopics(ref.read(sessionProvider)?.role);

  @override
  void initState() {
    super.initState();
    if (widget.request case final request?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run(request));
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    // layar ditutup saat merekam: perekamnya ikut dilepas dan rekamannya tidak dikirim
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(DoobieRequest request) async {
    if (!mounted) return;
    final topic = _topics.where((topic) => topic.id == request.topicId).firstOrNull;
    if (topic != null) {
      await _doobie.askTopic(topic);
    } else if (request.question case final question?) {
      await _doobie.ask(question);
    } else if (request.voice) {
      // tunggu layar selesai terbuka dulu baru minta izin mikrofon
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (mounted) await _startRecording();
    }
  }

  void _toLatest() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _send() {
    final text = _text.text;
    _text.clear();
    _toLatest();
    _doobie.ask(text);
  }

  Future<void> _startRecording() async {
    if (_recording) return;
    setState(() => _recording = true);
    try {
      final allowed = await ref.read(voiceRecorderProvider).start();
      if (!mounted) return;
      if (allowed) {
        _recorded
          ..reset()
          ..start();
        _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => setState(() {}));
        return;
      }
      setState(() => _recording = false);
      await showAlert(
        context,
        'Izin mikrofon dibutuhkan',
        'Aktifkan izin mikrofon untuk Dubidu di pengaturan, lalu coba lagi.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _recording = false);
      await showAlert(
        context,
        'Gagal merekam',
        'Mikrofon belum bisa dipakai atau sedang dipakai aplikasi lain. Coba lagi ya.',
      );
    }
  }

  Future<void> _stopRecording({required bool send}) async {
    if (!_recorded.isRunning) return; // izinnya masih ditanyakan
    _recorded.stop();
    _ticker?.cancel();
    final length = _recorded.elapsed;
    final recorder = ref.read(voiceRecorderProvider);
    final keep = send && length >= _shortestVoice;
    String? path;
    try {
      keep ? path = await recorder.stop() : await recorder.cancel();
    } catch (_) {
      // rekaman mungkin sudah berhenti sendiri
    }
    if (!mounted) return;
    setState(() => _recording = false);
    if (path != null) {
      _toLatest();
      await _doobie.sendVoice(path, length);
    } else if (keep) {
      await showAlert(context, 'Gagal merekam', 'Rekamannya belum tersimpan. Coba lagi ya.');
    } else if (send) {
      await showAlert(context, 'Voice note terlalu pendek', 'Rekam sedikit lebih lama ya.');
    }
  }

  Future<void> _clear() async {
    final yes = await showConfirm(
      context,
      'Hapus percakapan?',
      'Semua pesan di layar ini akan dihapus.',
      confirm: 'Hapus',
      destructive: true,
    );
    if (yes) _doobie.clear();
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(doobieProvider);
    final role = ref.watch(sessionProvider.select((session) => session?.role));
    ref
      ..watch(doobieTopicsProvider)
      ..watch(voiceRecorderProvider); // hidup selama layar ini terbuka
    return ChatLayout(
      controller: _scroll,
      header: ChatHeader(
        name: 'Doobie',
        avatar: ExcludeSemantics(
          child: CircleAvatar(
            radius: 21,
            backgroundColor: AppColors.primarySoft,
            backgroundImage: AssetImage(
              'assets/images/mascot/${role == UserRole.teacher ? 'bear-boy' : 'bear-girl'}.png',
            ),
          ),
        ),
        status: Row(
          spacing: 4,
          children: [
            const CircleAvatar(radius: 4, backgroundColor: AppColors.green),
            Expanded(
              child: AppText(
                chat.typing ? 'Sedang mengetik...' : 'Asisten Dubidu',
                maxLines: 1,
                variant: AppTextVariant.caption,
              ),
            ),
          ],
        ),
        action: CircleIconButton(
          icon: Feather.trash2,
          label: 'Hapus percakapan',
          background: AppColors.surface,
          onTap: _clear,
        ),
      ),
      messages: [
        const _Intro(),
        for (final (i, message) in chat.messages.indexed)
          _Appear(
            key: ValueKey(i),
            child: switch (message) {
              DoobieText(:final text, :final mine) => MessageAlign(
                mine: mine,
                child: ChatBubble.text(text, mine: mine),
              ),
              DoobieVoice() => MessageAlign(mine: true, child: VoiceBubble(message)),
            },
          ),
        if (chat.typing) const MessageAlign(mine: false, child: _TypingBubble()),
      ],
      composer: _buildComposer(typing: chat.typing),
    );
  }

  Widget _buildComposer({required bool typing}) {
    return Column(
      children: [
        // topik selalu tersedia di atas kolom tulis
        SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              spacing: 8,
              children: [
                for (final topic in _topics)
                  _TopicButton(
                    topic.label,
                    onTap: typing || _recording
                        ? null
                        : () {
                            _toLatest();
                            _doobie.askTopic(topic);
                          },
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: _recording ? _buildRecording() : _buildInput(typing: typing),
        ),
      ],
    );
  }

  Widget _buildInput({required bool typing}) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: ChatInput(controller: _text, hint: 'Tanya pada Doobie...'),
      ),
      ListenableBuilder(
        listenable: _text,
        builder: (context, _) => _text.text.trim().isEmpty
            ? ChatActionButton(
                icon: Feather.mic,
                label: 'Rekam voice note',
                onTap: typing ? null : _startRecording,
              )
            : ChatActionButton(icon: Feather.send, label: 'Kirim', onTap: typing ? null : _send),
      ),
    ],
  );

  Widget _buildRecording() => Row(
    spacing: 10,
    children: [
      Tappable(
        label: 'Batalkan rekaman',
        onTap: () => _stopRecording(send: false),
        child: const CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.redSoft,
          child: Icon(Feather.trash2, size: 20, color: AppColors.red),
        ),
      ),
      Expanded(
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            spacing: 8,
            children: [
              Looping(
                duration: const Duration(milliseconds: 600),
                reverse: true,
                builder: (context, t, child) => Opacity(opacity: 1 - t * 0.7, child: child),
                child: const CircleAvatar(radius: 5, backgroundColor: AppColors.red),
              ),
              AppText(formatDuration(_recorded.elapsed), style: AppFonts.bodyBold(15)),
              const Expanded(
                child: AppText(
                  'Merekam voice note...',
                  maxLines: 1,
                  variant: AppTextVariant.caption,
                ),
              ),
            ],
          ),
        ),
      ),
      ChatActionButton(
        icon: Feather.send,
        label: 'Kirim voice note',
        onTap: () => _stopRecording(send: true),
      ),
    ],
  );
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
    child: Column(
      spacing: 4,
      children: [
        ExcludeSemantics(child: Image.asset('assets/images/mascot/wait.png', height: 100)),
        AppText(
          'Halo, aku Doobie! 🐻',
          textAlign: TextAlign.center,
          style: AppFonts.heading(17, height: 24),
        ),
        const AppText(
          'Pilih topik di bawah, ketik pertanyaan, atau kirim voice note. Doobie siap bantu!',
          textAlign: TextAlign.center,
          variant: AppTextVariant.caption,
        ),
      ],
    ),
  );
}

class _TopicButton extends StatelessWidget {
  const _TopicButton(this.label, {required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.5 : 1,
    child: Tappable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: AppText(label, style: AppFonts.bodyBold(13, color: AppColors.primary)),
      ),
    ),
  );
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Doobie sedang mengetik',
    child: ChatBubble(
      mine: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Looping(
        duration: const Duration(milliseconds: 900),
        builder: (context, t, _) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            for (var i = 0; i < 3; i++)
              Transform.translate(
                offset: Offset(0, -4 * _hop(t - i * 0.17)),
                child: const CircleAvatar(radius: 4, backgroundColor: AppColors.textMuted),
              ),
          ],
        ),
      ),
    ),
  );

  /// Naik lalu turun sepanjang 55% putaran, selebihnya diam.
  static double _hop(double t) {
    final position = t / 0.55;
    if (position <= 0 || position >= 1) return 0;
    return 1 - (position * 2 - 1).abs();
  }
}

/// Pesan baru muncul dengan memudar dan naik sedikit.
class _Appear extends StatelessWidget {
  const _Appear({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250),
    curve: Curves.easeOut,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
    ),
    child: child,
  );
}
