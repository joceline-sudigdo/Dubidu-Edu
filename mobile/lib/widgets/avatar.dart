import 'package:material_ui/material_ui.dart';

import '../data/demo_photos.dart';
import '../models/registration.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'image_viewer.dart';
import 'tappable.dart';

/// Foto profil bulat. Tanpa foto: inisial dengan warna yang tetap untuk tiap nama.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.name,
    this.url,
    this.size = 44,
    this.ring,
    this.viewable = false,
  });

  final String name;

  /// Foto yang diunggah orangnya.
  final String? url;
  final double size;

  /// Warna garis tepi.
  final Color? ring;

  /// Ketuk untuk melihat ukuran penuh.
  final bool viewable;

  static const _palette = [
    AppColors.primary,
    AppColors.green,
    AppColors.red,
    AppColors.yellow,
    AppColors.primaryDark,
  ];

  static final _prefix = RegExp(r'^(Kak|Dr\.|Bunda|Mama|Papi|Mami)\s+', caseSensitive: false);

  String get _initials => name
      .replaceFirst(_prefix, '')
      .split(' ')
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word.characters.first)
      .join()
      .toUpperCase();

  ImageProvider? get _image {
    if (url case final url? when url.isNotEmpty) return NetworkImage(url);
    final asset = demoPhotoFor(name);
    return asset == null ? null : AssetImage(asset);
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final initials = Center(
      child: AppText(_initials, style: AppFonts.bodyBold(size * 0.36, color: Colors.white)),
    );
    final avatar = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring == null ? 0 : 3),
      decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
      child: ClipOval(
        child: ColoredBox(
          color: _palette[name.codeUnits.fold(0, (sum, code) => sum + code) % _palette.length],
          child: image == null
              ? initials
              : Image(
                  image: image,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  // foto tidak bisa dimuat → kembali ke inisial
                  errorBuilder: (_, _, _) => initials,
                ),
        ),
      ),
    );
    if (!viewable || image == null) return ExcludeSemantics(child: avatar);
    return Tappable(
      label: 'Foto $name',
      borderRadius: BorderRadius.circular(size / 2),
      onTap: () => showImages(context, [image]),
      child: avatar,
    );
  }
}

/// Anak selalu tampil sebagai beruang: pink perempuan, biru laki-laki.
class BearAvatar extends StatelessWidget {
  const BearAvatar({super.key, required this.gender, this.size = 52});

  final Gender gender;
  final double size;

  @override
  Widget build(BuildContext context) {
    final file = gender == Gender.male ? 'child-boy' : 'child-girl';
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: ClipOval(child: Image.asset('assets/images/mascot/$file.png', fit: BoxFit.cover)),
      ),
    );
  }
}
