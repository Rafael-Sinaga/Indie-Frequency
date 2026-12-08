# Project overview

Indie Frequency is a Flutter app prototype for discovering independent music and concerts. Current UI language is Indonesian in key flows. Root app setup is `lib/main.dart`; route map and shared styling are summarized in [Architecture](ARCHITECTURE.md).

## Current state

The app has onboarding entry screens, five main tabs (Home, Community, Discover, Concerts, Profile), a local unverified booking flow, profile subpages, and locally persisted state. Product direction is Indonesia-first (prioritizing Indonesian independent artists, scenes, venues, concerts, and stories while retaining international music capability) with dual first-class Dark (*Nocturnal Acid-Lime*) and Light (*Warm Editorial*) themes. Data is primarily local content; current code implements Light mode only. The booking flow does not process payment or issue valid tickets; no backend or payment integration is present in inspected dependencies/source areas.

- Feature status: [Implementation status](development/IMPLEMENTATION_STATUS.md)
- Journal and reviews: [Journal feature](features/JOURNAL_REVIEWS.md)
- Design tokens/assets: [Design system](design/DESIGN_SYSTEM.md)
- Figma audit records: [design system baseline](FIGMA_DESIGN_SYSTEM.md), [page inventory](FIGMA_PAGE_SPECIFICATIONS.md), [component baseline](FIGMA_COMPONENT_SPECIFICATIONS.md), [flow map](FIGMA_FLOW_SPECIFICATIONS.md)
- Product unknowns: [Product decisions](product/PRODUCT_DECISIONS.md)
- Known limitations: [Known issues](development/KNOWN_ISSUES.md)

## Project setup

Flutter/Dart app, package `indie_frequency`, SDK constraint `^3.10.3`. Dependencies are listed in `pubspec.yaml`; test entry is `test/widget_test.dart`. The README remains Flutter starter text. See [Testing guide](development/TESTING_GUIDE.md).
