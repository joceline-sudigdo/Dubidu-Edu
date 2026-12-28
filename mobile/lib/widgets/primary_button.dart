import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.icon,
    this.leading,
    this.color = AppColors.primary,
    this.height = 56,
  });

  final String title;

  /// `null` = tombol nonaktif.
  final VoidCallback? onPressed;

  /// Ikon di kanan tulisan.
  final IconData? icon;

  /// Ikon di kiri tulisan.
  final Widget? leading;
  final Color color;
  final double height;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  static const _radius = BorderRadius.all(Radius.circular(AppRadius.pill));

  // label lebih panjang dari ini memakai huruf lebih kecil supaya tetap satu baris
  static const _longLabel = 24;

  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final pressed = enabled && _pressed;
    final long = widget.title.length > _longLabel;

    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: pressed ? 0.9 : 1,
        child: Transform.scale(
          scale: pressed ? 0.98 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _radius,
              boxShadow: enabled ? AppShadow.button : null,
            ),
            child: Material(
              color: enabled ? widget.color : AppColors.disabled,
              borderRadius: _radius,
              child: InkWell(
                borderRadius: _radius,
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                onTap: widget.onPressed,
                onHighlightChanged: (value) => setState(() => _pressed = value),
                child: Container(
                  height: widget.height,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      ?widget.leading,
                      Flexible(
                        // tulisan yang tidak muat mengecil, bukan terpotong
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AppText(
                            widget.title,
                            maxLines: 1,
                            style: AppFonts.bodyBold(
                              long ? 15 : 17,
                              height: long ? 19 : 21,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      if (widget.icon != null) Icon(widget.icon, size: 20, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol abu muda untuk pilihan kedua, misalnya "Batal".
class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.color = AppColors.textSecondary,
    this.height = 50,
  });

  final String title;

  /// `null` = tombol nonaktif.
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Tappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              if (icon != null) Icon(icon, size: 18, color: color),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(title, maxLines: 1, style: AppFonts.bodyBold(15, color: color)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
