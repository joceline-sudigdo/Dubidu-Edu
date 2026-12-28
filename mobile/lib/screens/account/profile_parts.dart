import 'package:material_ui/material_ui.dart';

import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/tappable.dart';

/// Foto profil sendiri dengan tombol ganti foto.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto(this.session, {super.key, required this.uploading, required this.onChange});

  final Session session;
  final bool uploading;
  final VoidCallback onChange;

  static const size = 96.0;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Avatar(
          name: session.name,
          url: session.avatarUrl,
          size: size,
          ring: Colors.white,
          viewable: true,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Tappable(
            label: 'Ubah foto',
            onTap: uploading ? null : onChange,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: uploading
                  ? const Padding(
                      padding: EdgeInsets.all(7),
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Feather.edit2, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Satu angka di profil.
class ProfileStat extends StatelessWidget {
  const ProfileStat({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
    child: MergeSemantics(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 4,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AppText(
              value,
              style: AppFonts.heading(26, height: 32, color: AppColors.primaryDark),
            ),
          ),
          AppText(label, textAlign: TextAlign.center, variant: AppTextVariant.caption),
        ],
      ),
    ),
  );
}

/// Tautan di kanan judul bagian.
class HeaderLink extends StatelessWidget {
  const HeaderLink(this.label, {super.key, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      child: Row(
        spacing: 5,
        children: [
          if (icon != null) Icon(icon, size: 16, color: AppColors.primary),
          AppText(label, variant: AppTextVariant.link),
        ],
      ),
    ),
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        spacing: 12,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          AppText(label, color: AppColors.textSecondary),
          Expanded(
            // alamat email panjang mengecil, bukan terpotong
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: AppText(value, style: AppFonts.bodyBold(15)),
            ),
          ),
          if (onTap != null) const Icon(Feather.edit2, size: 14, color: AppColors.textSecondary),
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Tappable(onTap: onTap, borderRadius: BorderRadius.circular(8), child: row);
  }
}
