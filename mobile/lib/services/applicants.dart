import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/applicant.dart';
import 'api_client.dart';
import 'session.dart';

/// Pendaftar shadow teacher untuk ditinjau psikolog, terbaru lebih dulu.
final applicantsProvider = AsyncNotifierProvider<ApplicantsNotifier, List<Applicant>>(
  ApplicantsNotifier.new,
  retry: (_, _) => null,
);

class ApplicantsNotifier extends AsyncNotifier<List<Applicant>> {
  static const _path = '/psychologists/me/teacher-applicants';

  @override
  Future<List<Applicant>> build() async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final rows = await ref.read(apiProvider).get(_path) as List;
    return [for (final row in rows) Applicant.fromJson(row as Map<String, dynamic>)];
  }

  /// Kirim rekomendasi ke admin.
  Future<void> assess(String id, Assessment assessment) => _put(id, {
    'status': assessment.verdict.name,
    'issues': assessment.issues,
    'note': assessment.note,
  });

  /// Pendaftarnya langsung diberi tahu.
  Future<void> scheduleInterview(String id, String schedule) => _put(id, {'interview': schedule});

  Future<void> _put(String id, Map<String, Object> change) async {
    await ref.read(apiProvider).put('$_path/$id', change);
    ref.invalidateSelf();
    await future.then((_) {}, onError: (_) {});
  }
}
