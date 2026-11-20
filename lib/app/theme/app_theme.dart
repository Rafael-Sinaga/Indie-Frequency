import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.homeAccent,
      brightness: Brightness.dark,
      primary: AppColors.homeAccent,
      onPrimary: AppColors.homeBackground,
      secondary: AppColors.homeAccent,
      onSecondary: AppColors.homeBackground,
      surface: AppColors.homeSurface,
      onSurface: AppColors.homePrimaryText,
      error: AppColors.error,
    ),
    scaffoldBackgroundColor: AppColors.homeBackground,
    textTheme: AppTypography.textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.homeBackground,
      foregroundColor: AppColors.homePrimaryText,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: AppColors.homeSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.homeSurface,
      labelStyle: const TextStyle(color: AppColors.homeSecondaryText),
      hintStyle: const TextStyle(color: AppColors.homeSecondaryText),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.homeBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.homeAccent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.homeAccent,
        foregroundColor: AppColors.homeBackground,
        disabledBackgroundColor: AppColors.homeRaisedSurface,
        disabledForegroundColor: AppColors.homeSecondaryText,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.homeAccent),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.homeBorder),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.homeRaisedSurface,
      contentTextStyle: TextStyle(color: AppColors.homePrimaryText),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.homeSurface,
      titleTextStyle: TextStyle(color: AppColors.homePrimaryText),
      contentTextStyle: TextStyle(color: AppColors.homeSecondaryText),
    ),
  );
}
