import 'package:material_ui/material_ui.dart';

import '../models/tone.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Label kecil berbentuk kapsul.
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    this.tone = Tone.gray,
    this.solid = false,
    this.large = false,
    this.expand = false,
    this.icon,
    this.trailingIcon,
    this.background,
    this.onTap,
  });

  final String label;
  final Tone tone;

  /// Latar warna penuh dengan tulisan putih.
  final bool solid;
  final bool large;

  /// Mengisi lebar yang tersedia; tulisan di tengah dan mengecil kalau tidak muat.
  final bool expand;
  final IconData? icon;
  final IconData? trailingIcon;

  /// Menimpa warna latar dari [tone].
  final Color? background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = solid ? Colors.white : tone.foreground;
    Widget glyph(IconData icon) => Icon(icon, size: large ? 16 : 13, color: color);
    final text = AppText(
      label,
      maxLines: 1,
      style: AppFonts.bodyBold(large ? 14 : 12, color: color),
    );
    final pill = Container(
      padding: large
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 9)
          : const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? (solid ? tone.solid : tone.background),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: large ? AppShadow.soft : null,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 5,
        children: [
          if (icon != null) glyph(icon!),
          Flexible(
            child: expand ? FittedBox(fit: BoxFit.scaleDown, child: text) : text,
          ),
          if (trailingIcon != null) glyph(trailingIcon!),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Tappable(onTap: onTap, borderRadius: BorderRadius.circular(AppRadius.pill), child: pill);
  }
}

/// Label sebaris: tampil [max], sisanya jadi "+N".
class TagRow extends StatelessWidget {
  const TagRow(this.tags, {super.key, this.max = 2});

  final List<String> tags;
  final int max;

  static const _tones = [Tone.green, Tone.blue, Tone.red, Tone.yellow];

  @override
  Widget build(BuildContext context) {
    final rest = tags.length - max;
    return Row(
      spacing: 6,
      children: [
        for (final (i, tag) in tags.take(max).indexed)
          Flexible(child: Pill(tag, tone: _tones[i % _tones.length], large: true)),
        if (rest > 0) Pill('+$rest', large: true),
      ],
    );
  }
}
