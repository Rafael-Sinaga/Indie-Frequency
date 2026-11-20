# Architecture

## App composition

`lib/main.dart` creates `MaterialApp.router`, uses `AppTheme.light` and `appRouter`, and constrains content to max width 430. Code is grouped by `app/` (theme, motion, routing), `features/` (screens and feature data), and `shared/widgets/`.

## Routing

`go_router` starts at `/splash`, then loading chooses `/app/home` or `/welcome` based on `onboarding_completed`. Welcome links to login or home. A `StatefulShellRoute.indexedStack` hosts four persistent branches: `/app/home`, `/app/discover`, `/app/concerts`, `/app/profile`. Concert details and `/tickets` are nested below concerts. Profile has `edit`, `preferences`, `tickets`, and `collections` subroutes. Names/builders live in `lib/app/router/`.

## State and data

`shared_preferences` stores onboarding completion, demo profile, simulated bookings, and saved collections. Profile serialization uses `LocalProfileStore`; booking demo uses `DemoBookingStore`. Discover and concert catalogs are in-memory demo data. Provider is declared but no app-wide provider wiring was identified in inspected entry/routing files; usage elsewhere: NEEDS CONFIRMATION.

## Dependencies

Runtime: Flutter SDK, `cupertino_icons`, `provider`, `go_router`, `flutter_svg`, `google_fonts`, `shared_preferences`. Dev: `flutter_test`, `flutter_lints`. No network/API client or auth/payment SDK is declared in `pubspec.yaml`.
