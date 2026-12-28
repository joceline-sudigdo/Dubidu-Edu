import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/teacher.dart';
import '../../services/api_errors.dart';
import '../../services/matching.dart';
import '../../utils/format.dart';
import '../../widgets/dialogs.dart';

/// Kirim penawaran (server membuat pengajuan dan percakapan), lalu buka chat-nya.
/// Teacher yang sudah terhubung langsung ke chat.
Future<void> connectTeacher(
  BuildContext context,
  WidgetRef ref,
  Child child,
  Teacher teacher,
) async {
  try {
    final chatId = await ref.read(matchingProvider.notifier).connect(child, teacher);
    if (!context.mounted) return;
    if (chatId != null) {
      await context.push('/chat/$chatId');
      return;
    }
    await showAlert(
      context,
      'Penawaran terkirim',
      '${withoutTitle(teacher.name)} akan membalas penawaranmu untuk ${child.name} lewat chat.',
      kind: AlertKind.success,
    );
  } on Exception catch (error) {
    if (context.mounted) {
      await showAlert(context, 'Penawaran belum terkirim', errorMessage(error));
    }
  }
}

/// Ikon chat yang sama dengan tab bawah.
class ChatIcon extends StatelessWidget {
  const ChatIcon({super.key, this.size = 20, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/icons/chat.png', width: size, height: size, color: color);
}
