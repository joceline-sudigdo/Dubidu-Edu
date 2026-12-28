import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Banner beranda: foto dengan gradasi biru di bawah dan tombol "Mulai cari".
class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.title,
    this.subtitle,
    required this.image,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final ImageProvider image;
  final VoidCallback onTap;

  static final _radius = BorderRadius.circular(AppRadius.lg);

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      borderRadius: _radius,
      child: Container(
        constraints: const BoxConstraints(minHeight: 190),
        alignment: Alignment.bottomCenter,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: _radius,
          image: DecorationImage(image: image, fit: BoxFit.cover),
          boxShadow: const [
            BoxShadow(color: Color(0x733D7ABD), offset: Offset(0, 14), blurRadius: 28),
          ],
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 190),
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: _radius,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x003D7ABD), Color(0x8C3D7ABD), Color(0xF23D7ABD)],
              stops: [0.25, 0.6, 1],
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    AppText(title, style: AppFonts.heading(19, height: 26, color: Colors.white)),
                    if (subtitle != null)
                      AppText(subtitle!, style: AppFonts.body(13, height: 18, color: Colors.white)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: AppShadow.soft,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    AppText('Mulai cari', style: AppFonts.bodyBold(15)),
                    const Icon(Feather.arrowRight, size: 18, color: AppColors.text),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
