import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Membuka alamat di luar aplikasi. Diganti di pengujian.
final openUrlProvider = Provider<Future<bool> Function(Uri uri)>(
  // browser sungguhan, supaya izin kamera dan mikrofon untuk video call tersedia
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank'),
);

/// `false` kalau tidak ada yang bisa membukanya.
Future<bool> openUrl(WidgetRef ref, Uri uri) async {
  try {
    return await ref.read(openUrlProvider)(uri);
  } catch (_) {
    return false;
  }
}
