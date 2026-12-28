import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// Buka gambar layar penuh; bisa dicubit untuk memperbesar dan digeser kalau lebih dari satu.
Future<void> showImages(BuildContext context, List<ImageProvider> images, {int index = 0}) =>
    showGeneralDialog<void>(
      context: context,
      barrierColor: const Color(0xF50A121E),
      pageBuilder: (context, _, _) => _ImageViewer(images: images, initialIndex: index),
    );

class _ImageViewer extends StatefulWidget {
  const _ImageViewer({required this.images, required this.initialIndex});

  final List<ImageProvider> images;
  final int initialIndex;

  @override
  State<_ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<_ImageViewer> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late int _page = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          PageView(
            controller: _controller,
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              for (final image in widget.images)
                InteractiveViewer(
                  maxScale: 3,
                  child: Center(
                    child: Image(image: image, fit: BoxFit.contain),
                  ),
                ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Tutup',
                    style: IconButton.styleFrom(backgroundColor: Colors.white24),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Feather.x, size: 22, color: Colors.white),
                  ),
                  if (widget.images.length > 1)
                    AppText(
                      '${_page + 1} / ${widget.images.length}',
                      style: AppFonts.bodyBold(14, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
