import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

enum AppTextVariant { title, subtitle, label, body, caption, link }

/// Teks dengan gaya baku aplikasi. [style] menimpa gaya dari [variant].
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.variant = AppTextVariant.body,
    this.color,
    this.style,
    this.textAlign,
    this.maxLines,
  });

  final String data;
  final AppTextVariant variant;
  final Color? color;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      data,
      style: _base(variant).copyWith(color: color).merge(style),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }

  static TextStyle _base(AppTextVariant variant) => switch (variant) {
    AppTextVariant.title => AppFonts.heading(30, height: 38).copyWith(letterSpacing: -0.5),
    AppTextVariant.subtitle => AppFonts.bodyBold(15, height: 23, color: AppColors.textSecondary),
    AppTextVariant.label => AppFonts.bodyBold(16, height: 22),
    AppTextVariant.body => AppFonts.body(15, height: 22),
    AppTextVariant.caption => AppFonts.body(13, height: 18, color: AppColors.textSecondary),
    AppTextVariant.link => AppFonts.bodyBold(15, height: 22, color: AppColors.primary),
  };
}
