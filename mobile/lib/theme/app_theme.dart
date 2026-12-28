import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const primary = Color(0xFF3D7ABD);
  static const primaryDark = Color(0xFF1E528A);
  static const primarySoft = Color(0xFFE8F0F9);
  static const background = Color(0xFFFFFFFF);

  static const text = Color(0xFF22324A);
  static const textSecondary = Color(0xFF6B7A90);
  static const textMuted = Color(0xFFA3AEBD);
  static const placeholder = Color(0xFF9AA6B6);

  static const inputBackground = Color(0xFFF2F6FB);
  static const border = Color(0xFFE3EAF3);
  static const disabled = Color(0xFFC5D3E4);

  static const green = Color(0xFF5B8C6A);
  static const greenSoft = Color(0xFFE6F0E9);
  static const yellow = Color(0xFFFFCB4C);
  static const yellowSoft = Color(0xFFFFF5DC);
  static const red = Color(0xFFC93D35);
  static const redSoft = Color(0xFFFBE9E8);
  static const blueSoft = Color(0xFFE1ECF8);
  static const blueMid = Color(0xFFC9DBF0);
  static const surface = Color(0xFFF5F8FC);
  static const yellowDark = Color(0xFF9A6A00);

  static const shadow = Color(0xFF1E528A);
}

abstract final class AppSpacing {
  static const half = 2.0;
  static const one = 4.0;
  static const two = 8.0;
  static const three = 16.0;
  static const four = 24.0;
  static const five = 32.0;
  static const six = 64.0;
}

abstract final class AppRadius {
  static const sm = 12.0;
  static const md = 20.0;
  static const lg = 28.0;
  static const pill = 999.0;
}

abstract final class AppShadow {
  static const soft = [BoxShadow(color: Color(0x1A1E528A), offset: Offset(0, 6), blurRadius: 15)];
  static const clay = [BoxShadow(color: Color(0x1F1E528A), offset: Offset(0, 8), blurRadius: 17)];
  static const button = [
    BoxShadow(color: Color(0x4D3D7ABD), offset: Offset(0, 10), blurRadius: 17),
  ];
}

/// Lebar isi maksimal di layar besar (web, tablet).
const maxContentWidth = 480.0;

/// Gaya huruf. [height] ditulis dalam piksel (tinggi baris), bukan pengali.
abstract final class AppFonts {
  static TextStyle logo(double size, {double? height, Color? color}) =>
      _style('FredokaOne', FontWeight.w400, size, height, color);

  static TextStyle heading(double size, {double? height, Color? color}) =>
      _style('Poppins', FontWeight.w700, size, height, color);

  static TextStyle headingSemiBold(double size, {double? height, Color? color}) =>
      _style('Poppins', FontWeight.w600, size, height, color);

  static TextStyle body(double size, {double? height, Color? color}) =>
      _style('Lato', FontWeight.w400, size, height, color);

  static TextStyle bodyBold(double size, {double? height, Color? color}) =>
      _style('Lato', FontWeight.w700, size, height, color);

  static TextStyle bodyLight(double size, {double? height, Color? color}) =>
      _style('Lato', FontWeight.w300, size, height, color);

  static TextStyle _style(
    String family,
    FontWeight weight,
    double size,
    double? height,
    Color? color,
  ) => TextStyle(
    fontFamily: family,
    fontWeight: weight,
    fontSize: size,
    height: height == null ? null : height / size,
    leadingDistribution: TextLeadingDistribution.even,
    color: color ?? AppColors.text,
  );
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary, surface: AppColors.background)
      .copyWith(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        error: AppColors.red,
        onSurface: AppColors.text,
        outline: AppColors.border,
      );

  return ThemeData(
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Lato',
    // semua layar masuk dari kanan, sama di Android, iOS, dan web
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
