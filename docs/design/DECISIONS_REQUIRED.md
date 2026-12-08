# Indie Frequency — Design System Decisions Required (Phase 1)

> **Purpose:** Only genuine product/design decisions that cannot be resolved from existing approved specs without guessing. Each item includes a recommended default and concrete trade-offs for product-owner sign-off before Phase 2 implementation.

---

## Decision 1 — Light-Mode WCAG AA Contrast Remediation Strategy
- **Context:** Verified WCAG AA failures in Warm Editorial Light:
  1. `accent` (`#C52E3E`) on `brandSubtleLight` (`#F3DDE0`) in selected tabs/chips = **4.23:1** (`< 4.5:1`).
  2. `accent` (`#C52E3E`) over dark `0xD1000000` photo scrim (`HomeScreen` `_ConcertCard`) = **3.36:1**.
  3. `warning` (`#D5A441`) on `#F3EAE3` = **1.92:1**.
- **Options:**
  - **Option A (Recommended — Zero New Brand Colors):** Keep `#C52E3E` for primary filled buttons (`4.61:1` with `#FFFAF6`), use existing `red800` (`#7F0304`, **8.47:1**) for text/icons on `brandSubtleLight` (`#F3DDE0`), use `#FFFAF6` (`textOnMedia`, **15.52:1**) over dark scrims, and restrict `#D5A441` strictly to badge fills with `#17171D` foreground (**7.83:1**).
  - **Option B:** Darken `primary` (`#C52E3E` -> ~`#A82230`) across all Light surfaces to clear `4.5:1` everywhere including subtle tints.
- **Trade-off:** Option A preserves 100% of existing Warm Editorial primitives (`#C52E3E`, `#7F0304`, `#D5A441`) with no brand drift; Option B introduces a new red hex but simplifies token usage on tinted fills.

---

## Decision 2 — Dark-Mode Semantic Status & Secondary Colors
- **Context:** Figma `Colour pallete` (`2:2`) defines Dark background, surface, accent (`#B8F36B`), and text (`#F1F0E8`, `#B3B8AF`), but omits Dark semantic status colors. Earlier `FIGMA_DESIGN_SYSTEM.md` lists `#B3261E` for error, which has only **3.23:1** contrast on `#121412` (FAILS WCAG AA).
- **Options:**
  - **Option A (Recommended):** Adopt WCAG-safe Dark status tokens: `statusError = #F26D6D` (on `#121412`: `6.45:1`), `statusSuccess = #63D487` (`9.68:1`, clearly distinct from `#B8F36B` accent), `statusWarningBg = #E8BA55` (`10.22:1`), and omit `blue600` (`#7187A6`) from Dark or map Dark secondary accent to `sageText300` / `#8EA8C8`.
  - **Option B:** Keep `#B3261E` as an error surface fill with `#F1F0E8` text (clears `5.0:1` as a filled banner, but cannot be used as error border/text on `#121412`).
- **Trade-off:** Option A gives full Light/Dark parity for inline field validation text and error borders; Option B sticks to the documented `#B3261E` hex at the cost of unusable inline error text in Dark Mode.

---

## Decision 3 — Theme Default & Preference Control Placement
- **Context:** Confirmed baseline requires supporting system appearance (`ThemeMode.system`) and a user-selectable theme preference.
- **Options:**
  - **Option A (Recommended):** Default to `ThemeMode.system` on first launch, with a 3-way selector (`Ikuti Sistem`, `Gelap · Nocturnal`, `Terang · Editorial`) placed in **Profile** (header settings/appearance pill or Account & Preferences section), persisted via `SharedPreferences`.
  - **Option B:** Default to **Dark (Nocturnal Acid-Lime)** on first launch (matching Figma's hero brand impression) while still allowing `Ikuti Sistem` / `Terang` in Profile.
- **Trade-off:** Option A follows `ios.md` and `android.md` OS-native expectations; Option B guarantees every first-time user experiences Indie Frequency's signature dark concert aesthetic regardless of phone OS setting.

---

## Decision 4 — Concerts Tab vs. Concert Details Calendar Placement
- **Context:** Figma `Concerts` (`72:757`) uses `Mendatang` / `Berlalu` filter pills and large `NOV 06` date blocks, placing the interactive month calendar on `Concert Details` (`92:878`). Current Flutter `ConcertsScreen` (`concert_screen.dart`) puts the 7-column month calendar on the main `Concerts` tab and omits `Mendatang / Berlalu` and date blocks.
- **Options:**
  - **Option A (Recommended):** Restore Figma `72:757` on the `Concerts` tab (`Mendatang / Berlalu` + date-block cards) and provide a compact **"Kalender"** toggle chip/button that expands or opens the month calendar without pushing concert cards below the fold.
  - **Option B:** Keep the inline month calendar permanently expanded at the top of `ConcertsScreen` and add `NOV 06` date blocks to the cards below it.
- **Trade-off:** Option A makes concert cards immediately scannable in the first viewport (higher conversion, matches Figma `72:757`); Option B favors date-first browsing if future schedules grow dense across dozens of dates.

---

## Decision 5 — Discover Featured Card Audio Preview Affordance (`▶`)
- **Context:** Figma `Discover` (`56:758`) displays a circular lime play button (`▶`) on the `LOW HUMS` featured card; Flutter intentionally removed it (`CHANGELOG.md` `2026-11-20`) because in-app audio playback is not implemented.
- **Options:**
  - **Option A (Recommended):** Keep the play button hidden until real 30s audio preview playback exists; instead, surface a clear `"Lihat Profil"` / external `"Dengarkan di Spotify"` action so users never tap a fake/dead play button.
  - **Option B:** Render the Figma play icon wired directly to open the artist's external Spotify / YouTube Music search/track link (labeled clearly as external).
- **Trade-off:** Option A avoids misleading in-app playback expectations; Option B preserves Figma's silhouette while routing out of app.

---

## Decision 6 — Unified Dark Surface & Border Consolidation
- **Context:** Inspected Figma frames use 3 subtle dark border hexes (`#2D362F` in `11:240` Navbar, `#303730` in `72:778` Concerts, `#3A4139` in `11:23` Home) and 2 raised surface hexes (`#303A30` in `305:109` Community, `#3A4139` in `FIGMA_DESIGN_SYSTEM.md`).
- **Options:**
  - **Option A (Recommended):** Collapse Dark borders into two semantic levels: `borderSubtle = #303730` (cards, navbar, dividers) and `borderStrong = #3A4139` (inputs, elevated controls); standardize `surfaceNested = #303A30` and `surfaceElevated = #3A4139`.
  - **Option B:** Preserve exact per-frame hexes (`#2D362F`, `#303730`, `#3A4139`) as component-level overrides.
- **Trade-off:** Option A produces cleaner, predictable token maintenance across all screens; Option B preserves sub-2% luminance differences in Figma at the cost of extra border tokens.

---

## Decision 7 — Indonesian Catalog Scope & UI Language Policy
- **Context:** Confirmed baseline mandates **Indonesia-first** music discovery while keeping architecture open to international music. Remaining policy gaps in `PRODUCT.md` / `PRODUCT_DECISIONS.md`:
  1. Should `indie_frequency` remain **Indonesian-only** in UI copy, or add an English/Indonesian toggle (`l10n`/ARB)?
  2. When replacing `Seattle, WA` / `Portland` / `Oakland` / `Berlin` mock data in Phase 2, should placeholder artists (`Low Hums`, `Soren`, `Ellis Wren`) keep their names with Indonesian cities/venues (e.g., Jakarta, Bandung, Yogyakarta), or be replaced with fictional Indonesian-scene artist/band profiles?
- **Recommended Default:** Keep Indonesian as the primary UI language (prep strings cleanly for `intl`/ARB without shipping half-translated English), and retain existing artist asset pairings (`Soren`, `Ellis Wren`, `Low Hums`) for visual continuity while relocating demo scenes/venues/editorial stories to Indonesian indie hubs (Jakarta, Bandung, Yogyakarta, Surabaya) and marking all local demo content clearly as sample catalog data.
