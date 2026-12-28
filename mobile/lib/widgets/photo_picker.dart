import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import 'dialogs.dart';
import 'upload_box.dart';

/// Foto dari galeri yang belum diunggah.
typedef PickedPhoto = ({XFile file, ImageProvider image});

/// Pilih foto dari galeri. Foto yang melebihi batas ukuran dilewati dengan pemberitahuan.
Future<List<PickedPhoto>> pickPhotos(BuildContext context, WidgetRef ref, {int limit = 1}) async {
  final List<XFile> files;
  try {
    files = await ref.read(filePickerProvider).photos(limit: limit);
  } catch (_) {
    if (context.mounted) {
      await showAlert(
        context,
        'Galeri belum bisa dibuka',
        'Periksa izin akses foto untuk Dubidu, lalu coba lagi.',
      );
    }
    return const [];
  }
  final photos = <PickedPhoto>[];
  for (final file in files) {
    final bytes = await file.readAsBytes();
    if (bytes.length <= maxUploadBytes) photos.add((file: file, image: MemoryImage(bytes)));
  }
  if (photos.length < files.length && context.mounted) {
    await showAlert(context, 'Foto terlalu besar', 'Ukuran maksimal tiap foto adalah 4 MB.');
  }
  return photos;
}
