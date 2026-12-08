import 'package:flutter/material.dart';

abstract final class AppColors {
  // Warm Editorial Light Theme palette & brand primitives.
  static const ink950 = Color(0xFF17171D);
  static const red900 = Color(0xFF7D1B26);
  static const red800 = Color(0xFFA32331);
  static const red600 = Color(0xFFC52E3E);
  static const crimson = red600;
  static const red500 = Color(0xFFC52E3E);
  static const blue800 = Color(0xFF5D6E82);
  static const blue600 = Color(0xFF78899D);
  static const olive = Color(0xFF6B7034);
  static const warm900 = Color(0xFF75645F);
  static const warm700 = Color(0xFF75645F);
  static const warm400 = Color(0xFFB5A59C);
  static const warm100 = Color(0xFF17171D);
  static const mutedText = Color(0xFF75645F);
  static const lightSurface = Color(0xFFFFFAF6);
  static const lightElevated = Color(0xFFFAF2EC);
  static const lightBorder = Color(0xFFE2D5CC);
  static const brandSubtleLight = Color(0xFFF8E6E8);
  static const artworkScrim = Color(0xD917171D);
  static const artworkScrimTransparent = Color(0x0017171D);

  // Semantic colors (Warm Editorial Light).
  static const background = Color(0xFFF3EAE3);
  static const surface = lightSurface;
  static const elevated = lightElevated;
  static const border = lightBorder;
  static const primaryText = ink950;
  static const secondaryText = warm900;
  static const disabledText = Color(0xFFA89992);
  static const primary = red600;
  static const pressed = red800;
  static const subtle = brandSubtleLight;
  static const secondaryAccent = olive;
  static const success = Color(0xFF2E7D4F);
  static const warning = Color(0xFFB87B14);
  static const error = red600;

  // Compatibility aliases for the existing V1 call sites. Values now resolve
  // to V2 so shared styling migrates together without changing feature logic.
  static const ink = primaryText;
  static const mutedInk = secondaryText;
  static const canvas = background;
  static const accent = primary;
  static const accentDark = pressed;
  static const outline = border;
  static const homeBackground = background;
  static const homeSurface = surface;
  static const homeRaisedSurface = elevated;
  // Compatibility accent uses the contrast-safe primary brand tone.
  static const homeAccent = primary;
  static const homePrimaryText = primaryText;
  static const homeSecondaryText = secondaryText;
  static const homeBorder = border;
  static const homeOverlay = artworkScrim;
  static const homeNavigationBorder = border;
}
