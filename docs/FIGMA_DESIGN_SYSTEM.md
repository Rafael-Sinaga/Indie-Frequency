# Figma design system — Nocturnal Acid-Lime dark baseline

> **Role in dual-theme system:** This baseline documents the **Dark Theme (Nocturnal Acid-Lime)** from the official Figma file (`Colour pallete` `2:2` / `3:8` and `Page 3` `2:6`), confirmed as a first-class system alongside **Light Theme (Warm Editorial)** ([DESIGN_SYSTEM_V2.md](design/DESIGN_SYSTEM_V2.md)). See [Design system](design/DESIGN_SYSTEM.md).
> **Note:** Earlier passes lacked Figma MCP access and `INDIE_FREQUENCY_FIGMA_AUDIT.md`. Core palette values (`#121412`, `#252B25`, `#B8F36B`, `#F1F0E8`) have since been confirmed via Figma MCP `2:2` (`3:8`); per-node measurements across all 81 frames remain `NEEDS CONFIRMATION` where unextracted.

## Color palette

Figma `Colour pallete` and dark-baseline tokens (originally mapped to `AppColors.home*` before the 2026-11-26 light-theme pass reassigned `home*` to Warm Editorial):

| Role | Value | Intended Dark Token |
|---|---|---|
| Background | `#121412` | `homeBackground` (currently light `#F3EAE3` in code) |
| Surface | `#252B25` | `homeSurface` (currently light `#FFFAF6` in code) |
| Border | `#303730` | `homeBorder` (currently light `#E2D5CC` in code) |
| Primary accent | `#B8F36B` | `homeAccent` (currently light `#C52E3E` in code) |
| Primary text | `#F1F0E8` | `homePrimaryText` (currently light `#17171D` in code) |
| Secondary text | `#B3B8AF` | `homeSecondaryText` (currently light `#75645F` in code) |
| Raised surface | `#3A4139` | `homeRaisedSurface` (currently light `#FFFFFF` in code) |
| Image overlay base | `#080A08` | `homeOverlay` (currently `#D9F3EAE3` in code) |

> **Current code contradiction:** `lib/app/theme/app_theme.dart` currently implements `AppTheme.light` (`ThemeMode.light`) only, and `AppColors.home*` tokens currently resolve to Warm Editorial light hexes. Error-state color `#B3261E` in earlier docs vs. `#7F0304` (`AppColors.error` in Light) and Dark theme semantic status tokens remain `NEEDS CONFIRMATION`.

## Typography and layout tokens

- Display family: Oswald; body/UI family: Space Grotesk (as stated in the supplied brief and used by the Flutter theme).
- Exact family assignments are verified by the brief: Oswald for editorial/display, Space Grotesk for UI/body, Inter only in rare isolated cases. Exact sizes, weights, line heights, and tracking are `NEEDS CONFIRMATION` per screen; Flutter defaults in `lib/app/theme/app_typography.dart` are not a substitute for unavailable frame measurements.
- Flutter spacing constants: 4, 8, 12, 16, 24, 32, and 48 px (`AppSpacing`).
- Home web layout has a 430 px maximum content width; the primary design baseline of 393 × 852 px comes from the task brief, not verified frame metadata.
- Button baseline in the shared theme: minimum 48 × 48 px, 12 px radius. Individual screens can override it.

## Pending Figma extraction

The supplied brief reports three Figma pages (Moodboard, Colour pallete, Page 3), 81 application frames, 6,724 nodes, 178 image-fill placements, and 27 unique image hashes. These are user-supplied inventory facts, not independently inspected counts. Exact per-frame typography, spacing/radius variants, component properties, image hashes/crops, responsive constraints, states, shadows, and prototype transitions: `NEEDS CONFIRMATION` until the audit document or Figma MCP is available. See [Figma access record](design/FIGMA_REFERENCE.md).
