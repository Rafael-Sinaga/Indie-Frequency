# Indie Frequency Design System V2

**System:** Crimson Nocturne  
**Version:** 2.0  
**Mode:** Dark  
**Status:** Approved visual specification; implementation pending.  
**Product:** Indie Frequency, a social music platform for discovery, personal music documentation, community, independent artists, and concerts.

## 1. Design identity and principles

Crimson Nocturne combines a dark editorial atmosphere with a controlled crimson accent, atmospheric photography, clear magazine-like hierarchy, and functional interactions. The product should feel like an independent music publication joined with a usable social music platform, not a generic dashboard, streaming app, ticketing app, or social template.

Use editorial hierarchy, photography with purpose, selective asymmetry, distinct compositions for different content types, consistent spacing with varied rhythm, restrained decoration, readable text, and preserved functionality. Figma remains the source for product structure, features, flows, content organization, and component responsibilities. Its older visual identity is not the visual authority for V2.

## 2. Color primitives

| Token | HEX |
|---|---|
| Neutral 950 | `#0D0D12` |
| Neutral 900 | `#16161D` |
| Neutral 800 | `#202029` |
| Neutral 700 | `#34343E` |
| Red 900 | `#480C14` |
| Red 800 | `#7F0304` |
| Red 600 | `#C52E3E` |
| Red 500 | `#E04452` |
| Blue 800 | `#203981` |
| Blue 600 | `#365EA1` |
| Warm 400 | `#B09F99` |
| Warm 100 | `#F5EFED` |

## 3. Semantic colors

| Semantic token | HEX | Intended role |
|---|---|---|
| Background | `#0D0D12` | App canvas |
| Surface | `#16161D` | Standard surface |
| Elevated | `#202029` | Raised surface |
| Border | `#34343E` | Dividers and outlines |
| Primary text | `#F5EFED` | Main readable content |
| Secondary text | `#B09F99` | Supporting content |
| Disabled text | `#77727A` | Disabled content |
| Primary brand | `#C52E3E` | Primary actions, active states, selected editorial elements |
| Pressed brand | `#7F0304` | Pressed primary brand state |
| Subtle brand | `#480C14` | Restrained brand-tinted surface |
| Secondary accent | `#365EA1` | Secondary accent |

Functional status colors must remain semantically distinct from brand colors. Do not use crimson as the default background for every component. Do not infer unspecified status color HEX values from the brand palette; preserve clear status meaning and validate contrast before production. Avoid excessive gradients, glow, and shadows.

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

Apply V2 to every implemented screen and reusable component: Home, Community, Discover, Concerts, Profile, onboarding/auth, artist and story details, collections, journal, concert/ticket/checkout flows, navigation, inputs, cards, dialogs, sheets, notifications, and all interaction/loading/empty/error/success/disabled states. Include additional screens discovered in source. Community Feed is the pilot only; it is not the redesign endpoint.

## 12. Figma reference and limitations

Official structural reference: [Indie Frequency Figma](https://www.figma.com/design/GGkcNBKp3Mmlp7sokqeqpI/Indie-Frequecy?node-id=2-6&t=MJKN701gQNIg1zpJ-1). Use Figma for product structure, screen purposes, information architecture, user flows, navigation, features, content organization, interactions, and component responsibilities. The existing Figma visuals predate Crimson Nocturne and must not be copied as V2 styling. Node-level frame measurements and prototype behavior remain **NEEDS CONFIRMATION** where unavailable; no visual inspection claim is made here.

## 13. Community Feed pilot requirements

Redesign Community Feed first to validate Crimson Nocturne, typography hierarchy, readable post content, purposeful media, interaction states, responsive behavior at 360/393/430 px, and consistency with the broader music identity. Preserve existing feed functionality and current mock/local boundaries. Review the rendered pilot before migrating other screens. Pilot completion does not mean global redesign completion.

## 14. Migration guidance from V1

1. Keep existing V1 documentation as historical reference; this file is the visual authority for V2.
2. Migrate global semantic colors, typography, spacing/radius foundations, theme, and shared components before feature screens.
3. Replace all lime accent references and green-tinted V1 styling, including literal colors, while retaining semantically appropriate status colors.
4. Review feature-local hardcoded colors, typography, dimensions, and component variants; token substitution alone is insufficient for editorial composition.
5. Preserve routes, data models, features, business rules, auth behavior, and mock/backend distinctions.
6. Pilot Community Feed, then transform all remaining screens and states.
7. Inspect rendered screens at target mobile widths, verify interactions and overflow, and document remaining V1 styling. Do not claim completion without rendered evidence.

**Implementation status:** Specification documented; application migration has not started.
