import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static final TextTheme textTheme =
      GoogleFonts.spaceGroteskTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge: _oswald(48, 52, FontWeight.w700),
        displayMedium: _oswald(40, 44, FontWeight.w700),
        headlineLarge: _oswald(32, 38, FontWeight.w700),
        headlineMedium: _oswald(24, 30, FontWeight.w600),
        headlineSmall: _space(20, 26, FontWeight.w700),
        titleLarge: _space(18, 24, FontWeight.w600),
        bodyLarge: _space(16, 24, FontWeight.w400),
        bodyMedium: _space(
          14,
          21,
          FontWeight.w400,
          color: AppColors.secondaryText,
        ),
        bodySmall: _space(
          12,
          18,
          FontWeight.w400,
          color: AppColors.secondaryText,
        ),
        labelLarge: _space(12, 16, FontWeight.w600),
        labelMedium: _space(10, 14, FontWeight.w700),
      );

  static TextStyle _oswald(double size, double lineHeight, FontWeight weight) =>
      GoogleFonts.oswald(
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        color: AppColors.primaryText,
      );

  static TextStyle _space(
    double size,
    double lineHeight,
    FontWeight weight, {
    Color color = AppColors.primaryText,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color,
  );
}
