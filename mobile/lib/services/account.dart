import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plus.dart';
import 'api_client.dart';
import 'session.dart';

typedef AccountInfo = ({
  DateTime joined,
  int sessionsDone,

  /// Sudah mengunggah KTP.
  bool identityOnFile,
  PlusPeriod? plus,
});

/// Data akun untuk halaman profil. Email, HP, dan domisili ikut diperbarui di sesi.
final accountProvider = FutureProvider.autoDispose<AccountInfo>(retry: (_, _) => null, (ref) async {
  ref.watch(sessionProvider.select((session) => session?.id));
  final me = await ref.watch(apiProvider).get('/auth/me');
  final user = me['user'] as Map<String, dynamic>;
  if (Session.fromUser(user) case final session?) ref.read(sessionProvider.notifier).set(session);
  return (
    joined: DateTime.parse(me['stats']['joined'] as String).toLocal(),
    sessionsDone: me['stats']['sessionsDone'] as int,
    identityOnFile: user['ktpUrl'] != null,
    plus: PlusPeriod.values.where((period) => period.code == me['plan']?['plan']).firstOrNull,
  );
});

final accountActionsProvider = Provider(AccountActions.new);

class AccountActions {
  const AccountActions(this._ref);

  final Ref _ref;

  ApiClient get _api => _ref.read(apiProvider);

  void _save(dynamic data) => _ref
      .read(sessionProvider.notifier)
      .set(Session.fromUser(data['user'] as Map<String, dynamic>)!);

  /// Ganti email atau nomor HP; server memeriksa kata sandinya.
  Future<void> changeContact(String contact, String password) async =>
      _save(await _api.post('/auth/change-contact', {'contact': contact, 'password': password}));

  Future<void> changeDomicile(String domicile) async =>
      _save(await _api.patch('/auth/me', {'domicile': domicile}));

  Future<void> changePhoto(XFile photo) async =>
      _save(await _api.patch('/auth/me', {'avatarUrl': await _api.upload(photo, 'avatar')}));

  /// Hapus akun untuk selamanya. Sesi di HP ini belum ditutup.
  Future<void> delete() => _api.delete('/auth/me', body: {'confirm': 'HAPUS'});
}

/// Pilihan notifikasi. Nama sama dengan di server.
enum NotificationSetting { notifPush, notifChat, notifReport, notifPromo }

final settingsProvider =
    AsyncNotifierProvider.autoDispose<SettingsNotifier, Map<NotificationSetting, bool>>(
      SettingsNotifier.new,
      retry: (_, _) => null,
    );

class SettingsNotifier extends AsyncNotifier<Map<NotificationSetting, bool>> {
  @override
  Future<Map<NotificationSetting, bool>> build() async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final data = await ref.watch(apiProvider).get('/auth/me/settings');
    return {for (final setting in NotificationSetting.values) setting: data[setting.name] as bool};
  }

  /// Langsung berubah di layar, lalu dikembalikan kalau gagal tersimpan.
  Future<void> toggle(NotificationSetting setting, {required bool on}) async {
    final link = ref.keepAlive();
    _set(setting, on);
    try {
      await ref.read(apiProvider).patch('/auth/me/settings', {setting.name: on});
    } on Exception {
      _set(setting, !on);
      rethrow;
    } finally {
      link.close();
    }
  }

  void _set(NotificationSetting setting, bool on) =>
      state = AsyncData({...state.requireValue, setting: on});
}
