import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/report.dart';
import 'api_client.dart';
import 'session.dart';

/// Report card satu anak, terbaru lebih dulu.
final childReportsProvider = FutureProvider.autoDispose.family<List<SessionReport>, String>(
  retry: (_, _) => null,
  (ref, childId) async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final rows = await ref.watch(apiProvider).get('/children/$childId/reports') as List;
    return [for (final row in rows) SessionReport.fromJson(row as Map<String, dynamic>)];
  },
);

final reportProvider = FutureProvider.autoDispose.family<ReportDetail, String>(
  retry: (_, _) => null,
  (ref, id) async => ReportDetail.fromJson(await ref.watch(apiProvider).get('/reports/$id')),
);
