# Product decisions

This file distinguishes **confirmed product decisions** from **unresolved questions (`NEEDS CONFIRMATION`)**. Current implemented prototype behavior is summarized in [project overview](../PROJECT_OVERVIEW.md); do not treat local demo behavior or placeholder content as product policy.

## Confirmed Decisions

1. **Dual-Theme System (Dark + Light First-Class):**
   - Both **Dark** (*Nocturnal Acid-Lime*, based on the official Figma palette) and **Light** (*Warm Editorial*, based on the existing implemented palette) are first-class design systems with equivalent visual quality, accessibility, and component coverage.
   - Must support system appearance (`ThemeMode.system`) and a user-selectable theme preference.
   - *Current code gap:* Flutter source currently ships `AppTheme.light` (`ThemeMode.light`) only; Dark theme and theme switching are not yet implemented.
2. **Standardized Five-Tab Bottom Navigation:**
   - Standardize on five primary tabs in order: **1. Home**, **2. Community**, **3. Discover**, **4. Concerts**, **5. Profile**.
   - Supersedes older 4-tab Figma frames and older 4-tab references in docs.
3. **Indonesia-First Music Catalog:**
   - Prioritize Indonesian independent artists, local music scenes, venues, concerts, and editorial stories.
   - Replace geographically irrelevant placeholder content (e.g., Seattle, Portland, Oakland, Berlin stories/metadata) with Indonesian context in catalog data, while keeping the product architecture capable of supporting international music.

## Unresolved Questions (`NEEDS CONFIRMATION`)

- **UI languages & regional scope:** Key UI flows currently use Indonesian; whether bilingual/English UI or non-Indonesian regional support is required remains `NEEDS CONFIRMATION`.
- **Theme preference UX & light-mode contrast targets:** Exact placement of the user theme-preference control (e.g., Profile settings), default fallback behavior, and exact WCAG AA/AAA contrast remediation tokens for Warm Editorial Light pairs remain `NEEDS CONFIRMATION`.
- **Ticketing, monetization & moderation:** Production payment gateway, ticket tiers/inventory, fee structure, community moderation rules, public vs. private journal/review visibility, and success metrics remain `NEEDS CONFIRMATION`.
- **Canonical Figma measurements:** [official Figma file](../design/FIGMA_REFERENCE.md) governs layout/hierarchy; per-node frame measurements and prototype transitions across all 81 frames remain `NEEDS CONFIRMATION` where unextracted.
