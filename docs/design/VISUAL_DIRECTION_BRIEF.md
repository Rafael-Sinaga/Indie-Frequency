# Indie Frequency — Visual Direction Brief & Validated Technical Review (Task 01B)

> **Status:** Validated Read-Only Brief (`docs/design/VISUAL_DIRECTION_BRIEF.md`)
> **Evidence Tagging:** `VERIFIED` (directly inspected in local files), `INFERRED` (logically derived from verified evidence), `UNKNOWN` (not yet established / pending external Figma or design confirmation).
> **Figma Access Notice (`UNKNOWN`):** Antigravity currently has **no authorized Figma access**. Existing Figma references are treated as unverified external references until access is explicitly provided.

---

## 1. Confirmed Product Decisions (Locked)

- **Primary Brand Identity:** **RED**
- **Supporting Palette:** **Warm Cream**, **Ink Black**, **Deep Burgundy**
- **Primary Navigation (5 Tabs):** **Home**, **Community**, **Discover**, **Concerts**, **Profile**
- **Visual Direction:** **Experimental Editorial × Industrial × Underground Zine**
- **Personality:** Bold, assertive, industrial, editorial, experimental, elegant, underground, artistic
- **Historical Note:** Prior Acid-Lime (`#B8F36B`) references in older docs are **historical only**, not an active brand option or unresolved decision.

---

## 2. Recommended Art Direction: Industrial Editorial × Underground Zine

**Structural Foundation:** **Industrial Editorial** (disciplined asymmetric grid, `1 px` structural rules, hard geometric edges, tabular/indexed metadata).
**Expressive Layer:** **Underground Zine** (gig-poster cover compositions, raw live photography, high-contrast ink/cream/red tension, overlapping date/catalog stamps, controlled visual disruption).

### Practical Mobile UI Translation
1. **No conventional streaming-app template:** Avoid uniform `16–20 px` rounded cards, soft drop shadows, and identical horizontal carousels across every tab.
2. **Hard architectural geometry:** Default containers, media frames, and primary CTAs use `0–4 px` corners with crisp `1 px` borders/dividers; `999 px` is reserved strictly for compact status dots or single-word filter tags.
3. **Typography as structure, not just scale:** Retain `Oswald` (condensed uppercase editorial voice) and `Space Grotesk` (readable UI/body). Evaluate adding one complementary monospace face (e.g., `JetBrains Mono` / `IBM Plex Mono`, `INFERRED`) for industrial metadata (`JKT // 20.00`, `#01`, prices, ticket codes) to create hierarchy through contrast of *form*, not merely bigger font sizes.
4. **Disciplined Red:** Red signals primary action, live status, and editorial slash/rule accents (`/`). Deep Burgundy anchors pressed states, secondary badges, and subtle containers without turning every surface red.
5. **Deliberate asymmetry within safe bounds:** Offset date blocks, split-column mastheads, and edge-to-edge rules must respect `SafeArea`, `>= 44/48` touch targets, and `1.3x+` `textScaleFactor`.

---

## 3. Distinct Five-Screen Visual Strategy

*(Preserves 5-tab IA; each screen has a distinct layout grammar rather than repeating one poster template.)*

### 1. HOME — Editorial Magazine Cover & Curated Dispatch
- **Hero & Hierarchy:** Full-bleed `THE RADAR` cover story with top-left industrial index tag, bottom dark scrim, oversized `Oswald` artist title, and single sharp-edged CTA. Below: 2-up *Di Luar Arus Utama* artist frames → ruled *Temuan Lingkaranmu* dispatch rows → *Konser Mendatang* poster strip.
- **Image & Type:** High-contrast live photography (`0–4 px` radius); light-on-dark scrim text only (`textOnMedia`) to prevent contrast failure.
- **Mobile & Interaction:** `48 dp` header utility buttons (`Notifikasi`, `Tiket Saya`, `Profil`); dispatch rows must deep-link to the referenced artist/post rather than `Profile` or `Discover` root.

### 2. COMMUNITY — Underground Zine Feed & Participation
- **Hero & Hierarchy:** Pin-free `KOMUNITAS/` masthead → horizontal *Lingkaranmu* story strip (`+` create tile + ring indicators) → full-width ruled `Untukmu` / `Mengikuti` segmented tabs → quick composer bar → 4 distinct post-type layouts (`Album Discovery`, `Concert Experience`, `Music Thoughts`, `Collection Share`).
- **Image & Type:** Album/Collection posts use compact `64x64` square artwork inside a nested attachment block; Concert posts use wide `16:9` gig photography; Thought posts are pure typography with zero forced image chrome.
- **Mobile & Interaction:** `StoryViewerScreen` must expose an accessible Pause/Play control and decouple progress animation from full-scaffold `setState`.

### 3. DISCOVER — Catalog Archive & Search Index
- **Hero & Hierarchy:** `JELAJAH /` masthead with live-dot indicator → 3-way `MUSIK` / `ORANG` / `KOLEKSI` segmented tabs → persistent pill/ruled search bar + genre filter strip → Indonesia-first artist shelves, *Catatan Lapangan* horizontal feature, and *Temuan Terkurasi* editorial index.
- **Image & Type:** 1:1 square story thumbnails paired with tight `Space Grotesk` summaries; tabular list rows for search results and collections.
- **Mobile & Interaction:** Split the 2,529-line `discover_screen.dart` into 3 tab modules; ensure filter chips/tabs have `>= 44/48` hit areas; open `CollectionDetailScreen` directly instead of `AlertDialog`.

### 4. CONCERTS — Gig-Poster Culture & Date-Block Index
- **Hero & Hierarchy:** `JADWAL KONSER/` masthead → `Mendatang` / `Berlalu` segmented toggle + collapsible `"Kalender"` trigger (keeps gig posters above the fold) → poster-style concert cards anchored by bold `NOV 06` date blocks, venue, Indonesian city, price, and `✓ Mengikuti`.
- **Image & Type:** Full-bleed stage photography paired with high-contrast typographic date stamps; `ConcertDetailsScreen` restores a full-bleed hero header with floating `SafeArea` back button over a plain `AppBar`.
- **Mobile & Interaction:** Sticky/thumb-zone primary CTA (`PILIH TIKET`) on `ConcertDetailsScreen` and `TicketSelectionScreen`; scrollable checkout summary (no `Column` + `Spacer()` overflow).

### 5. PROFILE — Personal Music Identity & Listening Archive
- **Hero & Hierarchy:** `PROFIL/` masthead → identity block (avatar, name, `@handle`, bio, local-account badge) → *Seleramu* horizontal frequency bar → 2-up editorial tiles (*Jurnal Musik*, *Koleksi Tersimpan*) → *Artis Diikuti* → ruled *Tiket Saya* & Account preferences (deduplicated).
- **Image & Type:** Square/portrait thumbnails for saved collections and followed artists; replace generic Material `ListTile` + `Icons.chevron_right` stacks with ruled editorial rows.
- **Mobile & Interaction:** Interactive star-rating selector and delete undo/confirmation in `JournalScreen`; theme preference selector (`Ikuti Sistem` / `Terang` / `Gelap`) housed in Account & Preferences.

---

## 4. Preliminary Light & Dark Theme Strategy

*(Exact HEX tokens are intentionally deferred until Figma inspection and contrast testing.)*

| Role | Light — Warm Editorial | Dark — Nocturnal Industrial Red | Brand Continuity Mechanism |
|---|---|---|---|
| **Canvas / Ground** | Warm Cream paper-stock surface | Ink Black / deep charcoal ground | Identical `1 px` structural grid rules and zero-shadow tonal stepping |
| **Elevated / Nested** | Crisp ivory & white tonal steps | Deep charcoal & muted burgundy-tinted ink steps | Same surface hierarchy (`canvas → card → nested → elevated`) |
| **Typography** | Ink Black primary, warm muted secondary | Warm Cream primary, muted warm-gray secondary | Same `Oswald` + `Space Grotesk` (+ optional mono) scale and slash (`/`) motif |
| **Brand Identity** | **Red** primary CTAs/indicators; **Deep Burgundy** pressed/subtle-fill text | **Red** primary CTAs/indicators (lifted for dark-ground AA contrast); **Deep Burgundy** subtle containers & pressed states | Red + Burgundy + Cream/Ink triad stays unmistakable across both modes |
| **Media Overlays** | Dark bottom scrim with Warm Cream `textOnMedia` (never red text on dark scrim) | Deep ink bottom scrim with Warm Cream `textOnMedia` | Consistent high-contrast editorial photo framing |

---

## 5. Verified Technical Findings & Priorities

| # | Finding & File / Symbol / Line (`VERIFIED`) | Observed Behavior & Why It Matters | Category | Priority |
|---|---|---|---|---|
| 1 | **Root 430 px clamp** — `lib/main.dart`, `IndieFrequencyApp._maxAppWidth` (`L36`) & `ConstrainedBox` (`L53`) | Wraps entire `MaterialApp.router` in a centered `430 px` box on `#F3EAE3`. Breaks tablet/iPad, foldable, and landscape layouts by forcing a narrow phone strip. | Design System / Adaptivity | **P0** |
| 2 | **Bottom nav `SafeArea` & scaling clip** — `lib/shared/widgets/app_bottom_nav.dart`, `AppBottomNav.build` (`L34-137`) | Fixed `height: 74` container has no `SafeArea(top: false)` or bottom inset; labels sit in `Positioned(top: 10 / 36)` with `maxLines: 1`. Collides with iOS Home Indicator / Android gesture bar and clips when `fontScale > 1.0`. Also mixes `nav-*.svg` with `Icons.groups_2_outlined` (`L16`) and rounds bottom corners (`14 px`, `L27-28`). | Accessibility / Design System | **P0** |
| 3 | **Sub-`44/48` touch targets** — `home_screen.dart` (`_HeaderIconButton` `40x40` `L148`, `_ShareButton` `32x32` `L865`, clear `IconButton` `32x32` `L258`); `discover_screen.dart` (`_DiscoverCategoryTabs` `h:36` `L424`, `_PeopleGenreChip` `h:30` `L947`, `_GenreChips` `h:32` `L1822`, dismiss `IconButton` `28x32` `L1097`, clear `30x30` `L912,L1638`) | Violates iOS HIG (`44x44 pt`) and Material 3 (`48x48 dp`) touch-target minimums; explicit `BoxConstraints.tightFor` overrides `IconButtonThemeData.minimumSize (44x44)`. | Accessibility | **P1** |
| 4 | **Active WCAG AA contrast failures** — `discover_screen.dart:428` (`#C52E3E` on 12% tint = `4.11:1`), `L951` (`#C52E3E` on `#F3DDE0` = `4.23:1`); `profile_screen.dart:536` (`#C52E3E` on 18% tint = `3.89:1`); `concert_screen.dart:725` (`4.43:1`); `home_screen.dart:977` (`#C52E3E` on `0xD1000000` scrim = `3.36:1`) | Fails WCAG 2.2 AA (`4.5:1` normal text). Note: `AppColors.warning` (`#D5A441`, `1.92:1`) and `AppColors.mutedText` (`#8D7C75`, `3.36:1`) exist in `app_colors.dart:17,38` but are **unused** in `lib/` (dormant token hazard, **P2**). | Accessibility / Design System | **P1** (active) / **P2** (dormant tokens) |
| 5 | **Hardcoded SVG colors & inconsistent tinting** — `assets/icons/*.svg`; `home_screen.dart:157,222,319,443,867`; `discover_screen.dart:884,1601` | `tickets.svg` bakes `#FFFAF6` fill, `#E2D5CC` stroke, and `1.5 px` `#C52E3E` icon stroke (all others use `2.0 px`); `bell`, `filter`, `search`, `nav-*`, `share-*` bake `#75645F`/`#E04452`. `HomeScreen` and `DiscoverScreen` search omit `colorFilter`, breaking Dark Mode (`#75645F` on `#252B25` = `1.97:1`), whereas `CommunityFeedScreen` and `AppBottomNav` apply `ColorFilter.mode`. | Design System / Technical Debt | **P1** |
| 6 | **iOS photo library permission gap on iOS 13 target** — `ios/Runner/Info.plist`, `ios/Runner.xcodeproj/project.pbxproj:349` (`IPHONEOS_DEPLOYMENT_TARGET = 13.0`), `pubspec.lock:291,315` (`image_picker` / `image_picker_ios`), `community_feed_screen.dart:664` | `Info.plist` declares `NSCameraUsageDescription` (`L5-6`) but omits `NSPhotoLibraryUsageDescription`. On iOS 14+, `image_picker_ios` uses `PHPickerViewController` (no photo-library prompt required for basic selection), **but** on the project's declared `13.0` deployment target it falls back to `UIImagePickerController`, which requires `NSPhotoLibraryUsageDescription` and will crash without it. | Bug / Platform | **P1** |
| 7 | **UTF-8 mojibake in UI copy** — `auth_entry_screen.dart:140` (`'MENYIMPANâ€¦'`), `home_screen.dart:973` (`'LIHAT DETAIL  â†’'`) | Corrupted ellipsis (`…`) and arrow (`→`) characters render verbatim to users. | Bug | **P1** |
| 8 | **Missing ticket quantity interpolation** — `profile_screen.dart:652` (`MyTicketsScreen`) | Renders `' x ${formatRupiah(booking.unitPrice)} · ${formatRupiah(booking.total)}'` without `${booking.quantity}`, displaying `" x Rp180.000"` in My Tickets. | Bug | **P1** |
| 9 | **Token bypass, fixed heights & navigation/asset debt** — `app_typography.dart` bypassed by 122 inline `fontSize:` literals; `discover_screen.dart` (2,529 lines); `story_viewer_screen.dart` per-frame `setState`; `AuthEntryScreen:68` & `TicketDetailScreen:24` hardcoded `context.go` back; `HomeScreen:789` activity cards routing to `Profile`; `Icons.ios_share_outlined` on Android (`community_feed_screen.dart:982`); duplicate `share-discovery/feed.svg` & unused `nav-glow*.svg` | Erodes editorial consistency, causes animation jank, breaks stack navigation, and creates high maintenance cost. | Technical Debt / Bug | **P1–P2** |

---

## 6. Existing Component Reuse Recommendations

- **Retain:** `AppMotion` (`app_motion.dart`), `AppSpacing` (`app_spacing.dart`), `AppLoadingImage` (`app_loading_image.dart`), `AppSkeleton*` (`app_skeleton.dart`).
- **Visually Redesign:** `AppTheme` / `AppColors` / `AppTypography` / `AppRadii` (3-layer Light/Dark `ThemeExtension`, `0–4 px` edges, contrast fixes), `AppSurfaceCard`, `AnimatedAppButton`, `AppFilterChip`, `SplashScreen`, `WelcomeScreen`.
- **Refactor:** `AppBottomNav` (`SafeArea`, text scaling, 5 monochrome SVGs, `NavigationRail` breakpoint), `DiscoverScreen` (modularize 2,529-line file), `StoryViewerScreen` (isolate progress `AnimatedBuilder` + add Pause), `HomeScreen` / `ConcertsScreen` / `ProfileScreen` (extract `IFSearchField`, `IFSectionHeading`, `IFEditorialHeroHeader`).
- **Replace (Justified):** `ConcertScreen._PrimaryButton` → `AnimatedAppButton`/`FilledButton`; `Home._Avatar` → `AppAvatar`; `assets/icons/tickets.svg` → pure `2.0 px` glyph; merge `share-discovery/feed.svg`; remove unused `nav-glow*.svg`.

---

## 7. Remaining Uncertainties (`UNKNOWN`)

1. **Complementary Monospace Typeface:** Whether to add `JetBrains Mono` / `IBM Plex Mono` for industrial metadata (`JKT // 20.00`, `#01`, prices) or stay strictly with `Oswald` + `Space Grotesk`.
2. **Edge Radius Strictness:** Pure `0 px` brutalist corners vs. `2–4 px` subtle chamfer on cards/buttons.
3. **Concerts Calendar Placement:** Collapsible calendar drawer on `ConcertsScreen` vs. always-expanded inline calendar.
4. **Dark-Mode Surface & Semantic Token Values:** Exact Dark Ink/Burgundy/Red HEX palette and elevation steps (to be locked with Figma).
5. **External Figma Baseline (`UNKNOWN`):** Exact frame measurements, component states, and uninspected flows remain unverified until Figma access is granted.

---

## 8. Recommended Next Task

**Next:** **Figma Integration & Visual Inspection** — once the Figma project link/MCP access is provided, inspect the existing frames against this validated brief, reconcile Dark/Light Red & Warm Cream visual comps, lock exact 3-layer tokens, and then authorize Phase 2 Flutter implementation.
