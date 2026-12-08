# Indie Frequency — Design Token Mapping (Phase 1 Specification)

> **Purpose:** Complete 1:1 mapping from existing tokens (`lib/app/theme/*`, Figma `Colour pallete` `2:2` / `Page 3` `2:6`, `DESIGN_SYSTEM_V2.md`) to the proposed **3-layer dual-theme token system**.
> **Rule:** Both **Dark (Nocturnal Acid-Lime)** and **Light (Warm Editorial)** map to the exact same semantic token names. Any value not directly observed in Figma or current code is explicitly flagged as **Proposed** or **`NEEDS CONFIRMATION`**.

---

## 1. Color Token Mapping (Existing → Proposed Semantic → Dark & Light)

### 1.1 Surfaces, Canvas & Borders

| Proposed Semantic Token (`IFThemeColors` / `ColorScheme`) | Existing Flutter Token(s) | Dark Value (Nocturnal Acid-Lime) | Light Value (Warm Editorial) | Status / Notes |
|---|---|---|---|---|
| `backgroundCanvas` / `colorScheme.surface` (scaffold) | `AppColors.background`, `canvas`, `homeBackground` | `#121412` (`nocturne950`) | `#F3EAE3` (`warm100`) | **Verified** (Figma `2:2` / Code) |
| `surfaceCard` / `colorScheme.surfaceContainerLow` | `AppColors.surface`, `homeSurface` | `#252B25` (`nocturne900`) | `#FFFAF6` (`lightSurface`) | **Verified** (Figma `2:2` / Code) |
| `surfaceNested` / `colorScheme.surfaceContainer` | *(Missing in Light; `#303A30` in Figma Community)* | `#303A30` (`nocturne850`) | `#EBE0D7` *(Proposed)* or `#F3EAE3` | **Proposed** Light nested surface (`NEEDS CONFIRMATION`) |
| `surfaceElevated` / `colorScheme.surfaceContainerHigh` | `AppColors.elevated`, `homeRaisedSurface` | `#3A4139` (`nocturne800`) | `#FFFFFF` (`lightElevated`) | **Verified** (Figma `FIGMA_DESIGN_SYSTEM` / Code) |
| `borderSubtle` / `colorScheme.outlineVariant` | `AppColors.border`, `outline`, `homeBorder`, `homeNavigationBorder` | `#303730` (`nocturneBorderCard`) | `#E2D5CC` (`lightBorder`) | **Verified** (Figma `72:778` / Code; unifies `#2D362F` & `#303730` in Dark) |
| `borderStrong` / `colorScheme.outline` | *(None — currently `border` reused)* | `#3A4139` (`nocturne800`) | `#C8B6AC` (`warm400`) | **Proposed** using existing primitives |

### 1.2 Text & Iconography

| Proposed Semantic Token | Existing Flutter Token(s) | Dark Value (Nocturnal Acid-Lime) | Light Value (Warm Editorial) | Contrast vs. Surface |
|---|---|---|---|---|
| `textPrimary` / `colorScheme.onSurface` | `AppColors.primaryText`, `ink`, `homePrimaryText` | `#F1F0E8` (`creamText100`) | `#17171D` (`ink950`) | Dark `16.19:1` / Light `15.03:1` (AAA) |
| `textSecondary` / `colorScheme.onSurfaceVariant` | `AppColors.secondaryText`, `mutedInk`, `homeSecondaryText` | `#B3B8AF` (`sageText300`) | `#75645F` (`warm900`) | Dark `7.16:1` (on `#252B25`) / Light `4.72:1` (on `#F3EAE3`) (AA) |
| `textDisabled` | `AppColors.disabledText` *(currently identical to `warm900`)* | `#788074` *(Proposed)* | `#A18E87` (`warm700`) | **Proposed** distinct disabled tone (`warm700` exists in `AppColors`) |
| `textOnMedia` *(Always over dark image scrim)* | Hardcoded `Color(0xFFFFFAF6)` across 4 screens | `#F1F0E8` (`creamText100`) | `#FFFAF6` (`lightSurface`) | `15.52:1` over `0xD1000000` scrim |

### 1.3 Brand Accents & Interactive States

| Proposed Semantic Token | Existing Flutter Token(s) | Dark Value (Nocturnal Acid-Lime) | Light Value (Warm Editorial) | Contrast & Fix Notes |
|---|---|---|---|---|
| `accent` / `colorScheme.primary` | `AppColors.primary`, `accent`, `homeAccent` | `#B8F36B` (`acidLime500`) | `#C52E3E` (`red600`) | Dark `11.08:1` on `#252B25`; Light `4.61:1` on `#F3EAE3` |
| `onAccent` / `colorScheme.onPrimary` | `AppColors.warm100` (in `AppTheme`), `homeBackground` (in `ConcertScreen`) | `#121412` (`nocturne950`) | `#FFFAF6` (`lightSurface`) *(Proposed over `#F3EAE3`)* | Dark `14.17:1`; Light `#FFFAF6` improves `#C52E3E` margin slightly vs `#F3EAE3` (`4.61:1`) |
| `accentPressed` | `AppColors.pressed`, `accentDark` | `#9AD64D` *(Proposed)* | `#7F0304` (`red800`) | Light `9.23:1` on `#F3EAE3`; Dark **Proposed** |
| `accentSubtleBg` / `colorScheme.primaryContainer` | `AppColors.subtle`, `brandSubtleLight` | `#1AB8F36B` (10% lime) or `#29B8F36B` (16%) | `#F3DDE0` (`brandSubtleLight`) | Verified Figma `11:240` (`0.10`) / Code |
| `onAccentSubtle` / `colorScheme.onPrimaryContainer` | Currently `AppColors.primary` (`#C52E3E`) -> **FAILS AA** | `#B8F36B` (`acidLime500`) | `#7F0304` (`red800`) *(replaces `#C52E3E`)* | **Fixes Light AA failure:** `#7F0304` on `#F3DDE0` = `8.47:1` (vs `#C52E3E` `4.23:1`) |
| `secondaryAccent` / `colorScheme.secondary` | `AppColors.secondaryAccent`, `blue600` (`blue800` dup) | `NEEDS CONFIRMATION` | `#7187A6` (`blue600`) | Dark secondary accent undecided |
| `onSecondaryAccent` / `colorScheme.onSecondary` | `AppColors.ink950` | `NEEDS CONFIRMATION` | `#17171D` (`ink950`) | Light `4.86:1` |

### 1.4 Semantic Status, Media Scrims & Navigation Tokens

| Proposed Semantic Token | Existing Flutter Token(s) | Dark Value (Nocturnal Acid-Lime) | Light Value (Warm Editorial) | Notes |
|---|---|---|---|---|
| `statusSuccess` | `AppColors.success` | `#63D487` *(Proposed)* | `#3F7250` (`lightSuccess`) | Light `4.74:1` on `#F3EAE3`; Dark **Proposed** (distinct from `#B8F36B`) |
| `onStatusSuccess` | *(Missing)* | `#121412` | `#FFFAF6` | High-contrast on-fill |
| `statusWarningBg` | `AppColors.warning` | `#E8BA55` *(Proposed)* | `#D5A441` (`lightWarningBg`) | Light `#D5A441` on `#F3EAE3` is `1.92:1` — **use only as badge fill with `ink950` (`7.83:1`)** |
| `onStatusWarningBg` | *(Missing)* | `#121412` | `#17171D` (`ink950`) | Required for WCAG AA |
| `statusWarningText` | *(Missing)* | `#E8BA55` *(Proposed)* | `#7D5600` *(Proposed)* | **Proposed** inline warning text on Light (`NEEDS CONFIRMATION`) |
| `statusError` / `colorScheme.error` | `AppColors.error` (`#7F0304`); `#B3261E` in `FIGMA_DESIGN_SYSTEM.md` | `#F26D6D` *(Proposed)* — `#B3261E` fails AA on `#121412` | `#7F0304` (`red800`) | Light `9.23:1`; Dark `#F26D6D` **Proposed** (`NEEDS CONFIRMATION`) |
| `onStatusError` / `colorScheme.onError` | `AppColors.warm100` | `#121412` *(with `#F26D6D`)* | `#FFFAF6` | High-contrast on-fill |
| `scrimMediaTop` | Hardcoded `Color(0x00000000)` / `Color(0xb8000000)` | `#00080A08` | `#00000000` | Over photo headers |
| `scrimMediaBottom` | Hardcoded `Color(0xD1000000)` | `#FA080A08` (98% per Figma `11:23`) | `#D1000000` | Always pair with `textOnMedia`, never `accent` in Light! |
| `scrimLightBottom` | `AppColors.artworkScrim` (`#D9F3EAE3`), `0xEAF3EAE3` (`concert_screen.dart:873`) | `#EB121412` | `#EAF3EAE3` | Used only when `textPrimary` sits on bottom fade |
| `navBarBg` | `AppColors.homeSurface` | `#252B25` | `#FFFAF6` | Verified Figma `11:240` / Code |
| `navBarBorder` | `AppColors.homeNavigationBorder` | `#2D362F` | `#E2D5CC` | Verified Figma `11:240` / Code |
| `navPillBg` | `homeAccent.withValues(alpha: 0.10)` | `#1AB8F36B` | `#F3DDE0` (`brandSubtleLight`) | Verified |
| `navActiveFg` | `AppColors.primary` (icon) + `homePrimaryText` (label) | `#B8F36B` | `#7F0304` *(Proposed icon+label)* or `#C52E3E` icon / `#17171D` label | Light `#7F0304` clears AAA (`10.2:1`) on `#FFFAF6` |
| `navInactiveFg` | `AppColors.homeSecondaryText` | `#B3B8AF` | `#75645F` | Verified Figma `11:240` / Code |

---

## 2. Hardcoded Feature Colors Requiring Migration

| Location | Hardcoded Value | Replace With Proposed Semantic Token |
|---|---|---|
| `story_viewer_screen.dart:77,92,120-123,150-151,170-214` | `Colors.black`, `Color(0xff342b31)`, `Colors.white38`, `Colors.white70`, `Colors.redAccent`, `Color(0xfffffaf6)` | `nocturne950` / `scrimMediaTop/Bottom`, `textOnMedia`, `accent` (or dedicated media-overlay theme) |
| `home_screen.dart:358-359,400,409,599,617,626,932,948,959,968,977` | `Color(0x66000000)`, `Color(0xD1000000)`, `Color(0xFFFFFAF6)`, `AppColors.homeAccent` on dark scrim | `scrimMediaTop/Bottom`, `textOnMedia` (fixes `3.36:1` `LIHAT DETAIL` fail) |
| `discover_screen.dart:632,652,1901,1940,1947,2121,2139,2148` | `Color(0xFFE1E5D8)`, `Color(0xFFE4E8EF)`, `Color(0xD1000000)`, `Color(0xFFFFFAF6)` | `surfaceNested` / `accentSubtleBg` (avatar chips), `scrimMediaBottom`, `textOnMedia` |
| `artist_detail_screen.dart:319,334,343` | `Color(0xD1000000)`, `Color(0xFFFFFAF6)` | `scrimMediaBottom`, `textOnMedia` |
| `concert_screen.dart:873` | `Color(0x00F3EAE3)`, `Color(0xEAF3EAE3)` | `scrimLightBottom` (or `scrimMediaBottom` + `textOnMedia` to match Figma Dark) |
| `welcome_screen.dart:137` | `Color(0x40F3EAE3)` | Theme-aware hero scrim token (`scrimHeroFade`) |
| `community_feed_screen.dart:925,932` | `Color(0xD1000000)`, `Color(0xFFFFFAF6)` | `scrimMediaBottom`, `textOnMedia` |

---

## 3. Typography, Spacing & Radii Token Mapping

| Category | Existing Code (`lib/app/theme/*`) | Proposed Token | Notes |
|---|---|---|---|
| **Typography** | `AppTypography.textTheme` (only 11 slots; bypassed 122 times) | `AppTypography.textTheme` + `IFTextStyles` (`eyebrow`, `cardEditorialTitle`, `statNumber`) | Eliminate inline `GoogleFonts.*` calls; raise `labelMedium` from `10` to `11` (`ios.md` 11 pt floor) |
| **Spacing** | `AppSpacing` (`4, 8, 12, 16, 20, 24, 32, 40, 48, 64`) | Keep `IFSpacing` (`AppSpacing`) as-is | Replace ad-hoc `6, 10, 14, 18, 22, 27, 28` paddings with scale tokens |
| **Radii** | `AppRadii` (`0, 6, 10, 14, 20, 999`) | Add `sm = 8` and `lg = 12` to `IFRadii` | Current code uses `8` and `12` heavily while `AppRadii` skips them (`6 -> 10 -> 14`) |
| **Icons** | Mixed SVG (hardcoded `#75645F`, `#E04452`, `#C52E3E`) + Material + `Icons.ios_share_outlined` | Monochrome SVG glyphs (`currentColor` tinted via `ColorFilter`) + `Icons.adaptive.share` | Fix `tickets.svg` (remove baked `#FFFAF6`/`#E2D5CC` circle; unify 2 px stroke); delete duplicate `share-discovery/feed` & unused `nav-glow*.svg` |
