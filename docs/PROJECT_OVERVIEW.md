# Project overview

Indie Frequency is a Flutter app prototype for discovering independent music and concerts. Current UI language is Indonesian in key flows. Root app setup is `lib/main.dart`; route map and shared styling are summarized in [Architecture](ARCHITECTURE.md).

## Current state

The app has onboarding entry screens, four main tabs (home, discover, concerts, profile), nested concert ticket selection, profile subpages, and locally persisted demo state. Data is primarily hardcoded demo content; no backend or payment integration is present in declared dependencies/source areas inspected.

- Feature status: [Implementation status](development/IMPLEMENTATION_STATUS.md)
- Design tokens/assets: [Design system](design/DESIGN_SYSTEM.md)
- Product unknowns: [Product decisions](product/PRODUCT_DECISIONS.md)
- Known limitations: [Known issues](development/KNOWN_ISSUES.md)

## Project setup

Flutter/Dart app, package `indie_frequency`, SDK constraint `^3.10.3`. Dependencies are listed in `pubspec.yaml`; test entry is `test/widget_test.dart`. The README remains Flutter starter text. See [Testing guide](development/TESTING_GUIDE.md).
