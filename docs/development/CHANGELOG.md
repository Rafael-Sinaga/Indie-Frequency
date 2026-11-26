# Changelog

## 2026-11-26 — Warm Editorial light-theme correction

- Replaced the fixed dark appearance with the approved Warm Editorial light palette and `ThemeMode.light`; updated Material controls, artwork scrims, onboarding tint, avatar colors, and navigation/search/share/ticket icons.
- Preserved existing editorial page compositions, Supabase initialization, routes, local state, business behavior, and mock data. No backend or dependency changes were made.
- Accessibility contrast was sampled for main ink, secondary text, and primary crimson against the cream background; small muted text and rendered states still need visual review. No WCAG conformance claim is made.
- `flutter analyze`: no issues. `flutter test`: 35/35 passed, including Community Feed widget checks at 360, 393, and 430 px. Chrome run produced no output and no listener on port 8772. Figma URL was inaccessible through the available reader. Screenshots and rendered visual QA remain pending.

## 2026-11-26 — V2 Phase 1.1 validation and stabilization

- Improved selected navigation and liked-count text contrast, retained 44 px header action targets, and prevented the resulting header overflow. Updated widget tests to scroll lazy list/sliver content into view before asserting its interactions; original assertions and flows remain covered.
- Added responsive Community Feed widget smoke checks at 360, 393, and 430 px. `flutter analyze` is clean and all 35 widget tests pass.
- Flutter web run/build commands stalled without output or a listening port; rendered visual review and screenshot capture remain pending.
- Applied the Crimson Nocturne theme foundation and editorial Community Feed pilot. Other screen families still need visual migration and review.

## 2026-11-21 — Community Feed

- Added a Community tab and local mock feed with circle, For You/Following filtering, likes, in-session comments, local search, and caption copy/share.
- Composer, member profile, and notifications identify unavailable local prototype flows without claiming publication or remote activity.

## 2026-11-20 — Profile genre preview and toast

- Rendered all saved profile genres as compact horizontal pill badges with an empty state.
- Styled profile save confirmations as rounded floating dark toasts and added mobile widget coverage.

## 2026-11-20 — Concert calendar and detail

- Added a month calendar to the existing Concerts screen. It selects the nearest upcoming event date, marks event days, lists all events for the selection, and shows empty states; events still use the existing `demoConcerts` source and GoRouter purchase flow.
- Expanded Concert Detail with shared local Follow state, event start time, explicit unavailable-data fallbacks, artist-profile navigation, and same-genre local recommendations.
- Added widget coverage for initial/changed dates, empty calendars/dates, multiple same-day events, event detail navigation, Follow, and ticket selection.
- Verification: `flutter analyze` clean; all 28 widget tests pass. Chrome launched, but visual screenshot inspection was unavailable through the browser access host; the Figma desktop window was minimized.

## 2026-11-20 — Curated Discover story interactions

- Changed curated story thumbnails to square edge-to-edge images using `BoxFit.cover`; each complete card now opens its matching nested story detail route.
- Added an editorial filter selector. Newest and popular options are visibly disabled because local story data has no date or popularity fields; the detail view discloses that full article content is unavailable.
- Added widget tests for square image geometry, tapping the thumbnail to open story detail, and filter availability.
- Verification: `flutter analyze` clean; all 25 widget tests pass. Chrome launched, but computer-use inspection was blocked because browser URL detection failed, so visual rendering was not inspected.

## 2026-11-20 — Discover featured recommendation

- Removed the unsupported play affordance from the LOW HUMS recommendation card and expanded the explanation and artist-profile CTA across the card width.
- Updated the existing Discover navigation test to assert that the unavailable preview control is absent.
- Confirmed the Discover implementation includes the brief's local artist shelves and curated story content; story detail destinations and streaming previews are not implemented.
- Figma MCP and browser visual inspection were unavailable in this session, so frame-level comparison remains incomplete.

## 2026-11-20 — Home event data consistency

- Updated Home concert cards to read event IDs, titles, dates, artwork, and venues from the shared local Concerts catalog.
- Direct Figma inspection and visual comparison were unavailable in this session; frame geometry and asset pairing remain `NEEDS CONFIRMATION`.

## 2026-11-20 — Artist Profile structure pass

- Expanded Artist Detail with local bio, release cards, listening search links, related concerts, image gallery, similar artist navigation, persistent demo follow, and save-to-collection membership.
- Added `url_launcher` for opening Spotify and YouTube Music search results; no backend, official artist links, or synced collection membership is provided.
- Updated Discover, implementation tracker, status, and known-issues documentation. Figma frame geometry and visual comparison remain unverified because node-level Figma context was unavailable.
- Verification: `flutter analyze` clean; all 23 widget tests pass. Browser host was unavailable, so no 393×852 screenshot or visual Figma comparison was obtained.

## 2026-11-20 — critical frontend repair

- Repaired ticket quantity limits and dynamic totals; added shared local booking data across order, result, My Tickets, and ticket detail.
- Added local payment-method selection and validated card form; removed separate success/failure test actions. No card data is stored/sent and booking remains unverified.
- Added ticket detail and a single My Tickets route used by Home/Profile, with guest login return routing.
- Added Artist Detail links from Home/Discover and explicit unavailable audio-preview feedback.
- Updated focused widget coverage and this status/known-issues/booking documentation.
- Verification: `flutter analyze` clean; `flutter test` passes all 22 tests.

## 2026-11-20 — Figma alignment and frontend refinement

- Updated Home/Discover artist cards and Home/Concerts cards to use full-area photography with a restrained dark gradient and overlaid labels while retaining card navigation.
- Reworked Artist Detail into an image-led hero with overlaid name/genre, local concert links, and the existing genre CTA.
- Updated Figma reference notes from the supplied official file; individual-frame pixel comparison remains limited by the disconnected/sync-warning state.
- Routed music artist search results to Artist Detail, and distinguished artist pages using existing local catalogue/recommendation copy; unavailable releases remain explicitly unlisted.
- Added widget coverage for Discover music search routing to Artist Detail.
- Unified Material components on the existing dark/lime palette and Oswald/Space Grotesk typography; added source-based Figma mapping records with unknown frame-level values explicitly marked.
- Inspected Chrome preview at 393×852 for Home, Discover, and Artist Detail; no visible runtime exception appeared in the console.

## 2026-11-20 — initial documentation

- Added Codex instructions and source-based project documentation map/status. That initial pass did not change application source.
# 2026-11-20

- Expanded Profile with location editing, a local journal preview, and added music preference genres; removed unsupported minimum genre validation.
- Unified Profile collection cards and collection detail around the existing local demo catalog.
- Updated profile documentation and test setup for saved-only collections.

