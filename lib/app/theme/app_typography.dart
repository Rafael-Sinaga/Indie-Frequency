import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static final TextTheme textTheme =
      GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.oswald(
          fontSize: 57,
          height: 1.12,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.5,
          color: AppColors.homePrimaryText,
        ),
        headlineLarge: GoogleFonts.oswald(
          fontSize: 32,
          height: 1.2,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: AppColors.homePrimaryText,
        ),
        headlineMedium: GoogleFonts.oswald(
          fontSize: 28,
          height: 1.25,
          fontWeight: FontWeight.w600,
          color: AppColors.homePrimaryText,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          fontSize: 22,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: AppColors.homePrimaryText,
        ),
        titleMedium: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w600,
          color: AppColors.homePrimaryText,
        ),
        bodyLarge: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          height: 1.5,
          color: AppColors.homePrimaryText,
        ),
        bodyMedium: GoogleFonts.spaceGrotesk(
          fontSize: 14,
          height: 1.45,
          color: AppColors.homeSecondaryText,
        ),
        labelLarge: GoogleFonts.spaceGrotesk(
          fontSize: 14,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: AppColors.homePrimaryText,
        ),
      );
}
