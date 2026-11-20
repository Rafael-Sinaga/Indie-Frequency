import 'package:flutter/material.dart';

abstract final class AppColors {
  // Compatibility aliases for Material components; keep one dark palette.
  static const ink = homePrimaryText;
  static const mutedInk = homeSecondaryText;
  static const canvas = homeBackground;
  static const surface = homeSurface;
  static const accent = homeAccent;
  static const accentDark = homeAccent;
  static const outline = homeBorder;
  static const error = Color(0xFFB3261E);

  static const homeBackground = Color(0xFF121412);
  static const homeSurface = Color(0xFF252B25);
  static const homeRaisedSurface = Color(0xFF3A4139);
  static const homeAccent = Color(0xFFB8F36B);
  static const homePrimaryText = Color(0xFFF1F0E8);
  static const homeSecondaryText = Color(0xFFB3B8AF);
  static const homeBorder = Color(0xFF303730);
  static const homeOverlay = Color(0xFF080A08);
  static const homeNavigationBorder = Color(0xFF2D362F);
}
