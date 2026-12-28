import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/doobie.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/chat_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/tappable.dart';

/// "0:07"
String formatDuration(Duration duration) {
  final seconds = (duration.inMilliseconds / 1000).round();
  return '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';
}

/// Voice note yang bisa diputar; gelombangnya terisi mengikuti posisi putar.
class VoiceBubble extends StatefulWidget {
  const VoiceBubble(this.message, {super.key});

  final DoobieVoice message;

  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble> {
  static const _wave = <double>[
    6, 12, 18, 10, 22, 14, 8, 16, 20, //
    12, 7, 15, 19, 9, 13, 17, 8, 11,
  ];

  // dibuat saat pertama kali diputar
  AudioPlayer? _player;
  final List<StreamSubscription<void>> _subscriptions = [];
  Duration _position = Duration.zero;
  bool _playing = false;

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player?.pause();
        return;
      }
      if (_player case final player? when _position > Duration.zero) {
        await player.resume();
        return;
      }
      final path = widget.message.path;
      await (_player ??= _createPlayer()).play(kIsWeb ? UrlSource(path) : DeviceFileSource(path));
    } catch (_) {
      if (mounted) {
        await showAlert(context, 'Belum bisa diputar', 'Voice note ini tidak bisa dibuka lagi.');
      }
    }
  }

  AudioPlayer _createPlayer() {
    final player = AudioPlayer();
    _subscriptions
      ..add(
        player.onPlayerStateChanged.listen(
          (state) => setState(() => _playing = state == PlayerState.playing),
        ),
      )
      ..add(player.onPositionChanged.listen((position) => setState(() => _position = position)))
      ..add(player.onPlayerComplete.listen((_) => setState(() => _position = Duration.zero)));
    return player;
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.message.duration;
    final progress = _position.inMilliseconds / total.inMilliseconds;
    return ChatBubble(
      mine: true,
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Tappable(
            label: _playing ? 'Jeda voice note' : 'Putar voice note',
            onTap: _toggle,
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white,
              child: Icon(
                _playing ? Feather.pause : Feather.play,
                size: 16,
                color: AppColors.primary,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              for (final (i, height) in _wave.indexed)
                Container(
                  width: 3,
                  height: height,
                  decoration: BoxDecoration(
                    color: progress > 0 && i / _wave.length <= progress
                        ? Colors.white
                        : Colors.white54,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
          AppText(
            formatDuration(_position > Duration.zero ? _position : total),
            style: AppFonts.bodyBold(12, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
