# Indie Frequency — Design System Gap Analysis (Phase 1 Specification)

> **Comparison Axes:** Documented Specs (`DESIGN_SYSTEM.md`, `DESIGN_SYSTEM_V2.md`, `FIGMA_DESIGN_SYSTEM.md`) vs. Official Figma (`GGkcNBKp3Mmlp7sokqeqpI`, `2:2` & `2:6`) vs. Implemented Flutter Code (`lib/app/theme/`, `lib/shared/`, `lib/features/`).

---

## 1. Executive Triangulation Matrix

| Dimension | Confirmed Baseline | Figma (`2:2`, `2:6`) | Current Flutter Code |
|---|---|---|---|
| **Themes** | Dark (*Nocturnal Acid-Lime*) + Light (*Warm Editorial*) first-class | Dark only (`#121412` / `#252B25` / `#B8F36B` / `#F1F0E8`) | Light only (`AppTheme.light`, `#F3EAE3` / `#FFFAF6` / `#C52E3E`); `AppTheme.dark` absent |
| **Bottom Nav** | 5 tabs (`Home, Community, Discover, Concerts, Profile`) | 4 tabs on `11:240`, `56:758`, `72:757`, `134:1053`; 5 tabs on `305:23` | 5 tabs (`AppBottomNav`), missing bottom `SafeArea`, mixes SVG + `Icons.groups_2_outlined` |
| **Catalog Geography** | Indonesia-first (preserving international capability) | Mixes Indonesian copy with `Seattle, WA`, `Portland`, `Oakland`, `Berlin` | Same mixed mock geography (`Seattle, WA`, `Portland`, `Oakland`, `Berlin` + `Jakarta`, `Bandung`) |
| **Typography** | Oswald (display) + Space Grotesk (UI/body) | Oswald (`44–46` masthead, `19` card) + Space Grotesk (`10–14`) | `AppTypography` defines 11 styles, bypassed by **122 inline `fontSize:`** & **44 `GoogleFonts.*`** calls; 6 sub-screens use system font |
| **Adaptivity** | Adaptive iOS & Android | 393 × 852 phone frames | Clamped to `maxWidth: 430` in `lib/main.dart`; breaks iPad/tablet/landscape |
| **Icons** | Single stroke weight, themeable | Monochrome dark-mode SVGs (`#B3B8AF` / `#B8F36B` / `#F1F0E8`) | SVGs bake in `#75645F`, `#E04452`, `#C52E3E` + `tickets.svg` bakes `#FFFAF6`/`#E2D5CC` circle + 1.5 px stroke; `Icons.ios_share_outlined` on Android |

---

## 2. Prioritized Gaps & Implementation Risks

### P0 — Blocking / Critical Risks

1. **Single-Theme Codebase & Theme-Token Collision (`lib/app/theme/app_colors.dart`, `app_theme.dart`):**
   - *Gap:* `AppTheme.dark` does not exist; `AppColors.home*` aliases were repurposed to Warm Editorial Light (`#F3EAE3`/`#C52E3E`) while dark-assumed photo scrims (`Color(0xD1000000)`) and hardcoded colors (`660+` raw `Color(...)`/`Colors.*` occurrences) remain across screens.
   - *Risk:* Implementing Dark Mode by flipping `home*` aliases will immediately break Light Mode (or vice versa) until tokens are split into `ColorScheme` + `IFThemeColors` `ThemeExtension`.
2. **Global `430 px` Width Clamp & Missing Native Safe Areas (`lib/main.dart:36-61`, `app_bottom_nav.dart:35`):**
   - *Gap:* `IndieFrequencyApp` wraps the root router in `Center(child: ConstrainedBox(maxWidth: 430))`. `AppBottomNav` has a fixed `74 px` height without `SafeArea(top: false)` and uses `Positioned(top: 10/36)` that clips at large `fontScale`.
   - *Risk:* Fails `adaptive` iOS/Android platform conformance—bottom nav collides with system gesture bars/Home Indicator, and iPads/tablets/landscape phones render an isolated narrow strip.
3. **Hardcoded Light-Only SVG Assets (`assets/icons/*.svg`):**
   - *Gap:* `tickets.svg` bakes `#FFFAF6` fill, `#E2D5CC` border, and `#C52E3E` 1.5 px stroke into the asset; `bell.svg`, `filter.svg`, `search.svg`, `share-*.svg`, and `nav-*.svg` bake `#75645F`/`#E04452` strokes, and `HomeScreen` renders several without `colorFilter`.
   - *Risk:* In Nocturnal Acid-Lime Dark Mode, `#75645F` icons on `#252B25` drop to **1.97:1** contrast (invisible), and `tickets.svg` stays a white-and-crimson badge on a dark charcoal header.
4. **Missing iOS Photo Library Permission (`ios/Runner/Info.plist`):**
   - *Gap:* `CreateStorySheet` (`community_feed_screen.dart:664`) invokes `ImagePicker().pickImage(source: ImageSource.gallery)`, while `Info.plist` only declares `NSCameraUsageDescription`.
   - *Risk:* iOS runtime crash/rejection on photo library access.

### P1 — Major Visual, Accessibility & Structural Gaps

5. **Verified WCAG 2.2 AA Contrast Failures in Current Light Code:**
   - `onAccentSubtle`: `#C52E3E` on `#F3DDE0` (`Discover` selected category tabs, `_PeopleGenreChip`, `EditMusicPreferences` `FilterChip`, `TicketSelection` `ChoiceChip`) = **4.23:1** (FAIL `< 4.5:1`).
   - `HomeScreen` `_ConcertCard` (`home_screen.dart:973`): `#C52E3E` text (`LIHAT DETAIL  â†’`) over `0xD1000000` black scrim = **3.36:1** (FAIL `< 4.5:1`).
   - `AppColors.warning` (`#D5A441`) on `#F3EAE3` = **1.92:1** (FAIL); unused `mutedText` (`#8D7C75`) on `#F3EAE3` = **3.36:1** (FAIL).
   - *Fix path exists with existing primitives:* `#7F0304` (`red800`) on `#F3DDE0` = **8.47:1**; `#FFFAF6` on dark scrim = **15.52:1**; `#17171D` on `#D5A441` = **7.83:1**.
6. **Sub-Threshold Touch Targets (`< 44 pt` / `< 48 dp`) & Scaling Overflow:**
   - `HomeScreen` header actions (`40x40`), `_ShareButton` (`32x32`), `Discover` category tabs (`36 px` height), genre pills (`30–32 px` height), person dismiss button (`28x32`), `Community` fixed header (`height: 144`), `DemoOrderSummaryScreen` (`Column` + `Spacer()`), and `WelcomeScreen` (`Positioned` offsets).
7. **Major Layout/IA Regressions from Figma (`2:6`):**
   - `ArtistDetailScreen` (`artist_detail_screen.dart`) & `ConcertDetailsScreen` (`concert_screen.dart`) replaced Figma's full-bleed hero + circular floating back button + slash display title (`LOW HUMS/`) with standard Material `AppBar`s and generic `ListTile`s.
   - `CommunityFeedScreen` (`community_feed_screen.dart`) replaced Figma `305:32`'s structured 4-type post cards (embedded `84 px` release/collection card + bookmark action) with a generic aspect-ratio banner and `Icons.ios_share_outlined`.
   - `ProfileScreen` (`profile_screen.dart`) replaced Figma `134:1053`'s taste-first profile (`SELERAMU` frequency bar, `ARTIS DI ORBITMU`, visual `SIMPAN` cards) with a settings-like `ListTile` menu with duplicate Journal/Collection links.
   - `ConcertsScreen` (`concert_screen.dart`) diverged from Figma `72:757` (`Mendatang/Berlalu` + `NOV 06` date blocks) by placing an inline 7-column calendar on the main list tab.
8. **Encoding, Data & Routing Bugs in Existing Screens:**
   - Mojibake: `auth_entry_screen.dart:140` (`'MENYIMPANâ€¦'`), `home_screen.dart:973` (`'LIHAT DETAIL  â†’'`).
   - Missing quantity interpolation: `profile_screen.dart:652` (`' x ${formatRupiah(...)}'`).
   - Broken navigation: `AuthEntryScreen` back hardcodes `/welcome`; `TicketDetailScreen` back hardcodes `/app/profile/tickets`; `HomeScreen` activity cards route to `Profile` instead of `ArtistDetail`; `DiscoverScreen` `category` query param is ignored.

### P2 — Architectural & Maintenance Debt

9. **Monolithic Feature Files & Unused Shared Primitives:**
   - `discover_screen.dart` is **2,529 lines** in a single file; `concert_screen.dart` is **1,131 lines**; `community_feed_screen.dart` is **1,009 lines**; `profile_screen.dart` is **997 lines**.
   - Meanwhile `AppFilterChip` (`app_components.dart`) and `AppSkeleton*` (`app_skeleton.dart`) are unused in feature screens, while duplicate search bars, headings, and `_body()` helpers are re-declared in almost every file.
10. **Figma Internal Inconsistencies Requiring Canonical Rule:**
    - Figma uses 3 slightly different dark borders (`#2D362F` in `11:240`, `#303730` in `72:778`, `#3A4139` in `11:23`) and 2 raised surfaces (`#303A30` in `305:109`, `#3A4139` in `FIGMA_DESIGN_SYSTEM.md`).
    - Figma `Home 11:23` uses `Space Grotesk Bold 28` for `USER` and photo-above-footer for artist cards (`31:36`), whereas Flutter uses `Oswald 28` and text overlaid on photo.
    - Figma `Discover 56:758` shows a play button (`▶`) on `LOW HUMS`, which Flutter intentionally removed (`CHANGELOG.md` `2026-11-20`) because audio playback is unsupported.

### P3 — Content & Polish Gaps

11. **Non-Indonesian Placeholder Catalog:** `Seattle, WA`, `Portland`, `Oakland`, `Berlin` in `curated_story_data.dart`, `artist_detail_screen.dart`, and `community_feed_data.dart` contradict the confirmed Indonesia-first baseline.
12. **Double Startup Animation & Unused Assets:** `SplashScreen` (600 ms) + `AppLoadingScreen` (520 ms) run back-to-back (~1.1s artificial delay) with different icons (`_SoundwaveMark` vs `Icons.equalizer_rounded`); `nav-glow*.svg` and `nav-glow.png` are unused; `share-discovery.svg` and `share-feed.svg` are duplicates.
