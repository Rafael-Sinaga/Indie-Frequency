# Indie Frequency Design System V2 — Light Theme Specification

**System:** Warm Editorial — Light Theme (paired with Dark Theme: Nocturnal Acid-Lime in [Design System](DESIGN_SYSTEM.md))
**Version:** 2.0  
**Mode:** Light appearance (one of two first-class themes supporting system appearance and user theme selection)
**Status:** Light palette implemented in `AppTheme.light`; Dark parity (`AppTheme.dark`), theme switcher, and contrast remediation pending.
**Product:** Indie Frequency, an Indonesia-first social music platform for discovery, personal music documentation, community, independent artists, and concerts (with architecture open to international music).

## 1. Design identity and principles

Warm Editorial combines warm cream surfaces, ink typography, a controlled crimson accent, atmospheric photography, clear magazine-like hierarchy, and functional interactions. The product should feel like an independent music publication joined with a usable social music platform, not a generic dashboard, streaming app, ticketing app, or social template.

Use editorial hierarchy, photography with purpose, selective asymmetry, distinct compositions for different content types, consistent spacing with varied rhythm, restrained decoration, readable text, and preserved functionality. Use Figma for intended compositions, hierarchy, layout, product structure, flows, content organization, interactions, and component responsibilities. Warm Editorial light tokens define the current visual treatment.

## 2. Color primitives

| Token | HEX |
|---|---|
| Ink 950 | `#17171D` |
| Red 900 | `#480C14` |
| Red 800 | `#7F0304` |
| Red 600 | `#C52E3E` |
| Red 500 | `#E04452` |
| Dusty Blue | `#7187A6` |
| Muted Olive | `#78816A` |
| Warm 900 | `#75645F` |
| Warm 700 | `#A18E87` |
| Warm 400 | `#C8B6AC` |
| Warm 100 | `#F3EAE3` |
| Light surface | `#FFFAF6` |
| Elevated surface | `#FFFFFF` |
| Light border | `#E2D5CC` |
| Brand subtle light | `#F3DDE0` |

## 3. Semantic colors

| Semantic token | HEX | Intended role |
|---|---|---|
| Background | `#F3EAE3` | Warm cream app canvas |
| Surface | `#FFFAF6` | Cards and primary content surfaces |
| Elevated | `#FFFFFF` | Dialogs, sheets, and floating surfaces |
| Border | `#E2D5CC` | Subtle dividers and outlines |
| Primary text | `#17171D` | Main readable content |
| Secondary text | `#75645F` | Supporting descriptions |
| Muted text | `#8D7C75` | Tertiary metadata; validate at actual sizes |
| Primary brand | `#C52E3E` | Primary actions, active states, selected editorial elements |
| Pressed brand | `#7F0304` | Pressed primary brand state |
| Subtle brand | `#F3DDE0` | Pale crimson tint |
| Secondary accent | `#7187A6` | Secondary accent |
| Warm accent | `#C8B6AC` | Editorial supporting accent |
| Muted olive | `#78816A` | Secondary supporting accent |

Functional status colors must remain semantically distinct from brand colors. Do not use crimson as the default background for every component. Avoid excessive gradients, glow, and shadows. Warm ivory `#F3EAE3` is used for text on crimson primary surfaces; ink text is used on cream/ivory surfaces. Check small metadata and status combinations at their rendered sizes before production approval; this document does not claim WCAG compliance.

## 4. Typography

Use Space Grotesk for interface/body and Oswald for meaningful editorial display. Sizes and line heights below are pixels.

| Style | Font | Size | Weight | Line height |
|---|---|---:|---|---:|
| Display XL | Oswald | 48 | Bold | 52 |
| Display L | Oswald | 40 | Bold | 44 |
| Heading H1 | Oswald | 32 | Bold | 38 |
| Heading H2 | Oswald | 24 | SemiBold | 30 |
| Heading H3 | Space Grotesk | 20 | Bold | 26 |
| Heading H4 | Space Grotesk | 18 | SemiBold | 24 |
| Body L | Space Grotesk | 16 | Regular | 24 |
| Body M | Space Grotesk | 14 | Regular | 21 |
| Body S | Space Grotesk | 12 | Regular | 18 |
| Label M | Space Grotesk | 12 | SemiBold | 16 |
| Label S | Space Grotesk | 10 | Bold | 14 |

Use display type selectively. Maintain hierarchy and readability.

## 5. Spacing and layout foundations

Spacing scale: **4, 8, 12, 16, 20, 24, 32, 40, 48, 64 px**.

Mobile reference frame: **393 × 852 px**. Grid: four columns; horizontal margin: **20 px**; gutter: **12 px**. Validate responsive layouts at widths **360, 393, and 430 px**. Preserve each content type’s suitable composition; do not force identical cards across albums, artists, concerts, community posts, and stories.

## 6. Radius system

| Token | Radius |
|---|---:|
| None | 0 px |
| Small | 6 px |
| Medium | 10 px |
| Large | 14 px |
| Extra Large | 20 px |
| Full | 999 px |

## 7. Component specifications and naming

Use component names in the form **`IF / Component / Variant / State`**. Reuse components where responsibilities and behavior match; avoid duplicated one-off variants.

| Category | Required variants/states |
|---|---|
| Buttons | Primary, Secondary, Tertiary, Destructive, Icon only; Default, Hover, Pressed, Disabled, Loading |
| Cards | Album, Artist, Concert, Community, Collection, Featured |
| Navigation | Bottom navigation, Tabs, Top bar, Breadcrumbs where applicable |
| Inputs | Text field, Search, Text area, Select, Toggle, Checkbox |
| Other | Avatars; chips/filters; dialogs; bottom sheets; dropdowns; notifications; loading, empty, error, success states |

The specification defines component categories and variants, not pixel dimensions or interaction contracts for every component. Unspecified details should be resolved during implementation consistently with these tokens and existing product behavior; do not fabricate product requirements.

## 8. Editorial layout patterns

Use typographic hierarchy and purposeful media prominence. Preserve media aspect ratios and avoid unnecessary crops. Use asymmetry selectively. Allow album art, artist portraits, concerts, community posts, and editorial stories to use different layouts. Keep decoration restrained and preserve functional affordances. Editorial composition must not impair navigation, readability, or interaction.

## 9. Responsive guidelines

Use the 393 × 852 reference and four-column mobile grid as a baseline, with 20 px outer margins and 12 px gutters. Check 360, 393, and 430 px widths. Prevent overflow/clipping, preserve image proportions, and adapt compositions to available width instead of scaling desktop layouts blindly. Tablet/desktop breakpoints and behavior are **NEEDS CONFIRMATION**; the spec provides no additional breakpoint values.

## 10. Accessibility and quality requirements

- Maintain readable text contrast; validate color contrast before production approval.
- Never communicate status by color alone.
- Provide interaction targets ideally at least 44 × 44 px.
- Provide clear disabled and pressed states.
- Validate mobile responsiveness and check overflow/clipping.
- Preserve media proportions and verify text readability on every surface.

The spec does not give formal contrast ratios, focus-ring specifications, reduced-motion rules, or screen-reader semantics; these require validation/definition during implementation.

## 11. Global application scope

Apply V2 to every implemented screen and reusable component: Home, Community, Discover, Concerts, Profile, onboarding/auth, artist and story details, collections, journal, concert/ticket/checkout flows, navigation, inputs, cards, dialogs, sheets, notifications, and all interaction/loading/empty/error/success/disabled states. Include additional screens discovered in source. Preserve the editorial compositions already in place while switching the complete surface hierarchy to light mode.

## 12. Figma reference and limitations

Official reference: [Indie Frequency Figma](https://www.figma.com/design/GGkcNBKp3Mmlp7sokqeqpI/Indie-Frequecy?node-id=2-6&t=MJKN701gQNIg1zpJ-1). Use it for intended compositions, hierarchy, layouts, navigation, flows, interactions, and component responsibilities. The Warm Editorial light direction supplies the current palette and component treatment. Node-level frame measurements and prototype behavior remain **NEEDS CONFIRMATION** where unavailable; this pass could not access readable Figma nodes and makes no frame-level comparison claim.

## 13. Community Feed pilot requirements

Community Feed is the first completed composition pass: its editorial header, composer, post media, interaction states, and 360/393/430 widget smoke coverage preserve the local mock boundaries. Rendered browser verification remains outstanding.

## 14. Migration guidance from V1

1. Keep V1/Figma dark tokens as the **Dark Theme (Nocturnal Acid-Lime)** authority while this file serves as the **Light Theme (Warm Editorial)** specification; both are first-class themes under [Design System](DESIGN_SYSTEM.md).
2. Migrate global semantic colors, typography, spacing/radius foundations, theme, and shared components so Dark and Light modes map cleanly to semantic `ColorScheme` / theme extensions rather than `home*` light-only aliases.
3. Ensure Light mode uses Warm Editorial surfaces, ink typography, light-safe artwork scrims, and contrast-verified accents, without deleting or breaking Dark Nocturnal Acid-Lime parity.
4. Review feature-local hardcoded colors, typography, dimensions, and component variants; token substitution alone is insufficient for editorial composition.
5. Preserve routes, data models, features, business rules, auth behavior, and mock/backend distinctions.
6. Apply dual-theme semantic tokens across every existing screen and state while preserving each editorial composition.
7. Inspect rendered screens at target mobile widths across both Dark and Light appearances, verify interactions and overflow, and document remaining gaps. Do not claim completion without rendered evidence.

**Implementation status (2026-11-26, superseded as fixed-light policy on 2026-12-01):** Warm Editorial light tokens, `ThemeMode.light`, shared Material styling, light artwork scrims, and icon treatments are currently implemented in code. Under the confirmed 2026-12-01 baseline, fixed-light mode is superseded by first-class Dark + Light dual-theme support (`AppTheme.dark` and user theme preference remain unimplemented). Browser/device rendered visual QA and WCAG contrast remediation remain pending.
