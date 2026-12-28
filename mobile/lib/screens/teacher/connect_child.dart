import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/seeking_child.dart';
import '../../services/api_errors.dart';
import '../../services/child_matching.dart';
import '../../widgets/dialogs.dart';

/// Tawarkan diri ke orang tua anak ini setelah dikonfirmasi, lalu buka chat-nya. Yang sudah
/// terhubung langsung ke chat; yang orang tuanya lebih dulu meminta dibuka permintaannya.
///
/// [onSending] dipanggil saat pengiriman mulai dan selesai.
Future<void> connectChild(
  BuildContext context,
  WidgetRef ref,
  SeekingChild child, {
  required ValueChanged<bool> onSending,
}) async {
  if (child.requestId case final requestId?) {
    await context.push('/teacher/permintaan/$requestId');
    return;
  }
  if (!ref.read(childMatchingProvider).connected.contains(child.id)) {
    final yes = await showConfirm(
      context,
      'Ajukan diri?',
      'Kami akan mengirim pesan perkenalan ke ${child.withParent}.',
      confirm: 'Kirim',
    );
    if (!yes || !context.mounted) return;
  }
  onSending(true);
  final String? chatId;
  try {
    chatId = await ref.read(childMatchingProvider.notifier).connect(child);
  } on Exception catch (error) {
    onSending(false);
    if (context.mounted) await showAlert(context, 'Pesan belum terkirim', errorMessage(error));
    return;
  }
  onSending(false);
  if (!context.mounted) return;
  if (chatId != null) {
    await context.push('/chat/$chatId');
    return;
  }
  await showAlert(
    context,
    'Pesan terkirim',
    '${child.withParent} akan membalas lewat chat.',
    kind: AlertKind.success,
  );
}

/// Tulisan tombol untuk anak yang belum terhubung.
String connectLabel(SeekingChild child) =>
    child.requestId == null ? 'Ajukan Diri' : 'Jawab Permintaan';

/// Permintaan orang tua yang belum dijawab belum dianggap terhubung.
bool isChildConnected(Set<String> connected, SeekingChild child) =>
    child.requestId == null && connected.contains(child.id);
