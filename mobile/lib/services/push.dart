import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../router/app_router.dart';
import '../router/open_link.dart';
import 'api_client.dart';
import 'chat.dart';
import 'notifications.dart';
import 'parent_home.dart';
import 'push_messenger.dart';
import 'session.dart';
import 'teacher_home.dart';

/// Push yang datang saat aplikasi dibuka, tampil sebagai banner. `null` = tidak ada.
final pushBannerProvider = NotifierProvider<PushBannerNotifier, PushMessage?>(
  PushBannerNotifier.new,
);

class PushBannerNotifier extends Notifier<PushMessage?> {
  @override
  PushMessage? build() => null;

  void show(PushMessage message) => state = message;

  void hide() => state = null;
}

final pushProvider = Provider<PushService>((ref) {
  final service = PushService(ref);
  ref.onDispose(service.dispose);
  return service;
});

/// Mendaftarkan HP ini ke akun yang sedang masuk dan membuka halaman dari notifikasinya.
class PushService {
  PushService(this._ref);

  final Ref _ref;
  final List<StreamSubscription<void>> _subscriptions = [];
  bool _available = false;

  /// ID perangkat yang terdaftar di server.
  String? _deviceId;

  /// Daftar dan berhenti dikerjakan berurutan supaya keluar lalu langsung masuk tidak bertabrakan.
  Future<void> _queue = Future.value();

  PushMessenger get _messenger => _ref.read(pushMessengerProvider);

  /// Dipanggil sekali saat aplikasi dibuka.
  Future<void> start() async {
    if (_available || !await _messenger.start()) return;
    _available = true;
    _subscriptions.addAll([
      _messenger.registered.listen((deviceId) => unawaited(_save(deviceId))),
      _messenger.received.listen(_receive),
      _messenger.tapped.listen(open),
    ]);
    // masuk → daftar; sesi berakhir → HP ini berhenti menerima kabar akun itu
    _ref.listen(sessionProvider.select((session) => session?.id), (previous, id) {
      if (id == null) _deviceId = null;
      _enqueue(id != null ? _messenger.register : _messenger.unregister);
    });
    if (_ref.read(sessionProvider) != null) _enqueue(_messenger.register);
    if (await _messenger.launchMessage() case final message?) open(message);
  }

  /// Hapus HP ini dari akun di server. Dipanggil sebelum keluar, selagi tokennya masih berlaku.
  Future<void> unregister() async {
    final deviceId = _deviceId;
    if (deviceId == null) return;
    _deviceId = null;
    try {
      await _ref
          .read(apiProvider)
          .delete('/auth/devices', body: {'token': deviceId})
          .timeout(const Duration(seconds: 5)); // koneksi buruk tidak menahan tombol keluar
    } catch (_) {
      // push tetap dimatikan dari HP, lalu server menghapusnya begitu kirimannya ditolak
    }
  }

  void open(PushMessage message) {
    final link = message.link;
    if (link == null || !link.startsWith('/')) return;
    final router = _ref.read(routerProvider);
    final delegate = router.routerDelegate;

    void go() {
      final role = _ref.read(sessionProvider)?.role;
      if (role != null) openLink(router, link, role);
    }

    // aplikasi baru dibuka: tunggu layar pembuka selesai, kalau tidak halamannya tertimpa beranda
    bool opening() {
      final path = delegate.currentConfiguration.uri.path;
      return path.isEmpty || path == '/';
    }

    if (!opening()) return go();
    late final VoidCallback listener;
    listener = () {
      if (opening()) return;
      delegate.removeListener(listener);
      scheduleMicrotask(go);
    };
    delegate.addListener(listener);
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }

  // Google Play services tidak ada atau sedang offline → dicoba lagi saat aplikasi dibuka
  void _enqueue(Future<void> Function() task) =>
      _queue = _queue.then((_) => task()).onError((_, _) {});

  Future<void> _save(String deviceId) async {
    if (_ref.read(sessionProvider) == null) return;
    try {
      await _ref.read(apiProvider).post('/auth/devices', {
        'token': deviceId,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      }, retry: true);
      _deviceId = deviceId;
    } catch (_) {
      // dicoba lagi saat aplikasi dibuka
    }
  }

  void _receive(PushMessage message) {
    final session = _ref.read(sessionProvider);
    if (session == null) return;
    _ref.invalidate(notificationsProvider);
    // hanya halaman yang sudah dimuat yang perlu diperbarui
    switch (session.role) {
      case UserRole.parent when _ref.read(parentHomeProvider.exists):
        if (_ref.read(parentHomeProvider).value case final home?) {
          _ref.read(parentHomeProvider.notifier).setUnread(home.unread + 1);
        }
      case UserRole.teacher when _ref.read(teacherHomeProvider.exists):
        if (_ref.read(teacherHomeProvider).value case final home?) {
          _ref.read(teacherHomeProvider.notifier).setUnread(home.unread + 1);
        }
      case UserRole.psychologist:
        _ref.invalidate(unreadProvider);
      default:
    }
    if ((message.link?.startsWith('/chat/') ?? false) && _ref.read(chatThreadsProvider.exists)) {
      unawaited(_ref.read(chatThreadsProvider.notifier).refresh().onError((_, _) {}));
    }
    // percakapannya sedang terbuka, pesannya sudah terlihat
    final pages = _ref.read(routerProvider).routerDelegate.currentConfiguration;
    if (pages.isEmpty || pages.last.matchedLocation != message.link) {
      _ref.read(pushBannerProvider.notifier).show(message);
    }
  }
}
