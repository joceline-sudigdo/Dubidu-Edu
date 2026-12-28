import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/doobie_topics.dart';
import 'api_client.dart';
import 'session.dart';

/// Topik Doobie untuk peran yang sedang masuk, dari web admin.
/// Selama belum termuat pakai [bundledTopics].
final doobieTopicsProvider = FutureProvider<List<DoobieTopic>>(retry: (_, _) => null, (ref) async {
  final role = ref.watch(sessionProvider.select((session) => session?.role));
  final data = await ref.watch(apiProvider).get('/content/doobieTopics');
  final rows = [
    for (final row in data['value'] as List)
      if (row['role'] == role?.name) row as Map<String, dynamic>,
  ]..sort((a, b) => (a['order'] as num).compareTo(b['order'] as num));
  return [for (final row in rows) DoobieTopic.fromJson(row)];
});

List<DoobieTopic> bundledTopics(UserRole? role) =>
    role == UserRole.teacher ? teacherTopics : parentTopics;
