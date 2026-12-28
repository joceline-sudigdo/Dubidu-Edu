import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Perekam suara. Diganti di pengujian.
final voiceRecorderProvider = Provider.autoDispose<VoiceRecorder>((ref) {
  final recorder = VoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});

class VoiceRecorder {
  late final _recorder = AudioRecorder();
  bool _used = false;

  /// Mulai merekam. `false` kalau izin mikrofon ditolak.
  Future<bool> start() async {
    _used = true;
    if (!await _recorder.hasPermission()) return false;
    final encoder = await _supportedEncoder();
    // di web lokasinya diabaikan; rekamannya disimpan browser
    final path = kIsWeb
        ? ''
        : '${(await getTemporaryDirectory()).path}/'
              'doobie-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(RecordConfig(encoder: encoder), path: path);
    return true;
  }

  /// Selesai merekam. Mengembalikan lokasi rekamannya.
  Future<String?> stop() => _recorder.stop();

  /// Berhenti dan buang rekamannya.
  Future<void> cancel() => _recorder.cancel();

  void dispose() {
    if (_used) _recorder.dispose();
  }

  // tiap browser mendukung format yang berbeda
  Future<AudioEncoder> _supportedEncoder() async {
    for (final encoder in [AudioEncoder.aacLc, AudioEncoder.opus]) {
      if (await _recorder.isEncoderSupported(encoder)) return encoder;
    }
    return AudioEncoder.wav;
  }
}
