# Indie Frequency — Comprehensive Design Audit

**Audit date:** 2026-11-26  
**Scope:** Documentation and focused Flutter source review. No application code was changed.  
**Evidence rule:** “Observed” means documented or present in source. Figma node-level properties and prototype reactions were not accessible; visual alignment is not claimed.

## 1. Executive Summary

Indie Frequency is a dark, editorial Flutter prototype combining independent-music discovery, personal music journaling, a local community feed, concert exploration, and profile/collection tools. The product identity is reflected in the feature mix and visual direction, though Home and Discover currently rely on static demo catalogs, Discover preferences do not personalize ranking, and community activity is local/in-memory. Concert checkout is a navigable local simulation and does not process payments or issue admission tickets.

The project has a shared dark/lime theme, Oswald display type, Space Grotesk UI type, spacing constants, and reusable bottom navigation. The app is organized into feature folders and uses GoRouter with five persistent tabs. Existing records report clean analyzer and passing widget tests as of 2026-11-20; these checks were not rerun for this audit.

**Key limitation:** The official Figma file could not be inspected at readable frame/node level in this environment; no Figma connector is available. Existing Figma records corroborate that the desktop board was previously visible but detailed frame inspection failed. Therefore the screen-by-screen Figma analysis and Figma-vs-Flutter visual comparison remain pending. Existing Chrome observations are recorded for selected screens, but no rendered screenshots were inspected during this audit.

## 2. Product Identity and Vision

The product is intended to connect preference-led discovery, personal documentation, social music interaction, independent artist exposure, and concerts. The existing feature structure supports each pillar: Discover and Home surface artists/stories/events; Journal records personal listening notes; Community provides a feed; Concerts and ticket screens explore events; Profile groups preferences and collections.

Current coherence is **partial**. Product sections coexist, but their data is mostly demo/local: saved music preferences do not affect Discover ranking; community does not publish or sync; artist metadata is representative mock content; and concert records are local. Thus the prototype communicates the intended breadth, but does not yet demonstrate an integrated personalized/social service. This is an implementation observation, not a proposed change to product vision.

## 3. Overall Figma Design Analysis

Existing references describe a dark editorial direction with lime accents, image-led cards, Oswald display headings, and Space Grotesk UI/body typography. The supplied inventory in existing documentation reports three pages and 81 frames, but those counts were not independently verified in this session. No reliable page-by-page frame inventory, component properties, exact colors from nodes, dimensions, responsive constraints, or prototype reactions could be inspected.

The documented visual reference presents compact mobile screens and a board overview. Per-screen hierarchy, scrolling/fixed behavior, states, transitions, and responsive behavior are **NEEDS CONFIRMATION**. Do not treat the following screen map as a complete Figma inventory.

## 4. Screen-by-Screen Design Audit

This is a source-based implementation map, not a detailed Figma screen audit. Visual details below are included only where source/docs establish them.

| Screen/family | Observed Flutter composition and interaction | Figma observations / limitation |
|---|---|---|
| Splash, loading, Welcome, Login/Register | Local startup/onboarding routes; auth stores an email marker only. | Frame hierarchy, copy, states, and motion: **NEEDS CONFIRMATION**. |
| Home | Editorial/artist and concert discovery content; local/static content and links into Discover, Concerts, Profile, tickets, and artist detail. Home concert cards use shared local concert records. | Frame composition, section order, card density, and crops: **NEEDS CONFIRMATION**. |
| Community | Header, circle row, For You/Following filters, local mock posts, search, in-memory likes/comments, caption copy/share. Composer, notifications, and member profiles are unavailable flows. | The cited feed reference is frame `305:23`, 393×852 per user brief; frame itself was not opened. Scrolling and sticky behavior: **NEEDS CONFIRMATION**. |
| Discover | Music/People/Collections tabs; local search/filter/genre chips, featured artist, artist cards, scene/genre shelves, curated stories. Artist opens local detail; story opens metadata-only detail; audio preview and full story are unavailable. Latest/popular sorting is disabled without metadata. | Per-screen dimensions, typography, hierarchy, states, transitions: **NEEDS CONFIRMATION**. |
| Artist Detail | Image-led hero, local bio/release/gallery examples, local follow/save actions, external music search links, related local concerts, similar artist and genre navigation. | Exact artwork mapping, crop, frame layout, interaction design: **NEEDS CONFIRMATION**. |
| Concert list/calendar and detail | Local demo catalog, calendar selects nearest upcoming date and lists matching events; detail exposes available event fields and explicit fallbacks. | Event/listing states, filters, screen geometry: **NEEDS CONFIRMATION**. |
| Ticket selection/order/payment/result | One `Reguler` type and event price; quantity 1–5; local form validation and local result. No transaction or inventory reservation. | Payment variants, states, confirmation/disclaimer design, transitions: **NEEDS CONFIRMATION**. |
| My Tickets/Ticket Detail | Reads locally stored booking; status is unverified; no QR/admission validity. | Frame states and visual treatment: **NEEDS CONFIRMATION**. |
| Profile/Edit/Preferences | Local profile fields and selected genres; avatar remains bundled; preferences do not personalize Discover. | Guest/account states, settings, profile hierarchy: **NEEDS CONFIRMATION**. |
| Journal/Review | Local create/edit/delete, 1–5 rating, listening notes; private/device-local in current behavior. | Detail, validation, search/filter/sort, privacy states: **NEEDS CONFIRMATION**. |
| Collections | Local demo collections and save/detail behavior; ownership/visibility/create/edit policy is not established. | Collection screens/states and component variants: **NEEDS CONFIRMATION**. |
| Album/Song detail, seat/area selection, public profiles | No corresponding Flutter route/screen identified in current mapping. | Whether these exist in Figma and are in scope: **NEEDS CONFIRMATION**. |

## 5. Design System Assessment

Source has shared tokens in `lib/app/theme/`: palette, typography, spacing, plus a shared Material theme. Colors include background `#121412`, surface `#252B25`, raised surface `#3A4139`, lime `#B8F36B`, primary text `#F1F0E8`, secondary text `#B3B8AF`, border `#303730`, and overlay `#080A08`. `AppSpacing` defines 4, 8, 12, 16, 24, 32, and 48. `AppTypography` uses Oswald for display and Space Grotesk for body/UI, with text-theme values defined in source. The shared bottom navigation is 74 px high with five branches; it defines asymmetric outer radii and a selected lime state.

This is a useful common baseline, but it is not proof of full screen-level consistency: feature widgets include local styling, and exact Figma token assignments/variants could not be compared. Button/card variants, component dimensions, icon consistency, responsive breakpoints, accessibility targets, and Figma-to-token mapping remain **NEEDS CONFIRMATION**. Existing docs establish a Home width cap of 430 px; a complete responsive rule set is not documented.

## 6. Flutter Architecture Assessment

- **Organization:** `lib/app/`, `lib/features/`, and `lib/shared/`; feature folders separate onboarding, Home, Community, Discover, Concerts, and Profile.
- **Routing:** GoRouter starts at splash and uses `StatefulShellRoute.indexedStack` for Home, Community, Discover, Concerts, and Profile. Nested routes cover artist/story detail, concert/ticket/order/payment/result, profile subpages, journal, collections, and tickets.
- **State/data:** SharedPreferences backs onboarding, local auth marker, profile, preferences, collections/journal/follow/save state, and booking records. Several transient Community actions are in memory.
- **Reusable UI/theme:** shared Material theme, bottom nav, loading/image/skeleton and motion widgets. Feature-specific presentation remains in feature source.
- **Services/backend:** no backend, payment gateway, production authentication, inventory, or synced social service is identified by inspected docs/source. No production repository/service boundary is documented for remote data.
- **Adaptability:** Home has a documented 430 px max width. Tests historically use 393×852 logical pixels. Smaller mobile, tablet, desktop, and device behavior are not verified comprehensively.

## 7. Figma vs Flutter Comparison

**Visual comparison status: pending for every screen.** The Figma board was not available at readable frame-level detail, and no rendered Flutter screenshots were inspected during this audit. The testing guide records earlier Chrome observations of Home, Discover, and Artist Detail at 393×852; this is not screenshot evidence available for this report and does not establish visual comparison.

Source behavior can be compared only at a broad level to the documented product/frame families: Home, Discover, community feed, artist detail, concerts/checkout, Profile, journal, and collections have corresponding Flutter areas. The mapping is partial or local as described above. No discrepancy is labeled Critical/High/Medium/Low without actual paired visual or interaction evidence. Frame-by-frame color, type, spacing, dimensions, icon, media, navigation, and interaction comparison remains **NEEDS CONFIRMATION**.

## 8. UX and Product Evaluation

- **Journey:** Startup → five-tab app shell is clear in route structure. Local Discover-to-artist/story and Concerts-to-booking paths exist. Auth policy and prototype transitions do not establish requirements.
- **Distinct roles:** Home aggregates discovery; Discover exposes music/people/collections; Community is a feed; Concerts lists events; Profile holds personal records. Their conceptual separation is visible, though data integration is incomplete.
- **Discovery and return value:** local refresh, search, filters, genre shelves, and stories provide prototype interaction. No live catalog, verified ranking, playback, or personalization exists; repeated-use value is therefore not validated.
- **Community:** local filters and reactions demonstrate a feed concept, but creation, profiles, notifications, persistence, and server social graph are absent.
- **Independent artists:** Artist Detail and local artist cards foreground the intended subject, but metadata/artwork is representative and unverified.
- **Concert connection:** events are reachable from Home, Concerts, and artist details using local records. Checkout demonstrates a flow but is not a real booking.
- **Potential friction:** preferences currently have no discovery effect; “Follow” and save behavior is local and does not imply a synced graph; checkout can produce an unverified local booking. UI copy explicitly discloses some unavailable actions and booking boundaries, per documentation.

These are implementation observations. Product policy, audience, ranking, moderation, privacy, and the desired production scope remain **NEEDS CONFIRMATION**.

## 9. Implementation Status Matrix

Statuses below use the requested vocabulary. “Completed” is reserved for verified local behavior, not production service readiness.

| Feature | Figma reference | Flutter location | Status | Known issue / follow-up |
|---|---|---|---|---|
| App shell/navigation/theme | App shell; exact frames unknown | `lib/app/router/`, `lib/app/theme/`, `lib/shared/widgets/app_bottom_nav.dart` | Partial | Routes and local navigation exist; frame visual comparison pending. |
| Onboarding/auth | Welcome, Login/Register family; node IDs unknown | `lib/features/onboarding/` | UI Only | Email marker only; production identity, session, recovery policy unknown. |
| Home | Home family; exact node unknown | `lib/features/home/screens/home_screen.dart` | Mock | Static/local content and working local links; ranking/live feed unknown. |
| Discover Music | Music discovery family | `lib/features/discover/discover_screen.dart` | Mock | Search/filter local; no remote catalog or personalization; story body/audio unavailable. |
| Discover People | People/follow family | `lib/features/discover/discover_screen.dart` | Partial | Local follow/dismiss; persistence/account graph unclear or absent per feature docs. |
| Collections | Collection family | Discover, Profile, `collection_detail_screen.dart` | Partial | Local browse/save; ownership and create/edit/share rules unknown. |
| Community feed | Frame `305:23` per user brief | `lib/features/community/community_feed_screen.dart` | Partial | Mock feed, in-memory interactions; publishing, profiles, notifications unavailable. |
| Artist Detail | Artist Profile family | `lib/features/discover/artist_detail_screen.dart` | Mock | Local content and actions; representative metadata/artwork, no official artist records. |
| Album/Song detail | Unknown | No route/screen identified | Pending | Confirm actual Figma inventory and scope before planning. |
| Concert list/calendar/detail | Concert family | `lib/features/concerts/screens/concert_screen.dart`, local data | Mock | Local catalog; event policies/inventory and verified Figma mapping unknown. |
| Ticket selection/order | Ticket/Order family | `concert_screen.dart`, `demo_checkout_screen.dart` | Partial | One type; quantity 1–5; local order only. Seat/area states not found. |
| Payment | Payment family | `demo_checkout_screen.dart` | UI Only | Form validation only; no gateway or transaction. |
| Ticket result/My Tickets/detail | Confirmation/Ticket family | checkout, profile, `ticket_detail_screen.dart`, `demo_booking_store.dart` | Partial | Local `unverified_local` booking; no valid ticket/QR. |
| Profile/edit/preferences | Profile family | `lib/features/profile/profile_screen.dart` | Partial | Local persistence; preferences do not affect Discover; avatar upload/sync absent. |
| Journal/reviews | Journal/Review family | `lib/features/profile/journal_screen.dart` | Completed (local) | CRUD/rating and local persistence documented; public review policy not established. |
| Responsive behavior | All mobile/tablet variants unknown | Feature screens/theme | Needs Verification | Only select 393×852 coverage and Home width cap documented; broad viewport matrix missing. |
| Backend/auth/payment integration | Not frame-specific | No integration identified | Pending | Requires confirmed product/service scope and dependencies. |

## 10. Known Issues

1. No production backend, identity, payment, inventory, or ticket issuance; local ticket records are not valid admission.
2. Local content and artist/event metadata are demo data; music preferences do not influence Discover ranking.
3. Community does not publish posts or sync its social graph; likes/comments are transient and notifications/profile flows are unavailable.
4. One ticket type and event-listed price are supported; commercial rules (fees, cancellation/refunds, inventory) are unknown.
5. Figma node-level audit, exact design measurements, complete frame inventory, and visual comparison remain unavailable.
6. README contains Flutter starter text; docs also record two uninspected DevTools Issues entries and incomplete physical/device/viewport QA.

## 11. Prioritized Recommendations

Priority reflects observed impact on the intended experience; it does not authorize implementation.

### P0 — Critical

- **No P0 established by this evidence.** The app routes to local prototype flows, and the user brief does not establish that production services are required for this stage. Production readiness cannot be inferred.

### P1 — High

- **Confirm intended demo vs production boundary.** Evidence: auth, payment, concert data, ticket, and community are local. A user could otherwise read local records as real account/payment/admission state. Affected: onboarding, checkout, My Tickets, Community. Resolution: confirm scope and ensure requirements/copy match it.
- **Complete Figma frame audit and paired visual review.** Evidence: official file is named, but node-level access and rendered screenshot comparison are absent. Affected: all screens. Resolution: inspect actual frames and compare with rendered Flutter screens before making alignment claims.
- **Clarify discovery integration.** Evidence: preferences are persisted but ignored by Discover; stories/artists are local and story body/audio unavailable. Affected: Discover/Profile. Resolution: confirm expected role of preferences and content data before implementation planning.

### P2 — Medium

- **Establish policies for social and personal data.** Evidence: no verified publishing, visibility, account graph, review-publication, or moderation rules. Affected: Community, Journal, Profile, Collections. Resolution: document decisions before turning local interactions into shared features.
- **Verify responsive/accessibility behavior.** Evidence: selected mobile viewport is documented; broader viewport/accessibility targets are not. Affected: navigation and all screen families. Resolution: define supported viewports and audit target screens/states.
- **Verify complete frame/state inventory.** Evidence: existing mapping is explicitly incomplete and frame IDs are mostly unknown. Affected: album/song, seat selection, profile/social and all overlays/states. Resolution: reconcile routes/screens against actual Figma inventory.

### P3 — Low

- **Resolve documentation hygiene.** Evidence: README starter text; DevTools entries were not inspected. Affected: project entry and diagnostics. Resolution: update README and inspect Issues if still applicable.
- **Record detailed component/token mapping.** Evidence: shared token baseline exists, per-component Figma variants do not. Resolution: document measured variants after Figma access is restored.

## 12. Documentation Quality Assessment

The existing docs are unusually explicit about local behavior, unverified booking/auth boundaries, and missing Figma access. The project overview, architecture, feature pages, product unknowns, implementation status, testing guide, known issues, and Figma mapping records are broadly consistent. The documentation correctly distinguishes source behavior from approved product rules.

Corrections/additions needed:

- Add this consolidated report and keep it clearly marked as source-based where visual audit evidence is absent.
- Reconcile test counts/dates across implementation status, testing guide, and changelog when the next verification is run; the status currently says 23 tests while later changelog entries report higher counts.
- README remains starter text (already noted).
- Clarify conflicting history about browser inspection: testing guide records selected-screen observation; changelog records other sessions where screenshot inspection was unavailable. These can both be true, but should be dated and scoped.
- Expand Figma mappings only after obtaining frame/node inventory; do not infer missing frames from route names.

No product decisions were rewritten. `IMPLEMENTATION_STATUS.md` was not changed because the focused review found its core boundaries consistent with source/docs and this audit did not independently execute all widget flows.

## 13. Missing Information and Verification Limitations

- Figma connector was not available in this session; the official file and cited frame could not be opened at node level. Existing docs report prior board overview visibility and a sync warning, but not detailed frame inspection.
- No rendered Flutter screenshots were inspected during this audit. Earlier documented browser observations are not equivalent to paired Figma comparison.
- The supplied 81-frame/6,724-node inventory is reported in existing docs as user-supplied and not independently verified.
- No tests/analyzer were rerun; existing validation records are dated 2026-11-20.
- This was a focused source/docs review, not a manual execution of every route or exhaustive accessibility/device audit.
- Business, monetization, audience, privacy, moderation, auth, event inventory, refund, review visibility, and production rollout rules remain **NEEDS CONFIRMATION**.

## 14. Recommended Next Development Steps

1. Obtain readable Figma access or an exported frame/node inventory, including the Community Feed reference and relevant states/components.
2. Capture rendered Flutter screens at agreed viewports and perform paired screen-by-screen comparisons; record evidence and severity only for observed discrepancies.
3. Confirm product decisions for prototype/production scope, discovery personalization, community publishing/privacy, identity, ticketing, and event policies.
4. Reconcile the complete frame inventory with current routes, feature docs, and the implementation tracker; mark unmapped items without inferring implementation.
5. Update implementation status and testing evidence after the next explicitly scoped verification pass; preserve local/prototype distinctions.
6. Prioritize development only from confirmed product requirements and verified design discrepancies.

## Appendix: References inspected

- `AGENTS.md` (present); `HANDOFF.md` (not present)
- `docs/PROJECT_OVERVIEW.md`, `docs/ARCHITECTURE.md`
- `docs/design/DESIGN_SYSTEM.md`, `docs/design/FIGMA_REFERENCE.md`
- `docs/development/IMPLEMENTATION_STATUS.md`, `KNOWN_ISSUES.md`, `TESTING_GUIDE.md`, `CHANGELOG.md`
- `docs/product/BUSINESS_RULES.md`, `PRODUCT_DECISIONS.md`, `USER_FLOWS.md`
- Feature docs for Home, Discover, Social, Concerts, Booking, Profile, Journal, Onboarding
- Figma design/page/component/flow specifications and implementation tracker
- Focused Flutter source: router, theme tokens, bottom navigation, Community screen, local booking store

## Addendum — Crimson Nocturne V2 transformation intake (2026-11-26)

The requested global transformation brief was reviewed. It identifies `docs/design/DESIGN_SYSTEM_V2.md` as the primary visual authority, but that file is absent in the workspace. The brief names the direction (dark editorial, crimson accent, Space Grotesk UI, Oswald editorial display), but does not provide semantic token values, contrast requirements, spacing/radius scales, or component specifications. Those details remain **NEEDS CONFIRMATION**; no values have been invented.

### Phase 1 source inventory

Implemented UI entry points found under `lib/`:

- App shell: `main.dart`; theme, motion and routing in `lib/app/`; shared bottom navigation, image/loading and skeleton widgets in `lib/shared/widgets/`.
- Onboarding/auth: splash, loading, welcome, auth entry; local auth and onboarding stores.
- Main destinations: Home, Community, Discover, Concerts, Profile.
- Secondary routes: Artist Detail, Curated Story Detail, concert detail, ticket selection/order/payment/result, Ticket Detail, collection detail, journal, profile edit/preferences, My Tickets.
- Local data/storage: community feed catalog, curated story data, concert demo data, local booking store, profile and collection data.
- No Album/Song Detail, Community Post Detail, or notification screen route was found in the inspected route/source inventory; the Figma existence/scope of these screens remains **NEEDS CONFIRMATION**.

### V1 styling footprint to replace after V2 is approved

`AppColors.homeAccent` is currently `#B8F36B` and is referenced broadly across theme, onboarding, shared widgets, and all feature areas. `app_motion.dart` also duplicates the accent as a literal `#B8F36B`. Other green-toned literal gradients remain in loading, splash, and welcome screens. The palette tokens are centralized in `lib/app/theme/app_colors.dart`, but many feature screens also define local typography, borders, radii, and component styles. A global pass therefore needs a token migration plus screen-level review; changing the central accent alone would not satisfy the brief's editorial composition requirement.

Fonts already use Space Grotesk for interface/body and Oswald for display in the shared theme and feature helpers. Existing spacing tokens are 4/8/12/16/24/32/48; existing radii and dimensions are also locally specified. Their V2 status cannot be assumed until the missing V2 specification is supplied or explicitly authored/approved.

### Transformation status

- Phase 1 inventory: source paths and broad V1 token footprint recorded; exhaustive widget-by-widget hardcoded-style catalogue and Figma frame mapping remain pending.
- Phase 2 foundations: **Blocked pending V2 semantic tokens/specification**.
- Phase 3 Community pilot: **Pending**.
- Phase 4 app-wide migration: **Pending**.
- Phase 5 visual verification: **Pending**; no rendered screens were inspected for this intake.
- No Flutter source, routes, data models, business rules, or implementation status were changed in this intake.

### Superseding implementation note — 2026-11-26

The intake addendum above describes an earlier state and is superseded: `docs/design/DESIGN_SYSTEM_V2.md` is now present and defines the approved palette, typography, spacing, radius, and interaction guidance. The shared V2 palette/dark theme are implemented, the lime token and green onboarding tint were removed, and several screen compositions have V2 updates. `flutter analyze` is clean and all 35 widget tests pass. Chrome did not start in the current validation attempt (no output and no listener on port 8772), so this audit does not claim rendered visual QA or complete visual approval. See the current [implementation tracker](../V2_GLOBAL_REDESIGN_INVENTORY.md) and [status](../development/IMPLEMENTATION_STATUS.md).

## Warm Editorial light-theme correction — 2026-11-26

The opening audit and earlier addenda above are historical snapshots from before the current visual correction. The active application theme is now fixed light (`ThemeMode.light`) with cream background `#F3EAE3`, ivory surfaces, dark ink type, crimson actions, and light artwork scrims. Shared controls, onboarding, navigation, and theme-dependent screen aliases have been migrated; local data, routes, and feature behavior are unchanged. Relevant icon SVGs were recolored for the light surfaces.

`flutter analyze` completed without issues; `flutter test` passed all 35 tests, including responsive Community widget tests at 360/393/430 px. Static contrast samples were 15.03:1 for ink on cream, 4.72:1 for secondary text on cream, and 4.61:1 for warm ivory on primary crimson. Muted `#8D7C75` is 3.36:1 on cream and should not be used for small body copy. These samples do not constitute a full WCAG review.

The provided Figma URL was inaccessible through the available reader, and the Chrome run produced no output or listener on port 8772. Rendered screen review, screenshots, and frame-by-frame comparison remain pending; no visual approval is claimed.