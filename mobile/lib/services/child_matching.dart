import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_children.dart';
import '../models/engagement.dart';
import '../models/seeking_child.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'engagements.dart';
import 'matching.dart';
import 'my_teacher.dart';
import 'session.dart';
import 'teacher_home.dart';

final childMatchingProvider = NotifierProvider<ChildMatchingNotifier, ChildMatchingState>(
  ChildMatchingNotifier.new,
);

class ChildMatchingState {
  const ChildMatchingState({
    this.skipsLeft = maxSkips,
    this.shown,
    this.children = const {},
    this.scores = const {},
    this.connected = const {},
  });

  /// Sisa skip hari ini; `null` = tanpa batas (Dubidu Plus).
  final int? skipsLeft;

  /// Anak yang tampil. `null` = belum pernah dimuat.
  final List<SeekingChild>? shown;

  /// Semua anak yang pernah tampil, untuk profil dan perbandingan.
  final Map<String, SeekingChild> children;

  /// Kecocokan 0–99.
  final Map<String, int> scores;

  /// Id anak yang orang tuanya sudah dihubungi.
  final Set<String> connected;

  ChildMatchingState copyWith({
    int? Function()? skipsLeft,
    List<SeekingChild>? shown,
    Map<String, SeekingChild>? children,
    Map<String, int>? scores,
    Set<String>? connected,
  }) => ChildMatchingState(
    skipsLeft: skipsLeft == null ? this.skipsLeft : skipsLeft(),
    shown: shown ?? this.shown,
    children: children ?? this.children,
    scores: scores ?? this.scores,
    connected: connected ?? this.connected,
  );
}

bool _isSample(SeekingChild child) => demoChildren.any((sample) => sample.id == child.id);

class ChildMatchingNotifier extends Notifier<ChildMatchingState> {
  /// Akun demo: antrean anak dan jatah skip dihitung di perangkat, supaya alur
  /// skip 5× → halaman batas → Dubidu Plus selalu bisa diperlihatkan.
  List<SeekingChild> _queue = [];
  DateTime? _skipDay;
  int _skips = 0;

  bool _demo = false;

  ApiClient get _api => ref.read(apiProvider);

  bool get isDemo => _demo;

  @override
  ChildMatchingState build() {
    final session = ref.watch(sessionProvider.select((s) => (id: s?.id, demo: s?.isDemo)));
    _demo = session.demo ?? false;
    _queue = [];
    _skipDay = null;
    _skips = 0;
    return const ChildMatchingState();
  }

  int get _demoSkipsLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_skipDay != today) {
      _skipDay = today;
      _skips = 0;
    }
    return (maxSkips - _skips).clamp(0, maxSkips);
  }

  Future<void> load() async => _apply(await _api.get('/matching/children'));

  /// Ganti anak ini dengan yang berikutnya.
  Future<void> skip(SeekingChild child) async {
    if (_demo) {
      if (!(ref.read(teacherHomeProvider).value?.plus ?? false)) {
        if (_demoSkipsLeft == 0) return;
        _skips++;
      }
      _queue = [
        for (final other in _queue)
          if (other.id != child.id) other,
        child,
      ];
      state = state.copyWith(
        skipsLeft: () => _demoSkipsLeft,
        shown: _queue.take(matchCount).toList(),
      );
      return;
    }
    // langsung hilang dari layar, penggantinya menyusul dari server
    final before = state.shown;
    _hide(child.id);
    try {
      _apply(await _api.post('/matching/children/${child.id}/skip', const {}));
    } on Exception {
      state = state.copyWith(shown: before);
      rethrow;
    }
  }

  /// Tawarkan diri ke orang tuanya dan buka percakapannya. Mengembalikan id percakapan, atau
  /// `null` untuk anak contoh. Aman dipanggil lagi untuk yang sudah terhubung.
  Future<String?> connect(SeekingChild child) async {
    String? chatId;
    if (!_isSample(child)) {
      final data = await _api.post('/matching/children/${child.id}/connect', const {});
      chatId = data['conversationId'] as String;
      ref.invalidate(applicationsProvider);
    }
    state = state.copyWith(connected: {...state.connected, child.id});
    return chatId;
  }

  /// Terima permintaan orang tua. Mengembalikan id percakapannya.
  Future<String?> accept(Application request) async {
    final data = await _answer(request, 'ACCEPTED');
    state = state.copyWith(connected: {...state.connected, request.childId});
    return data['conversationId'] as String?;
  }

  Future<void> decline(Application request) async {
    await _answer(request, 'REJECTED');
    _queue = [
      for (final child in _queue)
        if (child.id != request.childId) child,
    ];
    _hide(request.childId);
  }

  Future<dynamic> _answer(Application request, String status) async {
    final data = await _api.patch('/applications/${request.id}', {'status': status});
    SeekingChild answered(SeekingChild child) =>
        child.id == request.childId ? child.answered() : child;
    _queue = _queue.map(answered).toList();
    state = state.copyWith(
      shown: state.shown?.map(answered).toList(),
      children: state.children.map((id, child) => MapEntry(id, answered(child))),
    );
    ref
      ..invalidate(applicationsProvider)
      ..invalidate(childRequestProvider(request.id));
    return data;
  }

  /// Akun demo: jatah skip penuh lagi dan urutan anak seperti awal.
  Future<void> resetDemo() {
    _queue = [];
    _skips = 0;
    state = state.copyWith(skipsLeft: () => maxSkips);
    return load();
  }

  void _hide(String id) {
    if (state.shown case final shown?) {
      state = state.copyWith(
        shown: [
          for (final child in shown)
            if (child.id != id) child,
        ],
      );
    }
  }

  void _apply(dynamic data) {
    final cards = (data['cards'] as List).cast<Map<String, dynamic>>();
    final fromServer = [for (final card in cards) SeekingChild.fromMatch(card)];
    if (_demo) {
      final fresh = {for (final child in fromServer) child.id: child};
      _queue = _queue.isEmpty
          ? [...fromServer, ...demoChildren]
          : [for (final child in _queue) fresh.remove(child.id) ?? child, ...fresh.values];
    }
    state = state.copyWith(
      skipsLeft: () => _demo ? _demoSkipsLeft : data['skipsLeft'] as int?,
      shown: _demo ? _queue.take(matchCount).toList() : fromServer,
      children: {
        ...state.children,
        for (final child in [..._queue, ...fromServer]) child.id: child,
      },
      scores: {
        ...state.scores,
        for (final card in cards) card['id'] as String: card['matchPercent'] as int,
      },
      connected: {
        ...state.connected,
        for (final card in cards)
          if (card['connected'] == true) card['id'] as String,
      },
    );
  }
}

/// Kecocokan dengan keahlian teacher yang masuk; `null` = belum bisa dihitung.
final childMatchProvider = Provider.autoDispose.family<int?, SeekingChild>((ref, child) {
  final score = ref.watch(childMatchingProvider.select((state) => state.scores[child.id]));
  if (score != null) return score;
  final me = ref.watch(myTeacherProvider).value;
  return me == null || child.needs.isEmpty ? null : estimateChildMatch(child, me.skills, me.city);
});

/// Anak yang sedang mencari pendamping, dari pencarian atau dari pengajuannya.
/// `null` = tidak ditemukan.
final seekingChildProvider = FutureProvider.autoDispose.family<SeekingChild?, String>(
  retry: (_, _) => null,
  (ref, id) async {
    SeekingChild? known() => ref.read(childMatchingProvider).children[id];
    if (known() case final child?) return child;
    final applications = await ref.watch(applicationsProvider.future);
    final application = applications.where((other) => other.childId == id).firstOrNull;
    if (await _tryLoad(ref)) {
      if (known() case final child?) return child;
    }
    return application == null ? null : SeekingChild.fromApplication(application);
  },
);

/// Permintaan orang tua beserta anaknya.
final childRequestProvider = FutureProvider.autoDispose
    .family<({Application application, SeekingChild child}), String>(retry: (_, _) => null, (
      ref,
      id,
    ) async {
      final application = Application.fromJson(
        await ref.watch(apiProvider).get('/applications/$id') as Map<String, dynamic>,
      );
      final known = ref.read(childMatchingProvider).children;
      if (!known.containsKey(application.childId)) await _tryLoad(ref);
      return (
        application: application,
        child:
            ref.read(childMatchingProvider).children[application.childId] ??
            SeekingChild.fromApplication(application),
      );
    });

/// Muat daftar pencocokan untuk melengkapi data; profil yang belum terverifikasi ditolak server.
Future<bool> _tryLoad(Ref ref) async {
  try {
    await ref.read(childMatchingProvider.notifier).load();
    return true;
  } on ApiException {
    return false;
  }
}
