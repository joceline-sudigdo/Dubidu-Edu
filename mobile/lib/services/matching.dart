import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/child.dart';
import '../models/teacher.dart';
import 'api_client.dart';
import 'demo_matching.dart';
import 'parent_home.dart';
import 'session.dart';

/// Teacher yang tampil per anak, dan "Skip" gratis per hari. Batas ini juga dijaga server.
const matchCount = 5;
const maxSkips = 5;

final matchingProvider = NotifierProvider<MatchingNotifier, MatchingState>(MatchingNotifier.new);

/// Profil publik dan ulasannya.
final teacherProfileProvider = FutureProvider.autoDispose
    .family<({Teacher teacher, List<TeacherReview> reviews}), String>(retry: (_, _) => null, (
      ref,
      id,
    ) async {
      if (demoTeacherById(id) case final teacher?) {
        return (teacher: teacher, reviews: demoTeacherReviews);
      }
      final json = await ref.watch(apiProvider).get('/teachers/$id') as Map<String, dynamic>;
      return (
        teacher: Teacher.fromProfile(json),
        reviews: [
          for (final review in json['reviews'] as List)
            (
              name: review['name'] as String,
              avatarUrl: review['avatarUrl'] as String?,
              rating: review['rating'] as int,
              text: review['quote'] as String?,
            ),
        ],
      );
    });

class MatchingState {
  const MatchingState({
    this.skipsLeft = maxSkips,
    this.shown = const {},
    this.teachers = const {},
    this.scores = const {},
    this.connected = const {},
  });

  /// Sisa skip hari ini; `null` = tanpa batas (Dubidu Plus).
  final int? skipsLeft;

  /// Teacher yang tampil per id anak. Tidak ada kuncinya = belum pernah dimuat.
  final Map<String, List<Teacher>> shown;

  /// Semua teacher yang pernah tampil, untuk profil dan perbandingan.
  final Map<String, Teacher> teachers;

  /// Kecocokan 0–99 per (id anak, id teacher).
  final Map<(String, String), int> scores;

  /// (id anak, id teacher) yang sudah dikirimi penawaran.
  final Set<(String, String)> connected;

  bool isConnected(Teacher teacher, Child child) => connected.contains((child.id, teacher.id));

  int score(Teacher teacher, Child child) =>
      scores[(child.id, teacher.id)] ?? estimateMatch(teacher, child);

  MatchingState copyWith({
    int? Function()? skipsLeft,
    Map<String, List<Teacher>>? shown,
    Map<String, Teacher>? teachers,
    Map<(String, String), int>? scores,
    Set<(String, String)>? connected,
  }) => MatchingState(
    skipsLeft: skipsLeft == null ? this.skipsLeft : skipsLeft(),
    shown: shown ?? this.shown,
    teachers: teachers ?? this.teachers,
    scores: scores ?? this.scores,
    connected: connected ?? this.connected,
  );
}

class MatchingNotifier extends Notifier<MatchingState> {
  /// Hanya untuk akun demo.
  DemoMatching? _demo;

  ApiClient get _api => ref.read(apiProvider);

  bool get isDemo => _demo != null;

  @override
  MatchingState build() {
    final session = ref.watch(sessionProvider.select((s) => (id: s?.id, demo: s?.isDemo)));
    _demo = session.demo == true ? DemoMatching() : null;
    return const MatchingState();
  }

  Future<void> load(Child child) async =>
      _apply(child, await _api.get('/matching/teachers?childId=${child.id}'));

  /// Ganti teacher ini dengan kandidat berikutnya.
  Future<void> skip(Child child, Teacher teacher) async {
    if (_demo case final demo?) {
      final plus = ref.read(parentHomeProvider).value?.plus ?? false;
      if (!demo.skip(child, teacher, unlimited: plus)) return;
      state = state.copyWith(
        skipsLeft: () => demo.skipsLeft,
        shown: {...state.shown, child.id: demo.shown(child)},
      );
      return;
    }
    // langsung hilang dari layar, penggantinya menyusul dari server
    final before = state.shown;
    state = state.copyWith(
      shown: {
        ...before,
        child.id: [
          for (final shown in before[child.id] ?? const <Teacher>[])
            if (shown.id != teacher.id) shown,
        ],
      },
    );
    try {
      _apply(
        child,
        await _api.post('/matching/teachers/${teacher.id}/skip', {'childId': child.id}),
      );
    } on Exception {
      state = state.copyWith(shown: before);
      rethrow;
    }
  }

  /// Kirim penawaran dan buka percakapannya. Mengembalikan id percakapan, atau `null` untuk
  /// teacher contoh yang tidak ada di server. Aman dipanggil lagi untuk yang sudah terhubung.
  Future<String?> connect(Child child, Teacher teacher) async {
    String? chatId;
    if (demoTeacherById(teacher.id) == null) {
      final data = await _api.post('/matching/teachers/${teacher.id}/connect', {
        'childId': child.id,
      });
      chatId = data['conversationId'] as String;
    }
    state = state.copyWith(connected: {...state.connected, (child.id, teacher.id)});
    return chatId;
  }

  /// Akun demo: jatah skip penuh lagi dan urutan teacher seperti awal.
  Future<void> resetDemo(Child child) {
    _demo = DemoMatching();
    state = state.copyWith(skipsLeft: () => maxSkips);
    return load(child);
  }

  void _apply(Child child, dynamic data) {
    final cards = (data['cards'] as List).cast<Map<String, dynamic>>();
    final fromServer = [for (final card in cards) Teacher.fromMatch(card)];
    final demo = _demo;
    final shown = demo == null ? fromServer : demo.merge(child, fromServer);
    state = state.copyWith(
      skipsLeft: () => demo == null ? data['skipsLeft'] as int? : demo.skipsLeft,
      shown: {...state.shown, child.id: shown},
      teachers: {
        ...state.teachers,
        for (final teacher in [...?demo?.all(child), ...fromServer]) teacher.id: teacher,
      },
      scores: {
        ...state.scores,
        if (demo != null) (child.id, demoTopTeacherId): demoTopScore,
        for (final card in cards) (child.id, card['id'] as String): card['matchPercent'] as int,
      },
      connected: {
        ...state.connected,
        for (final card in cards)
          if (card['connected'] == true) (child.id, card['id'] as String),
      },
    );
  }
}
