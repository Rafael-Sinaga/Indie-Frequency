# Indie Frequency — Design System Architecture (Phase 1 Specification)

> **Status:** Phase 1 Read-Only Specification (awaiting approval before implementation).
> **Authoritative Baseline:** Dual first-class themes (**Dark: Nocturnal Acid-Lime** from Figma; **Light: Warm Editorial** from implemented code), **5 persistent bottom-navigation tabs** (`Home, Community, Discover, Concerts, Profile`), **Indonesia-first** music discovery positioning, **adaptive** Flutter iOS + Android targets.
> **Scope Boundary:** Verified facts from code/Figma/docs are explicitly separated from **Proposed Specifications** and **`NEEDS CONFIRMATION`** items. No Flutter source files were modified.

---

## 1. Three-Layer Token Architecture

To eliminate the current flat-token ambiguity (`AppColors.home*` aliases pointing to light values while docs describe dark values, plus 660+ inline `Color(...)` literals), the proposed system separates tokens into three strict layers:

```text
Layer 1: Primitives       (IFColorPrimitives, IFSpacingScale, IFRadiusScale, IFElevationScale, IFMotionScale, IFTypeScale)
        ↓
Layer 2: Semantic Tokens  (Material ColorScheme + IFThemeColors ThemeExtension + TextTheme + IFLayoutTokens)
        ↓
Layer 3: Component Tokens (ThemeData component themes + IFComponentTokens for Buttons, Cards, Inputs, Nav, Chips, Tabs, Sheets)
```

### Design Rules
1. **No raw hexes or `Color(0x...)` in feature widgets.** Screens consume `Theme.of(context).colorScheme`, `context.ifColors` (`IFThemeColors`), and `Theme.of(context).textTheme`.
2. **Dark and Light parity.** Both themes resolve the **exact same semantic keys** (`IFThemeColors` + `ColorScheme`). Theme switching uses `ThemeMode` (`system` / `dark` / `light`) persisted locally.
3. **Brand preservation.** All Dark tokens preserve Figma `Colour pallete` (`2:2`) and `Page 3` (`2:6`). All Light tokens preserve `AppColors` (`lib/app/theme/app_colors.dart`) / `DESIGN_SYSTEM_V2.md`, with targeted **proposed** contrast adjustments clearly flagged.

---

## 2. Layer 1 — Primitive Tokens (Proposed)

### 2.1 Color Primitives

#### Dark Primitives — Nocturnal Acid-Lime (Verified from Figma `2:2`, `11:23`, `11:240`, `72:757`, `305:23`)
| Primitive Name | HEX | Provenance |
|---|---|---|
| `acidLime500` | `#B8F36B` | Verified — Figma `2:2` Accent |
| `acidLime600` *(Proposed pressed/hover)* | `#9AD64D` | **Proposed** — darkened lime for pressed states (unverified in Figma) |
| `acidLimeTint10` | `#1AB8F36B` | Verified — Figma `11:240` (`rgba(184,243,107,0.1)`) active nav pill |
| `acidLimeTint16` *(Proposed chip fill)* | `#29B8F36B` | **Proposed** — chip/badge subtle dark fill |
| `nocturne950` | `#121412` | Verified — Figma `2:2` Background |
| `nocturne900` | `#252B25` | Verified — Figma `2:2` Surface |
| `nocturne850` | `#303A30` | Verified — Figma `305:109` nested attachment surface |
| `nocturne800` | `#3A4139` | Verified — Figma `11:23` border / `FIGMA_DESIGN_SYSTEM.md` raised surface |
| `nocturneBorderNav` | `#2D362F` | Verified — Figma `11:240` navbar top border |
| `nocturneBorderCard` | `#303730` | Verified — Figma `72:778` concert card border |
| `creamText100` | `#F1F0E8` | Verified — Figma `2:2` Text |
| `sageText300` | `#B3B8AF` | Verified — Figma `FIGMA_DESIGN_SYSTEM.md` & `305:23` secondary text |
| `scrimObsidian` | `#080A08` | Verified — Figma `11:23` gradient overlay base |
| `darkError` | `#B3261E` *(or proposed `#F26D6D`)* | **Unresolved** — `#B3261E` noted in `FIGMA_DESIGN_SYSTEM.md`; contrast on `#121412` is only 3.23:1 (`NEEDS CONFIRMATION`, see `DECISIONS_REQUIRED.md`) |
| `darkSuccess` *(Proposed)* | `#63D487` | **Proposed** — high-contrast green distinct from `#B8F36B` accent (`9.68:1` on `#121412`) |
| `darkWarning` *(Proposed)* | `#E8BA55` | **Proposed** — warm amber readable on `#121412` (`10.22:1`) |

#### Light Primitives — Warm Editorial (Verified from `lib/app/theme/app_colors.dart`)
| Primitive Name | HEX | Provenance |
|---|---|---|
| `ink950` | `#17171D` | Verified — `AppColors.ink950` |
| `red900` | `#480C14` | Verified — `AppColors.red900` |
| `red800` | `#7F0304` | Verified — `AppColors.red800` |
| `red600` | `#C52E3E` | Verified — `AppColors.red600` |
| `red500` | `#E04452` | Verified — `AppColors.red500` |
| `brandSubtleLight` | `#F3DDE0` | Verified — `AppColors.brandSubtleLight` |
| `blue600` | `#7187A6` | Verified — `AppColors.blue600` (remove duplicate `blue800`) |
| `olive500` | `#78816A` | Verified — `AppColors.olive` |
| `warm900` | `#75645F` | Verified — `AppColors.warm900` |
| `warm700` | `#A18E87` | Verified — `AppColors.warm700` |
| `warm400` | `#C8B6AC` | Verified — `AppColors.warm400` |
| `warm100` | `#F3EAE3` | Verified — `AppColors.warm100` |
| `mutedText` *(Deprecated)* | `#8D7C75` | Verified unused — fails AA on `#F3EAE3` (`3.36:1`) and `#FFFAF6` (`3.84:1`) |
| `lightSurface` | `#FFFAF6` | Verified — `AppColors.lightSurface` |
| `lightElevated` | `#FFFFFF` | Verified — `AppColors.lightElevated` |
| `lightBorder` | `#E2D5CC` | Verified — `AppColors.lightBorder` |
| `lightSuccess` | `#3F7250` | Verified — `AppColors.success` (`4.74:1` on `#F3EAE3`) |
| `lightWarningBg` | `#D5A441` | Verified — `AppColors.warning` (`7.83:1` with `ink950` foreground; never as text on light) |
| `lightWarningFg` *(Proposed)* | `#7D5600` | **Proposed** — accessible amber text/icon on `#F3EAE3` if inline warning text is needed (`NEEDS CONFIRMATION`) |

### 2.2 Spacing, Radii, Elevation & Motion Primitives (Proposed)
- **Spacing (`IFSpacing`, 4 dp base grid):** `xxs = 4`, `xs = 8`, `sm = 12`, `md = 16`, `mdPlus = 20`, `lg = 24`, `xl = 32`, `xxl = 40`, `xxxl = 48`, `display = 64` (preserves `lib/app/theme/app_spacing.dart`).
- **Radii (`IFRadii`):** `none = 0`, `xs = 6`, `sm = 8` *(added to capture Figma/feature 8 px cards)*, `md = 10`, `lg = 12` *(added for buttons/cards per `FIGMA_DESIGN_SYSTEM.md`)*, `xl = 14`, `xxl = 20`, `navTop = 36` *(only if rounded top bar is kept)*, `full = 999`.
- **Elevation (`IFElevation`):** Tonal surface stepping (`background -> surface -> elevated`) + 1 px borders rather than drop shadows (matching both Figma and Warm Editorial); `level0 = 0`, `level1 = 1`, `level2 = 3` (sheets/dialogs).
- **Motion (`IFMotion`):** Preserves `lib/app/motion/app_motion.dart` (`press = 140 ms`, `state = 220 ms`, `page = 260 ms`, `entrance = 360 ms`, `easeOut = Curves.easeOutCubic`, `easeInOut = Curves.easeInOutCubic`), strictly gated by `MediaQuery.disableAnimationsOf(context)`.

---

## 3. Layer 2 — Semantic Tokens (Proposed Flutter Architecture)

Implement via `ThemeData.dark()` and `ThemeData.light()` (`useMaterial3: true`) with:
1. Standard Material `ColorScheme` (`primary`, `onPrimary`, `primaryContainer`, `onPrimaryContainer`, `secondary`, `onSecondary`, `surface`, `onSurface`, `surfaceContainerLow`, `surfaceContainerHigh`, `outline`, `outlineVariant`, `error`, `onError`).
2. A typed `IFThemeColors extends ThemeExtension<IFThemeColors>` for Indie Frequency-specific semantic roles:
   - `backgroundCanvas`, `surfaceCard`, `surfaceNested`, `surfaceElevated`, `borderSubtle`, `borderStrong`
   - `textPrimary`, `textSecondary`, `textDisabled`, `textOnMedia` (`#F1F0E8` / `#FFFAF6` — always light over dark photo scrims!)
   - `accent`, `onAccent`, `accentPressed`, `accentSubtleBg`, `onAccentSubtle`
   - `scrimTop`, `scrimBottom`, `scrimLightBottom`
   - `statusSuccess`, `onStatusSuccess`, `statusWarningBg`, `onStatusWarningBg`, `statusError`, `onStatusError`
   - `navBarBg`, `navBarBorder`, `navPillBg`, `navActiveFg`, `navInactiveFg`
   - `badgeNewDot`, `storyRingUnviewed`, `storyRingViewed`

*(Full Dark & Light HEX mapping table is in [DESIGN_TOKEN_MAPPING.md](DESIGN_TOKEN_MAPPING.md).)*

---

## 4. Layer 3 — Component Tokens (Proposed)

| Component | Key Tokens (mapped exclusively to Layer 2 semantic roles) |
|---|---|
| **Buttons (Filled / Outlined / Text / Icon)** | `btnPrimaryBg = accent`, `btnPrimaryFg = onAccent`, `btnPrimaryPressed = accentPressed`, `btnDisabledBg = surfaceNested`, `btnDisabledFg = textDisabled`, `btnMinHeight = 48`, `btnMinTap = 48x48` (Android) / `44x44` (iOS), `btnRadius = IFRadii.lg (12)` or `full (999)` for hero pill CTAs |
| **Inputs & Search Pill** | `inputBg = surfaceCard`, `inputBorder = borderSubtle`, `inputFocusBorder = accent (1.5 px)`, `inputErrorBorder = statusError`, `searchRadius = IFRadii.full`, `searchMinHeight = 48` |
| **Cards (Editorial / Artist / Concert / Post)** | `cardBg = surfaceCard`, `cardNestedBg = surfaceNested`, `cardBorder = borderSubtle (1 px)`, `cardRadius = IFRadii.xl (14)` or `IFRadii.xxl (20)` (community), `cardPadding = IFSpacing.md (16)` |
| **Bottom Navigation (5 tabs)** | `navBg = navBarBg`, `navBorderTop = navBarBorder`, `navActivePill = navPillBg`, `navActiveColor = navActiveFg`, `navInactiveColor = navInactiveFg`, `navMinContentHeight = 64` + `SafeArea(bottom)` |
| **Chips & Category Pills** | `chipBg = surfaceCard`, `chipBorder = borderSubtle`, `chipSelectedBg = accent` (or `accentSubtleBg` with `onAccentSubtle` `#7F0304` in Light), `chipMinTouchHeight = 48` (hit area around 32–36 px visual pill) |
| **Modals & Bottom Sheets** | `sheetBg = surfaceElevated`, `sheetRadiusTop = IFRadii.xxl (20)`, `sheetScrim = scrimBottom`, `dialogBg = surfaceElevated` |

---

## 5. Typography & Layout Architecture (Phase C)

### 5.1 Typography Hierarchy
All text styles live in `AppTypography` (`ThemeData.textTheme` + `IFTextStyles` extension). **Inline `GoogleFonts.*` calls and bare `fontSize:` literals in screens are banned.**

| Semantic Role | Material `TextTheme` Slot | Font Family | Size (sp/pt) | Line Height | Weight | Tracking | Usage |
|---|---|---|---|---:|---|---:|---|
| Display Masthead | `displayLarge` | Oswald | 44 | 52 (1.18) | w700 | 0 | Tab mastheads (`KOMUNITAS/`, `JELAJAH/`, `JADWAL KONSER/`, `PROFIL/`) & Welcome hero |
| Display Hero | `displayMedium` | Oswald | 36 | 42 (1.17) | w700 | 0 | Auth titles, feature hero titles |
| Headline Artist / Concert | `headlineLarge` | Oswald | 32 | 38 (1.19) | w600 | 0 | `LOW HUMS/`, Concert/Artist hero overlay |
| Headline Section | `headlineMedium` | Oswald | 20 | 26 (1.30) | w600 | 0 | Section headers (`DI LUAR ARUS UTAMA`, `LINGKARANMU`, `SELERAMU`) |
| Card Title (Editorial) | `headlineSmall` | Oswald | 18 | 24 (1.33) | w600 | 0 | Embedded release/concert attachment titles (`STATIC COUNTRY`) |
| Title UI | `titleLarge` | Space Grotesk | 18 | 24 (1.33) | w600 | 0 | Sheet/dialog headers, app bar inline titles |
| Title Compact / Author | `titleMedium` | Space Grotesk | 15 | 20 (1.33) | w700 | 0 | Card author names, list row primary titles |
| Body Primary | `bodyLarge` | Space Grotesk | 15 | 22 (1.47) | w400 | 0 | Long-form descriptions, story copy, captions |
| Body Standard | `bodyMedium` | Space Grotesk | 14 | 20 (1.43) | w400 | 0 | Secondary descriptions, form inputs |
| Body Supporting | `bodySmall` | Space Grotesk | 12 | 17 (1.42) | w400 | 0 | Subtitles, metadata, timestamps |
| Label Action | `labelLarge` | Space Grotesk | 13 | 18 (1.38) | w700 | 0.2 | Buttons, `"Lihat Semua"`, `"Jelajahi Artis"` |
| Label Eyebrow / Badge | `labelMedium` | Space Grotesk | 11 | 14 (1.27) | w700 | 0.8 | Bottom nav labels, genre pills, `"INDIE FREQUENCY"` eyebrows *(replaces 8–10 px micro text to respect 11 pt iOS floor)* |

> **Platform note (`adaptive`):** On iOS, display moments (`Oswald`) remain brand-distinctive while all `Text` widgets honor `MediaQuery.textScalerOf(context)` without fixed-height clipping (`ios.md` 11 pt floor respected by raising 8–10 px labels to 11 px minimum).

### 5.2 Responsive Breakpoints, Grid & SafeArea Behavior
Replaces the current universal `ConstrainedBox(maxWidth: 430)` clamp in `lib/main.dart`.

| Window Class | Width Range | Primary Navigation | Page Margins / Gutters | Grid & Max Measure |
|---|---|---|---|---|
| **Compact Phone** | `< 380 dp` (e.g., 360 px) | Bottom Nav (5 tabs) | `16 px` margin / `12 px` gutter | 1-col feed, 2-col compact artist shelf |
| **Regular Phone** *(Baseline)* | `380–599 dp` (393–430 px) | Bottom Nav (5 tabs) | `20 px` margin / `12 px` gutter | 1-col feed, 2-col artist/concert grid |
| **Medium / Tablet / Landscape** | `600–839 dp` | `NavigationRail` (5 destinations) | `24 px` margin / `16 px` gutter | 2-col concert/discover grid; forms & reading views capped at `600 px` measure inside responsive container |
| **Expanded Tablet** | `>= 840 dp` | Extended `NavigationRail` | `32 px` margin / `20 px` gutter | 3-col discovery/concert grid; detail views centered up to `720 px` measure |

**SafeArea & Insets Contract:**
1. Every top-level tab wraps headers with `SafeArea(bottom: false)` (or `SliverSafeArea`)—never hardcoded `top: 44`.
2. Bottom navigation wraps its content in `SafeArea(top: false)` so system home indicator / gesture bar never overlaps labels or touch zones.
3. Full-screen forms (`AuthEntry`, `EditProfile`, `DemoPayment`, `CreateStorySheet`, `JournalEntry`) handle `MediaQuery.viewInsetsOf(context).bottom` inside scrollable containers (`ListView` / `SingleChildScrollView`), avoiding `Spacer()` inside fixed `Column`s.
4. Hero full-bleed pages (`ArtistDetail`, `ConcertDetails`, `StoryViewer`) extend artwork edge-to-edge behind the status bar while pinning floating back/close controls inside `SafeArea`.

---

## 6. Accessibility Requirements (Phase E)

| Criterion | Verified Current Failure / Gap | Proposed Requirement |
|---|---|---|
| **WCAG 2.2 AA Contrast (4.5:1 text, 3:1 UI)** | **Verified failures in Light:** `#C52E3E` on `#F3DDE0` (`4.23:1`), `#C52E3E` on dark scrim (`3.36:1`), `#D5A441` on `#F3EAE3` (`1.92:1`), unused `mutedText` (`3.36:1`). | Enforce `>= 4.5:1` on all normal text/icons in both themes: use `#7F0304` (`8.47:1`) or `#17171D` (`13.79:1`) on `#F3DDE0`, use `#FFFAF6` (`15.52:1`) on dark scrims, and `#17171D` on `#D5A441` (`7.83:1`). |
| **Touch Target Minimum** | **Verified failures:** `40x40` Home header icons, `32x32` share buttons, `28x32` dismiss button, `30–36 px` Discover chips/tabs. | `>= 48x48 dp` on Android / `>= 44x44 pt` on iOS using `MaterialTapTargetSize.padded` or expanded `InkWell` hit boxes around smaller visual pills. |
| **Text Scaling (Dynamic Type / `fontScale`)** | **Verified failures:** `AppBottomNav` fixed `Positioned` (`height: 74`), `CommunityFeedScreen` fixed header `height: 144`, `Discover` fixed card `height: 270` / `124`. | Replace fixed heights on text-bearing containers with `ConstrainedBox(minHeight: ...)` + `Flexible`/`Wrap` so `1.3x–2.0x` text scaling wraps cleanly without clipping. |
| **Screen Reader Semantics** | **Verified gaps:** `StoryViewer` progress/tap regions lack clear semantics; some `InkWell` cards omit semantic grouping; decorative vs. interactive icons inconsistent. | Group cards with `Semantics(container: true)`, provide explicit labels on icon-only buttons, announce selected states (`selected: true`), and keep decorative dots/slashes hidden (`ExcludeSemantics`). |
| **Reduced Motion** | **Verified partial:** `AppMotion` & `AppSkeleton` check `disableAnimationsOf(context)`, but `StoryViewerScreen` runs a 5s auto-advance timer without a pause button. | Add accessible Pause/Play toggle in `StoryViewerScreen`; pause auto-advance when screen reader focus or `disableAnimationsOf` is active. |
| **Dark & Light Parity** | **Verified failure:** Only Light theme implemented; SVG icons have hardcoded light hexes (`#75645F`, `#E04452`, `#FFFAF6`, `#C52E3E`). | Strip hardcoded hex fills/strokes from SVGs (or apply `ColorFilter.mode` via semantic tokens everywhere) and test every screen in both `ThemeMode.dark` and `ThemeMode.light`. |

---

## 7. Platform Conformance (`adaptive` iOS & Android)

- **Navigation & Back:** Preserve iOS edge-swipe back and Android predictive back (`PopScope` only when guarding unsaved edits); replace hardcoded `context.go(...)` back actions (`AuthEntryScreen`, `TicketDetailScreen`) with stack-aware `pop()` + safe fallback.
- **Iconography:** Standardize on one stroke weight (`2.0 px` across all SVGs—fix `tickets.svg` 1.5 px stroke and remove baked-in circle background); replace `Icons.ios_share_outlined` in `CommunityFeedScreen` with platform-adaptive `Icons.adaptive.share`.
- **Platform Controls & Manifests:** Use adaptive dialogs/sheets/date pickers (`showAdaptiveDialog` / Cupertino pickers on iOS where appropriate); add `NSPhotoLibraryUsageDescription` to `ios/Runner/Info.plist`; fix `android:label` in `AndroidManifest.xml` from `indie_frequency` to `Indie Frequency`.

---

## 8. Localization & Catalog Positioning

Per confirmed **Indonesia-first** positioning:
- Prioritize Indonesian independent artists, scenes, venues, and cities (e.g., Jakarta, Bandung, Yogyakarta, Surabaya, Bali) in default catalogs, editorial stories, and concert listings.
- Keep data schemas (`location`, `city`, `country`, `currency`, `genre`) generic so international artists/shows remain natively supported without schema changes.
