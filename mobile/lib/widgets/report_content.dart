import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_errors.dart';
import '../services/content_reports.dart';
import 'dialogs.dart';

/// Tanya dulu, kirim laporannya, lalu beri tahu hasilnya.
Future<void> reportContent(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String id,
  required String reason,
  required String title,
  required String message,
}) async {
  final yes = await showConfirm(context, title, message, confirm: 'Laporkan', destructive: true);
  if (!yes || !context.mounted) return;
  try {
    await ref.read(contentReportsProvider).send(target, id, reason);
    if (context.mounted) {
      await showAlert(context, 'Laporan terkirim', '', kind: AlertKind.success);
    }
  } on Exception catch (error) {
    if (context.mounted) {
      await showAlert(context, 'Laporan belum terkirim', errorMessage(error));
    }
  }
}
