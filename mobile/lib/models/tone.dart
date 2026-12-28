import 'dart:ui';

import '../theme/app_theme.dart';

/// Pasangan warna untuk label dan kartu.
enum Tone {
  blue(AppColors.primarySoft, AppColors.primaryDark, AppColors.primary, AppColors.blueMid),
  green(AppColors.greenSoft, AppColors.green, AppColors.green, Color(0xFFCFE2D5)),
  red(AppColors.redSoft, AppColors.red, AppColors.red, Color(0xFFF3CFCC)),
  yellow(AppColors.yellowSoft, AppColors.yellowDark, AppColors.yellow, Color(0xFFF6E2AE)),
  gray(
    AppColors.inputBackground,
    AppColors.textSecondary,
    AppColors.textSecondary,
    AppColors.border,
  );

  const Tone(this.background, this.foreground, this.solid, this.edge);

  /// Nama warna dari server.
  static Tone fromJson(Object? json) => values.asNameMap()[json] ?? gray;

  final Color background;
  final Color foreground;
  final Color solid;
  final Color edge;
}
