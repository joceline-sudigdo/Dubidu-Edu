import 'dart:async';
import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/community.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'session.dart';

/// Postingan komunitas yang sudah dimuat, terbaru di atas.
final communityProvider = AsyncNotifierProvider<CommunityNotifier, Community>(
  CommunityNotifier.new,
  retry: (_, _) => null, // klien API sudah mengulang sendiri
);

final postCommentsProvider = AsyncNotifierProvider.autoDispose
    .family<PostComments, List<PostComment>, String>(PostComments.new, retry: (_, _) => null);

/// Cari satu postingan sampai halaman-halaman lama, misalnya saat dibuka dari tautan.
/// Selesai tanpa kesalahan walau tidak ketemu.
final postLookupProvider = FutureProvider.autoDispose.family<void, String>(retry: (_, _) => null, (
  ref,
  id,
) async {
  await ref.read(communityProvider.future);
  await ref.read(communityProvider.notifier).findAll({id});
});

/// Pilihan pengguna yang hanya tersimpan di HP ini.
typedef CommunityMarks = ({List<String> saved, Set<String> hidden, Set<String> hiddenComments});

const CommunityMarks _noMarks = (saved: [], hidden: {}, hiddenComments: {});

class Community {
  const Community({required this.posts, required this.nextCursor, required this.marks});

  final List<CommunityPost> posts;

  /// Penanda halaman berikutnya; `null` = semua sudah dimuat.
  final String? nextCursor;
  final CommunityMarks marks;

  CommunityPost? post(String id) => posts.where((post) => post.id == id).firstOrNull;

  /// Urut dari yang terakhir disimpan.
  Iterable<CommunityPost> get savedPosts => marks.saved.map(post).nonNulls;

  Community withPosts(List<CommunityPost> posts) =>
      Community(posts: posts, nextCursor: nextCursor, marks: marks);
}

class CommunityNotifier extends AsyncNotifier<Community> {
  // batas pencarian postingan lama: 10 halaman × 20 postingan
  static const _maxLookupPages = 10;

  String? _userId;

  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<Community> build() async {
    final userId = ref.watch(sessionProvider.select((session) => session?.id));
    _userId = userId;
    if (userId == null) return const Community(posts: [], nextCursor: null, marks: _noMarks);
    final marks = await _readMarks(userId);
    final page = await _page();
    return Community(posts: page.posts, nextCursor: page.next, marks: marks);
  }

  Future<({List<CommunityPost> posts, String? next})> _page([String? cursor]) async {
    final data = await _api.get('/posts${cursor == null ? '' : '?cursor=$cursor'}');
    return (
      posts: [
        for (final post in data['posts'] as List)
          CommunityPost.fromJson(post as Map<String, dynamic>),
      ],
      next: data['nextCursor'] as String?,
    );
  }

  /// Ambil postingan terbaru. Kalau gagal, yang sudah tampil dibiarkan.
  Future<void> refresh() async {
    if (state.isLoading) return;
    if (!state.hasValue) return ref.invalidateSelf();
    final userId = _userId;
    try {
      final page = await _page();
      if (!ref.mounted || _userId != userId) return;
      final before = state.requireValue;
      // halaman lama yang sudah dibuka tetap ada di bawahnya
      final joint = page.posts.isEmpty
          ? -1
          : before.posts.indexWhere((post) => post.id == page.posts.last.id);
      final older = joint < 0 ? const <CommunityPost>[] : before.posts.sublist(joint + 1);
      state = AsyncData(
        Community(
          posts: [...page.posts, ...older],
          nextCursor: older.isEmpty ? page.next : before.nextCursor,
          marks: before.marks,
        ),
      );
    } on ApiException {
      // dicoba lagi saat tab dibuka berikutnya
    }
  }

  Future<void> loadMore() async {
    final cursor = state.value?.nextCursor;
    if (cursor == null) return;
    final page = await _page(cursor);
    final current = state.value;
    if (!ref.mounted || current == null || current.nextCursor != cursor) return;
    state = AsyncData(
      Community(
        posts: [...current.posts, ...page.posts],
        nextCursor: page.next,
        marks: current.marks,
      ),
    );
  }

  Future<void> findAll(Set<String> ids) async {
    for (var page = 0; page < _maxLookupPages; page++) {
      final community = state.value;
      if (community == null || community.nextCursor == null) return;
      if (ids.every((id) => community.post(id) != null)) return;
      await loadMore();
    }
  }

  Future<void> toggleLike(CommunityPost post) async {
    void flip({required bool liked}) => _changePost(
      post.id,
      (post) => post.liked == liked
          ? post
          : post.copyWith(liked: liked, likes: post.likes + (liked ? 1 : -1)),
    );
    flip(liked: !post.liked);
    try {
      await _api.post('/posts/${post.id}/like', const {});
    } on Exception {
      flip(liked: post.liked);
      rethrow;
    }
  }

  Future<void> publish({
    required String text,
    required String topic,
    required List<XFile> photos,
  }) async {
    final session = ref.read(sessionProvider)!;
    final urls = await Future.wait([for (final photo in photos) _api.upload(photo, 'komunitas')]);
    final saved = await _api.post('/posts', {'text': text, 'topic': topic, 'photos': urls});
    final post = CommunityPost(
      id: saved['id'] as String,
      author: session.nickname,
      role: _roleLabel(session.role),
      avatarUrl: session.avatarUrl,
      time: 'Baru saja',
      text: text,
      topic: topic,
      photos: urls,
      mine: true,
    );
    _change((community) => community.withPosts([post, ...community.posts]));
  }

  Future<void> deletePost(String id) async {
    await _api.delete('/posts/$id');
    _change(
      (community) => community.withPosts([
        for (final post in community.posts)
          if (post.id != id) post,
      ]),
    );
  }

  /// Simpan atau batalkan. Mengembalikan `true` kalau sekarang tersimpan.
  bool toggleSave(String id) {
    final marks = state.requireValue.marks;
    final on = !marks.saved.contains(id);
    _mark((
      saved: on ? [id, ...marks.saved] : [...marks.saved.where((saved) => saved != id)],
      hidden: marks.hidden,
      hiddenComments: marks.hiddenComments,
    ));
    return on;
  }

  void hidePost(String id) {
    final marks = state.requireValue.marks;
    _mark((
      saved: marks.saved,
      hidden: {...marks.hidden, id},
      hiddenComments: marks.hiddenComments,
    ));
  }

  void hideComment(String id) {
    final marks = state.requireValue.marks;
    _mark((
      saved: marks.saved,
      hidden: marks.hidden,
      hiddenComments: {...marks.hiddenComments, id},
    ));
  }

  void _setCommentCount(String postId, int count) =>
      _changePost(postId, (post) => post.copyWith(comments: count));

  void _changePost(String id, CommunityPost Function(CommunityPost post) change) => _change(
    (community) => community.withPosts([
      for (final post in community.posts) post.id == id ? change(post) : post,
    ]),
  );

  void _change(Community Function(Community community) change) {
    if (state.value case final community?) state = AsyncData(change(community));
  }

  void _mark(CommunityMarks marks) {
    _change(
      (community) =>
          Community(posts: community.posts, nextCursor: community.nextCursor, marks: marks),
    );
    if (_userId case final userId?) {
      final json = {
        'saved': marks.saved,
        'hidden': [...marks.hidden],
        'hiddenComments': [...marks.hiddenComments],
      };
      unawaited(
        SharedPreferencesAsync()
            .setString(_marksKey(userId), jsonEncode(json))
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  static String _marksKey(String userId) => 'dubidu.community.$userId';

  static Future<CommunityMarks> _readMarks(String userId) async {
    try {
      final raw = await SharedPreferencesAsync().getString(_marksKey(userId));
      if (raw == null) return _noMarks;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (
        saved: (json['saved'] as List).cast<String>(),
        hidden: {...(json['hidden'] as List).cast<String>()},
        hiddenComments: {...(json['hiddenComments'] as List).cast<String>()},
      );
    } catch (_) {
      return _noMarks;
    }
  }
}

class PostComments extends AsyncNotifier<List<PostComment>> {
  PostComments(this.postId);

  final String postId;
  int _sent = 0;

  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<List<PostComment>> build() async {
    final rows = await _api.get('/posts/$postId/comments') as List;
    final comments = [for (final row in rows) PostComment.fromJson(row as Map<String, dynamic>)];
    ref.read(communityProvider.notifier)._setCommentCount(postId, comments.length);
    return comments;
  }

  /// Komentar langsung tampil, lalu ditarik lagi kalau gagal terkirim.
  Future<void> add(String text) async {
    final link = ref.keepAlive(); // tetap terkirim walau halamannya ditutup
    final session = ref.read(sessionProvider)!;
    PostComment comment(String id) => PostComment(
      id: id,
      author: session.nickname,
      role: _roleLabel(session.role),
      avatarUrl: session.avatarUrl,
      text: text,
      time: 'Baru saja',
      mine: true,
    );
    final temporary = comment('baru-${_sent++}');
    _set([...?state.value, temporary]);
    try {
      final saved = await _api.post('/posts/$postId/comments', {'text': text});
      _set([
        for (final item in state.requireValue)
          item.id == temporary.id ? comment(saved['id'] as String) : item,
      ]);
    } on Exception {
      _set([
        for (final item in state.requireValue)
          if (item.id != temporary.id) item,
      ]);
      rethrow;
    } finally {
      link.close();
    }
  }

  void _set(List<PostComment> comments) {
    if (!ref.mounted) return;
    state = AsyncData(comments);
    ref.read(communityProvider.notifier)._setCommentCount(postId, comments.length);
  }
}

String _roleLabel(UserRole role) => switch (role) {
  UserRole.parent => 'Orang Tua',
  UserRole.teacher => 'Shadow Teacher',
  UserRole.psychologist => 'Psikolog',
};
