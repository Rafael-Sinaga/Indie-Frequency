# Design system

Tokens live in `lib/app/theme/`: `app_colors.dart`, `app_typography.dart`, `app_spacing.dart`; motion helpers are in `app/motion/app_motion.dart`.

`AppTheme.dark` uses Material 3 and the shared dark palette (`homeBackground`, surfaces, lime accent, text, border). Material form fields, buttons, cards, dividers, snackbars, and dialogs inherit these tokens; Home width is capped at 430 px. Oswald is the display family and Space Grotesk the body/UI family in the shared text theme. Shared widgets include `AppBottomNav`, loading screen/image, skeletons, and motion press controls.

Feature screens can still provide local styling. Exact frame-level typography variants, measurements, and design rationale/accessibility targets: `NEEDS CONFIRMATION`. See [Figma reference](FIGMA_REFERENCE.md) and the [source-based Figma audit records](../FIGMA_DESIGN_SYSTEM.md).
