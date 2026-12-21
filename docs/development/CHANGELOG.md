## 2026-12-09 — Guest auth gates and editorial ticket flow

- Added a shared Indonesian account-required dialog with a `Masuk / Daftar` action for profile edits, My Tickets and checkout, community publishing/bookmarks, and artist follows. Guests can still browse concert schedules, event details, and public profiles.
- Reworked ticket selection, order summary, payment selection, and the local result into warm editorial cards and a collectible stub. Payment methods and barcode are demo visuals; service fees are Rp0 and local bookings remain unverified.
- Updated widget coverage for guest gates, browseable concerts, clean guest avatars, and all ticket-flow states. `flutter analyze --no-pub` is clean and all 55 tests pass.
## 2026-12-10 — Unified public music catalog APIs

- Added a cached, eight-second-timeout catalog client for Jamendo, iTunes Search, MusicBrainz, and TheAudioDB. It merges tracks and artists, enriches profiles, and falls back source-by-source when requests fail.
- Home and Discover now load API results on entry, refresh, and debounced search. Artist Detail resolves registered profiles, remote artwork, bios, origin/genre metadata, and external audio previews.
- Added direct `http` dependency, release INTERNET permission, API configuration defines, and parsing/merge/offline tests. Audio previews open through the device's external handler.

## 2026-12-10 — Empty music catalog defaults

- Removed the hardcoded artist profiles, release artwork, music search results, and public collection/track seed lists. Concert schedule fixtures remain available.
- Home, Discover, artist detail, and collection discovery render warm editorial empty states; artist and release images use remote URLs when present and neutral placeholders otherwise.

## 2026-12-10 — In-app playback and music discovery

- Added `audioplayers` 6.7.1, compatible with the installed Flutter 3.38 SDK, and a shared playback service for URL previews. Home, Discover, and Artist Detail play buttons now use the in-app mini-player docked above navigation.
- Home now keeps a featured hero visible while the catalog loads or is empty, and fills it with the first API track/profile when results exist. Discover Music now has API-backed genre spotlights and artwork-led release cards; “Temuan Terkurasi” was removed from this feed.
- Added widget coverage for the Home hero, Discover genre layout, and playback state transitions. `flutter pub get`, `flutter analyze --no-pub`, and `flutter test` were run for this change.

# Changelog

## 2026-12-12 Discover clearance and floating mini-player

- Discover Music and ORANG feeds add 88 dp of bottom scroll clearance while a catalog track is active.
- The mini-player now renders as a rounded warm editorial card with a subtle border and shadow. Playing previews show an animated three-bar equalizer beside the `PRATINJAU 30 DTK` badge; transport, seek, Like/Save, and dismiss controls remain in place.
- Added widget coverage for active-track clearance, preview label and timer, and existing playback, preference, and dismiss controls.
- Validation: `flutter analyze --no-pub` reports 0 errors and four informational web interop notices; `flutter test` passes all 108 tests.

## 2026-12-12 Flutter Web MP3 source fallback

- Extensionless Jamendo `format=mp32` streams and Deezer MP3 previews now pass `audio/mpeg` to `UrlSource` for browser playback.
- A failed source load now triggers one fresh catalog lookup and retry, preferring a Deezer preview. Duplicate catalog tracks also retain the Deezer preview URL ahead of an extensionless Jamendo stream.
- Added PlatformException retry/MIME assertions and duplicate-track preview-priority coverage.
- Validation: `flutter analyze --no-pub` reports zero errors and four informational web interop notices; `flutter test` passes all 107 tests.

## 2026-12-12 consistent audio preview and URL recovery

- The shared player now displays and enforces a 30-second preview window. It seeks into full-length audio at a 30 percent highlight offset clamped between 25 seconds and 35 seconds before the end; short Deezer/iTunes clips start at zero based on decoded source duration.
- Missing, invalid, or expired Deezer CDN preview URLs are resolved through a fresh catalog lookup. Playback retries once after a load failure, exposes an observable error, and shows a short SnackBar when no preview works. Catalog and artist release controls indicate unavailable previews.
- Added coverage for preview offset boundaries, pre-cut and full-length playback, automatic stop, expired URL resolution, retry, and unavailable audio.
- Validation: `flutter analyze --no-pub` reports zero errors and four existing informational web interop notices; `flutter test` passes all 107 tests.

## 2026-12-12 artist concert authenticity and demo checkout

- Artist Detail now uses upcoming MusicBrainz artist-search results and Supabase rows with an exact artist/lineup match. Demo schedules, past events, and unrelated artists are excluded; empty results name the artist.
- Matching events are registered for detail routing. Events without a source price can exercise local demo checkout at a labeled Rp150,000 example price. Existing verification, duplicate lock, and QR bundle behavior remains local demo behavior.
- Added concert query regressions for empty, historical, unrelated, demo, matching lineup, registration, and fallback price behavior.
- Validation: `flutter analyze --no-pub` reports zero errors and four existing informational `dart:html` notices; `flutter test` passes all 102 tests.

## 2026-12-11 Deezer and Wikipedia artist search enrichment

- Added a conditional web JSONP client for Deezer search while native platforms use direct HTTP. Search merges Deezer artists, cover art, and playable track previews; browser searches skip iTunes requests.
- Artist enrichment now tries Indonesian Wikipedia and falls back to English for a matching biography and thumbnail. Generic genre labels and empty artist stubs are removed from artist results.
- Artist Detail now uses the targeted enriched profile and song search, then builds playable Popular Tracks from the profile's releases when track search has no results.
- Added payload, Indonesian/English Wikipedia fallback, generic-name filtering, and Artist Detail release-fallback regressions.
- Validation: `flutter test --reporter expanded` passes all 101 tests. `flutter analyze --no-pub` reports zero errors and four informational notices for the two web adapters using `dart:html`.

## 2026-12-11 Jaccard labels, account-scoped avatars, and resilient local tickets

- Normalized artist names and genres at profile boundaries; friend matching now guarantees a visible non-zero percentage for any real overlap, excludes self, and displays explicit shared-artist/genre badges in Discover, Community, and public profiles.
- Profile photos persist under the active account ID, use a local data URI for consistent avatar rendering, and sync `profiles.avatar_url` when Supabase is available. Community author mapping accepts data URIs as well as remote image URLs.
- Ticket records retain event details and remain locally accessible by account when the remote ticket table is unavailable. Supabase duplicate-lock responses still reject issuance; My Tickets filters to the active account and shows booking mode, seats, and non-splittable bundle details.
- Added regression tests for small non-zero Jaccard overlaps and visible labels, account-isolated photos, local ticket fallback, preserved remote duplicate locks, and per-account My Tickets access.
- Validation: `flutter test --reporter expanded` passes all 97 tests. `flutter analyze --no-pub` reports zero errors and two informational notices for the web Turnstile adapter's `dart:html` interop.

## 2026-12-11 community reply avatars and concert calendar stability

- Shared the profile photo widget across the profile header, community composer, and discussion replies. Replies prefer the current user's locally saved image bytes and use Supabase avatar URLs for remote authors.
- Concerts now keeps a screen-owned snapshot of upcoming events, retains artist-specific demo schedules when the service refreshes, and offers date-specific and all-upcoming calendar views. Calendar markers use the full event set regardless of followed artists.
- Added avatar rendering, artist schedule retention, and three-followed-artist calendar regressions.
- Validation: `flutter analyze --no-pub` reports zero errors and two informational web interop notices; `flutter test` passes all 91 tests.

## 2026-12-11 discovery, profile, and concert refinements

- Discover now exposes Music and People, uses canonical genre normalization, filters genre labels out of artist results, and provides text-free artwork fallbacks. Profile genre controls use the same supported genre list; the main profile no longer shows saved-collection panels, and the saved-track detail sheet is root-navigator based and full-width.
- Public profile suggestions exclude the current account and normalize genres/artists before Jaccard scoring. Profile reads select needed columns explicitly and parse Postgres text arrays. User follows and artist follows sync to profiles when Supabase is available; community replies render author identity.
- Artist Detail uses available catalog tracks/releases and upcoming artist concerts. Concert service filters expired events and presents labeled local showcase schedules when no upcoming source events exist; these schedules and prices are demo content.
- Added tests for genre normalization, Postgres arrays, shared-artist Jaccard scoring/self exclusion, artist concert fallback, and profile/Discover UI behavior. `flutter analyze --no-pub` reports zero errors (two informational web interop notices); `flutter test --reporter expanded` passes all 87 tests.

## 2026-12-09 — Clean guest profile presentation

- Guest resets now explicitly blank avatar URL and favorite genre metadata while clearing avatar bytes and saved profile/activity lists.
- Both Welcome and the auth-screen guest action enter the clean guest session; Profile displays a neutral avatar placeholder and no guest bio or stale saved items.
- Added widget coverage seeded with stale dummy profile, avatar, and saved activity data.

## 2026-12-09 — Account profile initialization and bounded profile sync

- New sign-ups immediately receive a clean local profile from the submitted name and email prefix; a five-second `public.profiles` upsert supplements the auth trigger.
- Sign-in clears stale local account data and imports the authenticated profile. Edit Profile renders local values immediately, refreshes remotely in the background, and bounds save sync to six seconds while preserving local saves on cloud failure.
- Added regression coverage for new-account profile initialization and local-first Edit Profile save behavior.

## 2026-12-08 — Session-only guest mode and clean profile identity

- Guest entry is now in-memory only; startup clears the legacy persisted bypass and requires either an active Supabase session or a guest choice from the current process.
- Guest entry clears stale local profile/saved state and shows `Tamu Indie` / `@guest`. Profile login and sign-out return to the auth flow; local demo credentials no longer grant Ticket access or route offline users into Home.
- Verification: `flutter analyze --no-pub` clean; all 51 tests pass.

## 2026-12-08 — Onboarding routing and refresh gesture guard

- Welcome now persists onboarding completion only when the user enters guest mode; startup still bypasses Welcome for a live Supabase session or an existing guest choice.
- Pull-to-refresh now tracks a vertical drag from the top, resets when the gesture scrolls into content, and requires a 72 px downward pull before showing the drag state. Kept the existing overlay and minimum display duration.
- Verification: `flutter analyze --no-pub` clean; all 50 widget and data tests pass, including unauthenticated Welcome and normal content-scroll cases.

## 2026-12-08 — Supabase auth and profile sync

- Added guarded Supabase initialization with support for `SUPABASE_PUBLISHABLE_KEY` and `SUPABASE_ANON_KEY`; guest/local mode remains available when config is absent or initialization fails.
- Wired email/password sign-up and sign-in, profile sign-out, and authenticated profile fetch/upsert for display name, username, bio, and favorite genres.
- Verification: `flutter analyze` clean; all 49 Flutter tests pass. The live SQL schema was unavailable in the workspace and through connected database tools, so no schema snapshot was produced.

## 2026-12-02 — Frontend interaction and content refinement

- Added a Home concert date-sort sheet and moved the Profile ticket entry point to Home; Profile now has one edit-profile entry and no journal entries, while journal data/routes remain intact.
- Grouped community stories by stable local owner ID, added owner-group swiping and sequence progression, and preview/display picked images using in-memory bytes. Share controls copy visible local text to the clipboard; unavailable notification controls were removed.
- Removed unsupported curated-story sort options and the incomplete-content callout. Unknown artist detail fallbacks no longer show synthetic biography, release, gallery, or similar-artist data.
- Guest ticket navigation now returns from local login to the intended destination; onboarding Login keeps a back path to Welcome.
- Profile followed-artist rows resolve against the same demo artist catalog as Artist Detail and open the matching profile; stored follows are normalized and de-duplicated.
- Removed card fields and card payment options from local checkout. The remaining e-wallet choice is labeled as a demo; added local invoice details and booking timestamps where available. No QR or valid ticket is generated.
- Verification: `flutter analyze --no-pub` reported no issues; all 40 tests across `test/widget_test.dart` and `test/demo_artist_data_test.dart` passed. Device-rendered visual QA was not run. Dark-mode implementation remains pending approved REDLINE Industrial Red token access because local design documentation conflicts.

## 2026-12-01 — Design direction baseline update (docs only)

- Recorded confirmed product and design decisions across `PRODUCT.md`, `docs/product/PRODUCT_DECISIONS.md`, `docs/design/DESIGN_SYSTEM.md`, `docs/design/DESIGN_SYSTEM_V2.md`, `docs/design/FIGMA_REFERENCE.md`, `docs/FIGMA_DESIGN_SYSTEM.md`, `docs/FIGMA_FLOW_SPECIFICATIONS.md`, `docs/FIGMA_COMPONENT_SPECIFICATIONS.md`, and `docs/PROJECT_OVERVIEW.md`:
  - Dual first-class theme system: Dark (*Nocturnal Acid-Lime* from Figma) and Light (*Warm Editorial* from implemented palette), supporting system appearance and a user-selectable theme preference.
  - Standardized 5-tab bottom navigation: Home, Community, Discover, Concerts, Profile.
  - Indonesia-first music catalog positioning (preserving international capability in product architecture).
- Documented existing contradictions between confirmed baseline and current Flutter implementation (`AppTheme.light` only, `home*` light aliases, non-Indonesian mock geography) without modifying Flutter source code, UI components, or assets.

## 2026-11-27 — Community stories and photo contrast

- Switched image text overlays to dark bottom scrims with light overlaid labels; kept surface text colors intact and made the Community circle header flexible.
- Added an in-session story model, full-screen five-second viewer with pause/tap navigation and like control, viewed avatar rings, and a camera/gallery composer with local metadata.
- Added `image_picker` and `permission_handler`, Android camera permission, and iOS camera usage text. Story data remains local and ephemeral; nothing is sent to Supabase.
- Verification: `flutter analyze --no-pub` reports no issues; all 36 widget tests pass, including story viewer and 360/393/430 px Community layouts.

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


## 2026-12-10 live concerts, community, and taste recommendations

- Removed hardcoded concert, story/member, post, and people fixtures and app-visible dummy imagery. Concert feeds now merge MusicBrainz Events and Supabase `concerts`; absent or unavailable sources keep the editorial empty state visible.
- Added Supabase-backed community post/profile reads and authenticated text posting. People cards use real profile image URLs or monogram fallbacks and show Jaccard taste-match scores.
- Added a Spotify-inspired explainable hybrid track ranker combining taste features with community interaction weighting, plus offline/unit and empty-state widget coverage.
- Validation: `flutter analyze --no-pub` reports no issues; all 63 tests pass. Database schema and RLS policies were not changed; remote reads/writes require matching deployed tables and policies.

## 2026-12-10 Home, Discover, and mini-player refinement

- Mini-player now shows artwork with neutral fallback, progress and duration, and guest-gated Like/Save controls. Liked or saved API tracks are immediately persisted into the Profile music collection using the existing local profile store.
- Home assigns distinct tracks/artists across its hero, musician rail, genre picks, and latest releases. Discover genre spotlights use dedicated queries, unique artwork representatives, deterministic normalized multi-entity search caching, and retain visible results while a new search is pending; bottom overscroll no longer triggers a reload.
- Concert cards enrich missing posters with catalog artist artwork or render a typographic editorial poster. Catalog artwork consistently falls back from artist image to release art to a monogram placeholder.
- Validation: `flutter analyze --no-pub` reports no issues; all 70 `flutter test` tests pass. The Profile collection remains local; Supabase collection sync is not implemented.
# 2026-12-11 — Social matching and profile sync fixes

- Standardized profile genre choices and local/remote normalization to the eight supported catalog genres. Artist follow changes sync normalized names to `profiles.followed_artists`; track likes/saves also trigger that sync.
- Normalized Jaccard comparisons and self-profile exclusion; persisted user follows through `profiles.following_user_ids`, added profile counts and immediate follow feedback, and attached authenticated author metadata to session replies.
- Verification: `flutter analyze --no-pub` passes. `flutter test` still has failures in previously modified catalog and Home/Discover widget work. No live Supabase integration test was run.


## 2026-12-11 checkout safeguards and regression tests

- Fixed the normalized genre-query fixture, Discover card interaction setup, and narrow text-free concert poster assertion.
- Added Perorangan (one ticket) and Rombongan/Kolektif (2–5, event cap supported), a human verification confirmation gate, persistent local device fingerprint, local per-account/per-device concert locks, and a single structured non-splittable QR bundle record with seat codes and lead-booker metadata.
- Added unit/widget coverage for booking caps, CAPTCHA gate, both lock rules, and QR bundle shape.
- Boundary: the client best-effort checks/inserts `concert_tickets` when that optional table exists; there is no deployed ticket schema, atomic issuance function, or server-side Turnstile verifier in this project. Local verification and locks remain demo safeguards; checkout does not take payment or create valid admission tickets. No database schema or RLS changes were made.
- Validation: `flutter analyze --no-pub` reports 0 errors (2 web interop lint infos); all 81 tests pass.
# 2026-12-15 — Bandsintown concerts, save feedback, and diagnostics

- Concerts now query Bandsintown for followed and catalog artists with bounded concurrency, a five-minute session cache, a Flutter Web JSONP fallback, and parsing for event, venue, lineup, and ticket-offer links. Optional Ticketmaster, MusicBrainz, and Supabase events are merged; missing or rejected API access shows diagnostics. Bandsintown multi-artist access may require authorization.
- Profile save feedback uses the root navigator and is awaited before the edit route closes; local profile data remains saved when cloud sync fails. Empty favorite genres now produce a warning.
- Added Bandsintown parsing/request and profile preference save tests; the concert empty state explicitly says there are no upcoming schedules.


## 2026-12-15 Supabase concerts and profile save feedback

- Concert schedule loading now relies on Supabase `concerts`; event submissions insert established table fields and remain session-only with a warning when the backend is not available. Added required-field, date, venue, Indonesia location, and non-negative Rupiah price validation.
- Profile saves retain local changes when cloud sync fails and show root-navigator feedback before closing the editor.
- Validation: `flutter analyze` completes with 0 errors/warnings and four existing informational web interop notices; `flutter test` passes all 118 tests.

## 2026-12-15 Home, Discover, stories, and concert fallback

- Home's featured carousel auto-advances and pauses during pointer interaction. Discover music results interleave artists and load eight additional tracks per request.
- Added shared community stories to Home and Community, with local 24-hour persistence, expiry cleanup, view deduplication, and optional Supabase metadata/view sync. Story images remain local because no Storage bucket contract is configured.
- Removed the concert submission flow. Empty Supabase schedules now use clearly labeled, date-relative illustrative Indonesian indie examples.
- Added focused story, track pagination, and carousel tests. Validation: `flutter analyze` reports no issues and `flutter test` passes all 125 tests.

## 2026-12-15 Story canvas and community music cards

- Replaced the Story input sheet with visual source selection and a full-screen 9:16 canvas. Gallery/camera and catalog-song sources open the preview, where floating text and a playable music sticker can be added before sharing.
- Routed Story viewing through the root navigator so it covers the app shell. Preserved progress, close, tap/hold navigation, viewer list, and reaction controls.
- Community post composer now searches the music catalog and attaches complete track metadata. Composer and feed cards use the shared preview player; vinyl rotation and waveform animate only during playback. If Supabase lacks attachment columns, the text post still publishes and the full card stays available in the local session feed.
- Validation: `flutter analyze` reports no issues; `flutter test` passes all 129 tests, including source/canvas, root viewer, catalog selection, and playback card checks.

## 2026-12-17 Profile music identity

- Expanded Profile with a tinted identity header, symmetric post/follower/following stats, concise genre pills, and a pinned playable anthem sourced from the latest music post with a local saved-track fallback.
- Added animated Profile tabs for user posts, locally saved music, and concert discovery. User posts are filtered from the existing `community_posts` table; no new Supabase columns or tables are required. Like history and concert bookmarks remain unavailable.
- Validation: targeted `flutter analyze --no-pub` reports no issues.

## 2026-12-17 Edit Profile music preferences

- Replaced the hardcoded favorite-artist choices with debounced results from the existing music catalog service, including artist avatars, loading skeletons, removable selections, and a six-artist limit.
- Expanded canonical genre/vibe choices and added a filter, animated selection chips, grouped rounded form sections, a bio character counter, and a sticky save button with loading feedback.
- Selected artists continue syncing through the existing `profiles.followed_artists` column; no schema changes are required.
- Validation: targeted `flutter analyze --no-pub` reports no issues.

## 2026-12-17 Home editorial refresh

- Added a local-time greeting, Discover shortcut, animated Quick Vibe pills that filter already-loaded catalog/community data, and a peeking hero carousel with its existing auto-scroll behavior.
- Varied Home sections with square playable release covers, an artist spotlight, date-ticket concert rows, shimmer loading, staggered entrances, and dynamic mini-player scroll clearance. Preview controls follow actual player state.
- Validation: `flutter analyze --no-pub lib/features/home/screens/home_screen.dart` reports no issues.

## 2026-12-21 Public repository safety and Android release pipeline

- Extended `.gitignore` for Supabase local configuration, environment files, Android signing material, and APK/AAB build artifacts. Confirmed no matching sensitive files are tracked; the local Supabase key was classified as publishable without printing its value.
- Added `supabase_config.example.json` and replaced the Flutter starter README with setup and release instructions. Supabase secret/service-role keys are explicitly excluded from client builds.
- Added a version-tag GitHub Actions release workflow that runs analysis/tests, creates client configuration from public Actions variables, signs the APK using Android keystore Actions secrets, and publishes the ArchiveTune-style universal APK with a checksum.
- Android Gradle release signing reads ignored `android/key.properties` when present and keeps the prior debug-signing fallback for local development.
- Validation: `flutter analyze` reports no issues; `flutter test` passes all 132 tests; `flutter build apk --release --dart-define-from-file=supabase_config.json` succeeds. Local APK signature is Android Debug because release signing secrets are not present in the workspace; GitHub publication requires configured upload-key secrets and Supabase variables.
