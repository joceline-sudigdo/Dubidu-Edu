import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'session.dart';

/// Daftar percakapan akun yang sedang masuk.
final chatThreadsProvider = AsyncNotifierProvider<ChatThreads, List<ChatThread>>(
  ChatThreads.new,
  retry: (_, _) => null, // klien API sudah mengulang sendiri
);

/// Isi satu percakapan. Dimuat saat ruang chat dibuka, dilepas saat ditutup.
final chatRoomProvider = AsyncNotifierProvider.autoDispose
    .family<ChatRoom, List<ChatMessage>, String>(ChatRoom.new, retry: (_, _) => null);

/// Percakapan yang dihapus di HP ini. Server menyimpan pesannya untuk lawan bicara, jadi yang
/// dicatat adalah pesan terakhir yang ikut terhapus: waktunya dan ringkasannya.
typedef _Cleared = ({DateTime until, String preview});

class ChatThreads extends AsyncNotifier<List<ChatThread>> {
  Map<String, _Cleared> _cleared = {};
  String? _userId;

  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<List<ChatThread>> build() async {
    final userId = ref.watch(sessionProvider.select((session) => session?.id));
    _userId = userId;
    if (userId == null) return const [];
    _cleared = await _readCleared(userId);
    return _fetch();
  }

  Future<List<ChatThread>> _fetch() async {
    final rows = await _api.get('/conversations') as List;
    return [for (final row in rows) _hideCleared(ChatThread.fromJson(row as Map<String, dynamic>))];
  }

  ChatThread _hideCleared(ChatThread thread) =>
      thread.unread == 0 && _cleared[thread.id]?.preview == thread.preview
      ? thread.copyWith(preview: '')
      : thread;

  /// Ambil daftar terbaru. Kalau gagal, daftar yang sudah tampil dibiarkan.
  Future<void> refresh() async {
    if (state.isLoading) return;
    if (!state.hasValue) return ref.invalidateSelf();
    final userId = _userId;
    try {
      final threads = await _fetch();
      if (ref.mounted && _userId == userId) state = AsyncData(threads);
    } on ApiException {
      // koneksi putus sebentar → dicoba lagi saat tab dibuka berikutnya
    }
  }

  /// Pastikan percakapan ada di daftar; yang baru dibuat belum tentu sudah termuat.
  Future<void> ensure(String id) async {
    if ((await future).any((thread) => thread.id == id)) return;
    final threads = await _fetch();
    state = AsyncData(threads);
    if (threads.every((thread) => thread.id != id)) {
      throw const ApiException(404, 'Percakapan tidak ditemukan.');
    }
  }

  void markRead(String id) {
    _change(id, (thread) => thread.copyWith(unread: 0));
    unawaited(_api.post('/conversations/$id/read', const {}).then((_) {}, onError: (_) {}));
  }

  /// Bisukan atau bunyikan lagi. Pesan tetap masuk, hanya tanpa notifikasi.
  Future<void> setMuted(String id, bool muted) async {
    _change(id, (thread) => thread.copyWith(muted: muted));
    try {
      await _api.patch('/conversations/$id/mute', {'muted': muted});
    } on Exception {
      _change(id, (thread) => thread.copyWith(muted: !muted));
      rethrow;
    }
  }

  /// Kirim tulisan tanpa membuka ruang chatnya.
  Future<void> sendText(String id, String text) async {
    await _api.post('/conversations/$id/messages', {'type': 'TEXT', 'text': text});
    await refresh();
  }

  /// Kirim foto yang sudah diunggah tanpa membuka ruang chatnya.
  Future<void> sendPhoto(String id, String url) =>
      _api.post('/conversations/$id/messages', {'type': 'IMAGE', 'imageUrl': url});

  DateTime? clearedUntil(String id) => _cleared[id]?.until;

  void _clear(String id, ChatMessage last) {
    _cleared[id] = (until: last.sentAt, preview: last.content.preview);
    _change(id, (thread) => thread.copyWith(preview: '', unread: 0));
    if (_userId case final userId?) {
      final json = {
        for (final MapEntry(:key, :value) in _cleared.entries)
          key: {'until': value.until.toUtc().toIso8601String(), 'preview': value.preview},
      };
      unawaited(
        SharedPreferencesAsync()
            .setString(_clearedKey(userId), jsonEncode(json))
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  void _change(String id, ChatThread Function(ChatThread thread) change) {
    if (state.value case final threads?) {
      state = AsyncData([for (final thread in threads) thread.id == id ? change(thread) : thread]);
    }
  }

  static String _clearedKey(String userId) => 'dubidu.chat.cleared.$userId';

  static Future<Map<String, _Cleared>> _readCleared(String userId) async {
    try {
      final raw = await SharedPreferencesAsync().getString(_clearedKey(userId));
      if (raw == null) return {};
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map<String, dynamic>).entries)
          key: (
            until: DateTime.parse(value['until'] as String).toLocal(),
            preview: value['preview'] as String,
          ),
      };
    } catch (_) {
      return {};
    }
  }
}

class ChatRoom extends AsyncNotifier<List<ChatMessage>> {
  ChatRoom(this.id);

  final String id;

  /// Waktu pesan terakhir dari server, dikirim balik apa adanya untuk meminta pesan yang lebih baru.
  String? _lastSeen;
  bool _polling = false;
  int _sent = 0;

  ApiClient get _api => ref.read(apiProvider);

  ChatThreads get _threads => ref.read(chatThreadsProvider.notifier);

  @override
  Future<List<ChatMessage>> build() async {
    ref.watch(sessionProvider.select((session) => session?.id));
    await _threads.ensure(id);
    final messages = await _fetch();
    _threads.markRead(id);
    return messages;
  }

  Future<List<ChatMessage>> _fetch() async {
    final after = _lastSeen;
    final query = after == null ? '' : '?after=${Uri.encodeQueryComponent(after)}';
    final rows = await _api.get('/conversations/$id/messages$query') as List;
    if (rows.isNotEmpty) _lastSeen = rows.last['createdAt'] as String;
    final cleared = _threads.clearedUntil(id);
    return [
      for (final row in rows)
        if (ChatMessage.fromJson(row as Map<String, dynamic>) case final message
            when cleared == null || message.sentAt.isAfter(cleared))
          message,
    ];
  }

  /// Ambil pesan baru. Dipanggil berkala selama ruang chat terlihat.
  Future<void> poll() async {
    if (_polling || !state.hasValue) return;
    _polling = true;
    try {
      final rows = await _fetch();
      if (!ref.mounted) return;
      final messages = state.requireValue;
      final known = {for (final message in messages) message.id};
      final fresh = [
        for (final message in rows)
          if (!known.contains(message.id)) message,
      ];
      if (fresh.isEmpty) return;
      // lawan bicara membalas = pesan saya sudah dibacanya
      final answered = fresh.any((message) => !message.mine);
      state = AsyncData([
        for (final message in messages) answered && message.mine ? message.asRead() : message,
        ...fresh,
      ]);
      if (answered) _threads.markRead(id);
    } on ApiException {
      // koneksi putus sebentar → dicoba lagi di putaran berikutnya
    } finally {
      _polling = false;
    }
  }

  /// Pesan langsung tampil, lalu ditarik lagi kalau gagal terkirim.
  Future<void> send(MessageContent content) async {
    final link = ref.keepAlive(); // tetap terkirim walau ruang chat ditutup
    final temporary = ChatMessage(
      id: 'baru-${_sent++}',
      mine: true,
      content: content,
      sentAt: DateTime.now(),
    );
    state = AsyncData([...state.requireValue, temporary]);
    try {
      final saved = ChatMessage.fromJson(
        await _api.post('/conversations/$id/messages', switch (content) {
          TextContent(:final text) => {'type': 'TEXT', 'text': text},
          ImageContent(:final file) => {
            'type': 'IMAGE',
            'imageUrl': await _api.upload(file!, 'chat'),
          },
          ScheduleContent(:final offer) => {
            'type': 'SCHEDULE',
            'schedule': {
              'title': offer.title,
              'date': offer.date,
              'hours': offer.hours,
              'place': offer.place,
            },
          },
        }) as Map<String, dynamic>,
      );
      _update(
        (messages) => [
          for (final message in messages)
            if (message.id == temporary.id)
              // foto yang baru dikirim tetap memakai gambar di HP, tidak perlu diunduh lagi
              ChatMessage(id: saved.id, mine: true, content: content, sentAt: saved.sentAt)
            else if (message.id != saved.id) // sudah lebih dulu datang lewat poll
              message,
        ],
      );
    } on Exception {
      _update(
        (messages) => [
          for (final message in messages)
            if (message.id != temporary.id) message,
        ],
      );
      rethrow;
    } finally {
      link.close();
    }
  }

  /// Kosongkan percakapan di HP ini.
  void clear() {
    final messages = state.value;
    if (messages == null || messages.isEmpty) return;
    _threads._clear(id, messages.last);
    state = const AsyncData([]);
  }

  void _update(List<ChatMessage> Function(List<ChatMessage> messages) change) {
    if (!ref.mounted) return;
    if (state.value case final messages?) state = AsyncData(change(messages));
  }
}
