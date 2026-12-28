import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'api_errors.dart';
import 'demo_matching.dart';
import 'session.dart';

/// Nama jenis sama dengan di server.
enum FavoriteKind { teachers, psychologists }

typedef Favorites = Map<FavoriteKind, Set<String>>;

const Favorites _none = {FavoriteKind.teachers: {}, FavoriteKind.psychologists: {}};

/// Favorit akun yang sedang masuk. Tersimpan di server supaya sama di semua HP; salinan di
/// perangkat dipakai agar cepat tampil dan untuk teacher contoh yang tidak ada di server.
final favoritesProvider = NotifierProvider<FavoritesNotifier, Favorites>(FavoritesNotifier.new);

class FavoritesNotifier extends Notifier<Favorites> {
  late Future<void> _loaded;

  @override
  Favorites build() {
    final userId = ref.watch(sessionProvider.select((session) => session?.id));
    _loaded = userId == null ? Future.value() : Future(() => _load(userId));
    return _none;
  }

  /// Tambah atau hapus. Mengembalikan `true` kalau sekarang favorit.
  Future<bool> toggle(FavoriteKind kind, String id) async {
    await _loaded;
    final before = state;
    final on = !before[kind]!.contains(id);
    _set({
      ...before,
      kind: on ? {...before[kind]!, id} : ({...before[kind]!}..remove(id)),
    });
    if (_onlyHere(id)) return on;
    try {
      final path = '/favorites/${kind.name}/$id';
      await (on ? ref.read(apiProvider).put(path) : ref.read(apiProvider).delete(path));
    } on Exception {
      _set(before);
      rethrow;
    }
    return on;
  }

  static bool _onlyHere(String id) => demoTeacherById(id) != null;

  static String _key(String userId) => 'dubidu.favorites.$userId';

  static Favorites _parse(dynamic json) => {
    for (final kind in FavoriteKind.values)
      kind: {...(json[kind.name] as List? ?? const []).cast<String>()},
  };

  Future<void> _load(String userId) async {
    bool stale() => !ref.mounted || ref.read(sessionProvider)?.id != userId;
    try {
      final raw = await SharedPreferencesAsync().getString(_key(userId));
      if (stale()) return;
      if (raw != null) state = _parse(jsonDecode(raw));
    } catch (_) {
      // salinan rusak → mulai dari kosong
    }
    try {
      final remote = _parse(await ref.read(apiProvider).get('/favorites'));
      if (stale()) return;
      _set({
        for (final kind in FavoriteKind.values)
          kind: {...remote[kind]!, ...state[kind]!.where(_onlyHere)},
      });
    } on ApiException {
      // offline → salinan di perangkat tetap dipakai
    }
  }

  void _set(Favorites next) {
    state = next;
    final userId = ref.read(sessionProvider)?.id;
    if (userId == null) return;
    final json = {for (final MapEntry(:key, :value) in next.entries) key.name: value.toList()};
    unawaited(
      SharedPreferencesAsync()
          .setString(_key(userId), jsonEncode(json))
          .then((_) {}, onError: (_) {}),
    );
  }
}
