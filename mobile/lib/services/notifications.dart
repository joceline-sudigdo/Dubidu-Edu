import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification.dart';
import 'api_client.dart';
import 'parent_home.dart';
import 'session.dart';

/// Notifikasi terbaru, dimuat ulang setiap halamannya dibuka.
final notificationsProvider =
    AsyncNotifierProvider.autoDispose<NotificationsNotifier, List<AppNotification>>(
      NotificationsNotifier.new,
      retry: (_, _) => null,
    );

class NotificationsNotifier extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final data = await ref.watch(apiProvider).get('/notifications');
    return [
      for (final item in data['items'] as List)
        AppNotification.fromJson(item as Map<String, dynamic>),
    ];
  }

  void markRead(AppNotification notification) {
    if (!notification.unread) return;
    _markRead((other) => other.id == notification.id, '/notifications/${notification.id}/read');
  }

  void markAllRead() => _markRead((_) => true, '/notifications/read-all');

  void _markRead(bool Function(AppNotification) matches, String path) {
    final items = [for (final item in state.requireValue) matches(item) ? item.asRead() : item];
    state = AsyncData(items);
    // titik merah di lonceng beranda ikut hilang
    if (ref.read(sessionProvider)?.role == UserRole.parent) {
      ref
          .read(parentHomeProvider.notifier)
          .setUnread(items.where((notification) => notification.unread).length);
    }
    // gagal terkirim → muncul lagi sebagai belum dibaca saat dimuat ulang
    unawaited(ref.read(apiProvider).post(path, const {}).then((_) {}, onError: (_) {}));
  }
}
