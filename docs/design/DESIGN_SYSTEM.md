# Design system

Authoritative design-system index for Indie Frequency. Design tokens live in `lib/app/theme/` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_radii.dart`, `app_theme.dart`); motion helpers live in `lib/app/motion/app_motion.dart`.

## Dual-Theme Architecture (Confirmed)

Both **Dark** and **Light** modes are first-class design systems with equivalent visual quality, WCAG accessibility, and component coverage, supporting system appearance plus a user-selectable theme preference:

1. **Dark Theme — Nocturnal Acid-Lime** (official Figma palette; see [Figma design baseline](../FIGMA_DESIGN_SYSTEM.md)):
   - Background `#121412`, Surface `#252B25`, Raised surface `#3A4139`, Border `#303730`, Primary accent `#B8F36B`, Primary text `#F1F0E8`, Secondary text `#B3B8AF`, Image overlay base `#080A08`.
2. **Light Theme — Warm Editorial** (implemented palette; see [Design System V2](DESIGN_SYSTEM_V2.md)):
   - Background `#F3EAE3`, Surface `#FFFAF6`, Elevated `#FFFFFF`, Border `#E2D5CC`, Primary `#C52E3E`, Pressed/Error `#7F0304`, Subtle `#F3DDE0`, Primary text `#17171D`, Secondary text `#75645F`.

> **Current implementation contradiction:** `lib/app/theme/app_theme.dart` currently implements `AppTheme.light` (`ThemeMode.light`) only—`AppTheme.dark` and user theme switching are not implemented yet, and `AppColors.home*` aliases currently resolve to Warm Editorial light tokens. Additionally, several Warm Editorial combinations in code fail WCAG AA contrast (`#C52E3E` on `#F3DDE0` at 4.23:1, `#C52E3E` on dark photo scrim at 3.36:1, `#D5A441` warning on `#F3EAE3` at 1.92:1) and require remediation without inventing unapproved brand colors.

## Navigation, Typography & Shared Primitives

- **Bottom navigation (`AppBottomNav`):** Standardized on **five primary tabs**: **Home**, **Community**, **Discover**, **Concerts**, and **Profile**.
- **Typography:** Oswald for editorial/display headings and Space Grotesk for UI/body copy (`lib/app/theme/app_typography.dart`).
- **Spacing & Radii:** `AppSpacing` (`4, 8, 12, 16, 20, 24, 32, 40, 48, 64`), `AppRadii` (`0, 6, 10, 14, 20, 999`).
- **Shared widgets:** `AppBottomNav`, `AppSurfaceCard`, `AppAvatar`, `AppFilterChip`, `AppLoadingImage`, `AppLoadingScreen`, `AppSkeleton`, and `AppPressScale` / `AnimatedAppButton`.

## Unresolved Design Decisions (`NEEDS CONFIRMATION`)

- **Theme-preference control & dark/light parity specs:** Placement/UX of the user theme switcher, Light-mode WCAG contrast remediation adjustments, and Dark-mode status/semantic token equivalents beyond Figma's core palette (`NEEDS CONFIRMATION`).
- **Adaptive layout & tablet/landscape breakpoints:** Replacing the current 430 px `ConstrainedBox` cap in `lib/main.dart` with adaptive iOS/Android window-size layouts (`NEEDS CONFIRMATION`).
- **Figma measurements:** Exact per-frame measurements and prototype transitions across all 81 frames; see [Figma reference](FIGMA_REFERENCE.md) and [Figma design baseline](../FIGMA_DESIGN_SYSTEM.md).
