import 'package:flutter/material.dart';

abstract final class AppColors {
  // Ink and brand primitives.
  static const ink950 = Color(0xFF17171D);
  static const red900 = Color(0xFF480C14);
  static const red800 = Color(0xFF7F0304);
  static const red600 = Color(0xFFC52E3E);
  static const red500 = Color(0xFFE04452);
  static const blue800 = Color(0xFF7187A6);
  static const blue600 = Color(0xFF7187A6);
  static const olive = Color(0xFF78816A);
  static const warm900 = Color(0xFF75645F);
  static const warm700 = Color(0xFFA18E87);
  static const warm400 = Color(0xFFC8B6AC);
  static const warm100 = Color(0xFFF3EAE3);
  static const mutedText = Color(0xFF8D7C75);
  static const lightSurface = Color(0xFFFFFAF6);
  static const lightElevated = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE2D5CC);
  static const brandSubtleLight = Color(0xFFF3DDE0);
  static const artworkScrim = Color(0xD9F3EAE3);
  static const artworkScrimTransparent = Color(0x00F3EAE3);

  // Semantic colors.
  static const background = warm100;
  static const surface = lightSurface;
  static const elevated = lightElevated;
  static const border = lightBorder;
  static const primaryText = ink950;
  static const secondaryText = warm900;
  static const disabledText = warm900;
  static const primary = red600;
  static const pressed = red800;
  static const subtle = brandSubtleLight;
  static const secondaryAccent = blue600;
  static const success = Color(0xFF3F7250);
  static const warning = Color(0xFFD5A441);
  static const error = red800;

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
