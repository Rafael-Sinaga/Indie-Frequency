# Design system

Tokens live in `lib/app/theme/`: `app_colors.dart`, `app_typography.dart`, `app_spacing.dart`; motion helpers are in `app/motion/app_motion.dart`.

`AppTheme.light` uses Material 3 and a light seed scheme, while the home/tab shell uses a separate dark palette (`homeBackground`, surfaces, lime accent, text, border). Home width is capped at 430 px. Google Fonts are used in UI; inspect typography source for exact styles before changing them. Shared widgets include `AppBottomNav`, loading screen/image, skeletons, and motion press controls.

Theme is not uniformly represented by one palette: feature screens can provide local styling. Exact design rationale/accessibility targets: NEEDS CONFIRMATION. See [Figma reference](FIGMA_REFERENCE.md).
