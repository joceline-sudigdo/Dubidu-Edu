import 'package:material_ui/material_ui.dart';

import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/image_viewer.dart';
import '../../widgets/tappable.dart';

/// Foto postingan yang digeser kiri-kanan; ketuk untuk melihat ukuran penuh.
class PhotoCarousel extends StatefulWidget {
  const PhotoCarousel({super.key, required this.photos, required this.height});

  final List<String> photos;
  final double height;

  @override
  State<PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<PhotoCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = [for (final photo in widget.photos) NetworkImage(photo)];
    final many = images.length > 1;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: widget.height,
            child: Stack(
              children: [
                PageView(
                  controller: _controller,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: [
                    for (final (i, image) in images.indexed)
                      Tappable(
                        label: 'Lihat foto ${i + 1}',
                        borderRadius: BorderRadius.zero,
                        onTap: () => showImages(context, images, index: i),
                        child: ColoredBox(
                          color: AppColors.primarySoft,
                          child: Image(
                            image: image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Feather.image, size: 40, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                  ],
                ),
                if (many)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0x9922324A),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: AppText(
                        '${_page + 1}/${images.length}',
                        style: AppFonts.bodyBold(12, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (many)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < images.length; i++)
                  Tappable(
                    label: 'Foto ${i + 1}',
                    onTap: () => _controller.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page ? AppColors.primary : AppColors.disabled,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
