import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// [link] = halaman yang dibuka saat diketuk, misalnya `/chat/abc`.
typedef PushMessage = ({String title, String body, String? link});

/// Diganti di pengujian.
final pushMessengerProvider = Provider<PushMessenger>((ref) => FirebasePushMessenger());

/// Layanan push di HP.
abstract interface class PushMessenger {
  /// `false` = push tidak tersedia di perangkat atau build ini.
  Future<bool> start();

  /// Minta izin lalu daftarkan HP ini. ID-nya datang lewat [registered] kalau diizinkan.
  Future<void> register();

  /// HP ini berhenti menerima push.
  Future<void> unregister();

  /// ID perangkat untuk dikirimi push; Firebase bisa menggantinya kapan saja.
  Stream<String> get registered;

  /// Datang saat aplikasi sedang dibuka.
  Stream<PushMessage> get received;

  /// Diketuk dari luar aplikasi.
  Stream<PushMessage> get tapped;

  /// Notifikasi yang membuka aplikasi dari keadaan tertutup.
  Future<PushMessage?> launchMessage();
}

class FirebasePushMessenger implements PushMessenger {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<bool> start() async {
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (kIsWeb || !mobile) return false;
    try {
      await Firebase.initializeApp();
      return true;
    } catch (_) {
      return false; // dibangun tanpa google-services.json
    }
  }

  @override
  Future<void> register() async {
    final settings = await _messaging.requestPermission();
    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized || AuthorizationStatus.provisional:
        await _messaging.register();
      default: // tidak diizinkan
    }
  }

  @override
  Future<void> unregister() => _messaging.unregister();

  @override
  Stream<String> get registered => _messaging.onRegistered;

  @override
  Stream<PushMessage> get received => FirebaseMessaging.onMessage.map(_convert);

  @override
  Stream<PushMessage> get tapped => FirebaseMessaging.onMessageOpenedApp.map(_convert);

  @override
  Future<PushMessage?> launchMessage() async => switch (await _messaging.getInitialMessage()) {
    final message? => _convert(message),
    null => null,
  };

  static PushMessage _convert(RemoteMessage message) => (
    title: message.notification?.title ?? '',
    body: message.notification?.body ?? '',
    link: message.data['link'] as String?,
  );
}
