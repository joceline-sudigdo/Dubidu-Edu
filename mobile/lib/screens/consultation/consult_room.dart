import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/chat.dart';
import '../../models/consult_session.dart';
import '../../models/consultation.dart';
import '../../services/api_errors.dart';
import '../../services/chat.dart';
import '../../services/consult_sessions.dart';
import '../../services/open_url.dart';
import '../../theme/app_icons.dart';
import '../../widgets/dialogs.dart';

extension ConsultationTypeIcon on ConsultationType {
  IconData get icon => switch (this) {
    ConsultationType.video => Feather.video,
    ConsultationType.call => Feather.phone,
    ConsultationType.chat => Feather.messageCircle,
  };
}

/// Buka ruang panggilan di browser. `false` kalau belum bisa dibuka; alasannya sudah ditampilkan.
Future<bool> openConsultRoom(BuildContext context, WidgetRef ref, ConsultSession session) async {
  const title = 'Ruang konsultasi belum bisa dibuka';
  try {
    final uri = await ref.read(consultRoomProvider).open(session.id);
    if (!context.mounted) return false;
    if (await openUrl(ref, uri)) return true;
    if (context.mounted) await showAlert(context, title, 'Browser di HP ini tidak bisa dibuka.');
  } on Exception catch (error) {
    if (context.mounted) await showAlert(context, title, errorMessage(error));
  }
  return false;
}

/// Buka percakapan psikolog dan orang tua untuk sesi ini.
Future<void> openConsultChat(
  BuildContext context,
  WidgetRef ref,
  bool Function(ChatThread thread) isPartner,
) async {
  final chat = ref.read(chatThreadsProvider.notifier);
  bool matches(ChatThread thread) => thread.withPsychologist && isPartner(thread);
  try {
    var threads = await ref.read(chatThreadsProvider.future);
    if (!threads.any(matches)) {
      await chat.refresh(); // percakapannya bisa baru dibuat setelah pembayaran
      if (!context.mounted) return;
      threads = await ref.read(chatThreadsProvider.future);
    }
    if (!context.mounted) return;
    final thread = threads.where(matches).firstOrNull;
    if (thread == null) {
      await showAlert(
        context,
        'Chat belum tersedia',
        'Percakapan dibuat setelah konsultasinya dibayar.',
      );
    } else {
      await context.push('/chat/${thread.id}');
    }
  } on Exception catch (error) {
    if (context.mounted) await showAlert(context, 'Chat belum bisa dibuka', errorMessage(error));
  }
}
