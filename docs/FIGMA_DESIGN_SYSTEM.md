# Figma design system — verified implementation baseline

> **Audit limitation:** No Figma MCP/design-context connector is available in this environment, and the referenced `INDIE_FREQUENCY_FIGMA_AUDIT.md` is not present in the workspace. The following core values are reported as verified design facts in the supplied master brief. They have not been re-extracted from Figma nodes in this session. Per-node variations remain `NEEDS CONFIRMATION`.

## Color palette

The master brief's starting references match the app's current `AppColors.home*` values:

| Role | Value | Flutter token |
|---|---|---|
| Background | `#121412` | `homeBackground` |
| Surface | `#252B25` | `homeSurface` |
| Border | `#303730` | `homeBorder` |
| Primary accent | `#B8F36B` | `homeAccent` |
| Primary text | `#F1F0E8` | `homePrimaryText` |
| Secondary text | `#B3B8AF` | `homeSecondaryText` |
| Raised surface | `#3A4139` | `homeRaisedSurface` |
| Image overlay base | `#080A08` | `homeOverlay` |

The shared Material theme now uses the same dark palette, including surface, form-field, divider, and disabled-button states. Error-state color is `#B3261E` in source; its Figma equivalent is `NEEDS CONFIRMATION`.

## Typography and layout tokens

- Display family: Oswald; body/UI family: Space Grotesk (as stated in the supplied brief and used by the Flutter theme).
- Exact family assignments are verified by the brief: Oswald for editorial/display, Space Grotesk for UI/body, Inter only in rare isolated cases. Exact sizes, weights, line heights, and tracking are `NEEDS CONFIRMATION` per screen; Flutter defaults in `lib/app/theme/app_typography.dart` are not a substitute for unavailable frame measurements.
- Flutter spacing constants: 4, 8, 12, 16, 24, 32, and 48 px (`AppSpacing`).
- Home web layout has a 430 px maximum content width; the primary design baseline of 393 × 852 px comes from the task brief, not verified frame metadata.
- Button baseline in the shared theme: minimum 48 × 48 px, 12 px radius. Individual screens can override it.

## Pending Figma extraction

The supplied brief reports three Figma pages (Moodboard, Colour pallete, Page 3), 81 application frames, 6,724 nodes, 178 image-fill placements, and 27 unique image hashes. These are user-supplied inventory facts, not independently inspected counts. Exact per-frame typography, spacing/radius variants, component properties, image hashes/crops, responsive constraints, states, shadows, and prototype transitions: `NEEDS CONFIRMATION` until the audit document or Figma MCP is available. See [Figma access record](design/FIGMA_REFERENCE.md).
