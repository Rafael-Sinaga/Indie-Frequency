# V2 Global Redesign Inventory

**Design authority:** [Design System V2](../design/DESIGN_SYSTEM_V2.md)  
**Inventory date:** 2026-11-26  
**Status:** Implementation tracker; V2 foundation and several screen compositions now exist.
**Verification boundary:** Locations and existing behavior are based on current source and project docs. Individual UI states are not exhaustively rendered or Figma-mapped; mark as **Needs verification** where applicable.

## Global foundations

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| App bootstrap | `lib/main.dart` | Warm Editorial fixed light theme | P2 | Supabase/bootstrap and route behavior preserved. |
| Global colors | `lib/app/theme/app_colors.dart` | Warm Editorial light palette | P1 | Cream/ivory hierarchy, ink text, crimson brand, blue/olive support; no active lime token. |
| Global theme | `lib/app/theme/app_theme.dart` | Material light theme | P1 | Buttons, inputs, chips, sheets, dialogs, snackbar, and surfaces use light semantic tokens. |
| Typography | `lib/app/theme/app_typography.dart` | Warm Editorial light-compatible | P1 | Oswald/Space Grotesk scale retained; base text theme now derives from light Material typography. |
| Spacing | `lib/app/theme/app_spacing.dart` | V2 spacing tokens | P1 | 4/8/12/16/20/24/32/40/48/64 px tokens are present. |
| Motion and press controls | `lib/app/motion/app_motion.dart` | Theme-aware controls | P1 | Existing transitions/reduced-motion behavior retained; primary button foreground uses warm ivory. |
| Bottom navigation | `lib/shared/widgets/app_bottom_nav.dart` | Warm light surfaces and crimson selection | P1 | Five branches and routing retained; responsive/rendered QA pending. |
| Loading image | `lib/shared/widgets/app_loading_image.dart` | Light semantic surfaces | P2 | Placeholder and fallback use the warm light surface hierarchy. |
| Loading screen | `lib/shared/widgets/app_loading_screen.dart` | Warm light palette | P2 | Pale crimson atmosphere, crimson mark, and light progress state. |
| Skeletons | `lib/shared/widgets/app_skeleton.dart` | Light semantic surfaces | P2 | Shimmer uses warm ivory/elevated surfaces; rendered contrast still needs review. |

## Onboarding and authentication

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| Splash | `lib/features/onboarding/splash_screen.dart` | Light palette; composition intact | P2 | Warm crimson tint; local startup navigation preserved. |
| Welcome | `lib/features/onboarding/welcome_screen.dart` | Warm light palette; composition intact | P2 | Image-led intro retained; onboarding behavior preserved. |
| Login/Register | `lib/features/onboarding/auth_entry_screen.dart` | Shared light form theme; local flow intact | P2 | Local email marker only; preserve current auth boundary. |
| Onboarding preferences | `lib/features/onboarding/onboarding_preferences.dart` | Needs verification | P3 | Data/flow support file; determine whether it renders UI. |
| Local auth store | `lib/features/onboarding/local_auth_store.dart` | UI only / local behavior | P3 | Data utility rather than screen; no visual redesign unless it owns UI. |

## Main destinations and detail screens

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| Home | `lib/features/home/screens/home_screen.dart` | V2 composition update; mock data | P2 | Increased editorial spacing and feature artwork prominence; preserve destinations. Rendered check pending. |
| Community Feed | `lib/features/community/community_feed_screen.dart` | V2 composition | P1 | Editorial feed pilot with local interactions; responsive widget coverage exists, rendered review pending. |
| Community feed data | `lib/features/community/data/community_feed_data.dart` | Mock data | P3 | Data support; not a visual surface. |
| Discover | `lib/features/discover/discover_screen.dart` | Editorial layout; V2 palette | P2 | Search, tabs, filters, stories, and local actions retained; inspect rendered states. |
| Artist Detail | `lib/features/discover/artist_detail_screen.dart` | Image-led editorial layout; V2 palette | P2 | Local actions and supporting content retained; inspect rendered states. |
| Curated Story Detail | `lib/features/discover/curated_story_detail_screen.dart` | Editorial reading layout; V2 palette | P2 | Metadata-only content; unavailable full story remains disclosed. |
| Curated story data | `lib/features/discover/data/curated_story_data.dart` | Mock data | P3 | Content records, not a visual surface. |
| Concerts list/calendar | `lib/features/concerts/screens/concert_screen.dart` | Editorial layout; V2 palette | P2 | Includes listing and detail/ticket selection; local rules unchanged. |
| Concert detail | `lib/features/concerts/screens/concert_screen.dart` | Existing V1; mock data | P2 | Review detail content, fallbacks, follow state and CTA. |
| Ticket selection | `lib/features/concerts/screens/concert_screen.dart` | Existing V1; UI only/local | P2 | One ticket type, quantity 1–5; preserve current rules. |
| Checkout/order/payment/result | `lib/features/concerts/screens/demo_checkout_screen.dart` | Existing V1; UI only/local | P2 | No real payment. Preserve validation and unverified booking disclosure. |
| Ticket detail | `lib/features/concerts/screens/ticket_detail_screen.dart` | Existing V1; mock/local booking | P2 | Must not imply valid admission ticket. |
| Concert demo catalog | `lib/features/concerts/data/concert_demo_data.dart` | Mock data | P3 | Data support; do not change catalog for visual pass. |
| Demo booking store | `lib/features/concerts/data/demo_booking_store.dart` | Mock data / local persistence | P3 | Local unverified bookings; no visual redesign unless UI included. |

## Profile and personal music records

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| Profile and profile edit/preferences/My Tickets | `lib/features/profile/profile_screen.dart` | Editorial profile; V2 palette | P2 | Local stores and routes/actions retained; rendered forms/states need review. |
| Journal | `lib/features/profile/journal_screen.dart` | V2 shared theme; local data | P2 | CRUD and rating remain local; detailed visual refinement and rendered review remain. |
| Collection detail | `lib/features/profile/collection_detail_screen.dart` | V2 typographic archive composition | P2 | Local save/detail behavior retained; no collection artwork is present in source data. |
| Profile data store | `lib/features/profile/data/local_profile_store.dart` | Local persistence | P3 | Data support, not visual surface. |
| Collection data | `lib/features/profile/data/local_collection_data.dart` | Mock/local data | P3 | Data support, not visual surface. |
| Ticket navigation helper | `lib/features/profile/ticket_navigation.dart` | Needs verification | P3 | Routing helper; no direct visual surface. |

## Coverage and known gaps

| Item | Current status | Follow-up |
|---|---|---|
| Implemented screens | Source inspected; rendered verification pending | Route families are documented above. Home/collection layout adjustments and shared V2 styling are implemented; many pre-existing editorial compositions were retained. Review every route visually before approval. |
| Shared widgets | Partially verified | Shared theme, motion, nav, image, loading and skeleton identified; inventory additional reusable widgets during feature pass. |
| Dark-theme references | Targeted source scan complete | Active app surfaces, text, artwork scrims, and relevant icons now use light tokens. Dark ink and deep crimson remain as intentional text/brand primitives. Check any additional assets if new usages are added. |
| Hardcoded styling | Needs verification | Feature files define local text, borders, radii, gradients and colors; exhaustive widget-by-widget catalogue not completed. |
| Figma mapping | Needs verification | Figma node/frame access unavailable; do not infer exact frames or prototype states. |
| Album/Song Detail | Not implemented (verified) | No route/screen; Discover produces informational feedback only. |
| Community Post Detail | Not implemented (verified) | No standalone route/screen; comments use an in-place sheet. |
| Notifications | No dedicated screen (verified) | Information dialog/action only; no notifications route. |
| Settings | No screen/route found (verified in focused source/docs) | Do not include as a redesign page without future evidence. |
| Responsive/rendered QA | Needs verification | Validate at 360, 393, 430 px and inspect screenshots; no V2 screen render has been verified. |
| Functionality preservation | Required | Keep routes, local/mock distinctions, data models, business rules and existing interactions intact. |

## Warm Editorial light-theme validation order

1. Run analyzer and the full widget suite after the light-theme conversion.
2. Inspect every route and overlay at 360, 393, and 430 px, including auth, checkout, journal, tickets, and empty/loading/dialog states.
3. Review contrast, artwork scrims, icon visibility, and selected/disabled/focused states in the rendered app.
4. Compare compositions with the readable Figma reference when access is available; keep unverified frame details marked as such.
5. Record screenshots and any remaining dark surfaces before marking visual approval.
## Route and page verification (targeted)

The route table below was checked against `lib/app/router/app_router.dart`. Figma mapping is limited to the names/reference already present in local Figma documentation and the supplied Community Feed brief; no other frame IDs are available.

| Implemented route/screen | Source location | Figma mapping | Current behavior boundary |
|---|---|---|---|
| Splash, Loading, Welcome, Login, Register | `lib/features/onboarding/`; `lib/shared/widgets/app_loading_screen.dart` | Onboarding/auth families appear in `docs/FIGMA_PAGE_SPECIFICATIONS.md`; exact frames/nodes unverified | Local onboarding; auth records email marker only. |
| Home | `lib/features/home/screens/home_screen.dart` | Home family documented; exact frame/node unverified | Local/static content. |
| Community Feed | `lib/features/community/community_feed_screen.dart` | User-provided reference frame `305:23`, “Indie Frequency — Community Feed · Untukmu,” 393×852; actual Figma frame not accessed here | Mock feed; local/in-memory actions. |
| Discover | `lib/features/discover/discover_screen.dart` | Music/People/Collections families documented; exact frames/nodes unverified | Local catalog/search/filter and interactions. Album/song results provide informational feedback; no detail route/page found. |
| Artist Detail | `lib/features/discover/artist_detail_screen.dart` | Artist/Band Profile family documented; exact frame/node unverified | Local representative data and actions. |
| Curated Story Detail | `lib/features/discover/curated_story_detail_screen.dart` | Story/frame mapping unverified | Metadata-only local detail. |
| Concert list/calendar, Concert Detail, Ticket Selection | `lib/features/concerts/screens/concert_screen.dart` | Concert Details and Ticket Booking families are named in Figma reference docs; exact node mapping unverified | Local event catalog; one ticket type and quantity 1–5. |
| Order, Payment, Result | `lib/features/concerts/screens/demo_checkout_screen.dart` | Order/Payment family names documented; exact frames/nodes unverified | Local simulation; no transaction. |
| My Tickets and Ticket Detail | `lib/features/profile/profile_screen.dart`; `lib/features/concerts/screens/ticket_detail_screen.dart` | Ticket family names documented; exact frame/node unverified | Locally stored unverified bookings, not valid admission tickets. |
| Profile, Edit Profile, Music Preferences, Saved Collections | `lib/features/profile/profile_screen.dart` | Profile and Personal Library/Collections families named in Figma docs; exact nodes unverified | Device-local state. |
| Collection Detail | `lib/features/profile/collection_detail_screen.dart` | Collection family documented; exact frame/node unverified | Local demo collection/detail/save behavior. |
| Journal | `lib/features/profile/journal_screen.dart` | Personal Library/Journal mapping not exact; frame/node unverified | Local CRUD and rating. |

### Requested potential pages checked

- **Album/Song Detail:** not implemented as a route or screen. Discover docs say album/song results show local informational feedback only. Keep as **not implemented**; do not add a redesign row for a nonexistent page.
- **Community Post Detail:** no route or standalone page found. Community comments open an in-place modal bottom sheet (`_CommunityCommentsSheet`) in `community_feed_screen.dart`; this is a component/state to redesign, not a Post Detail page.
- **Notifications:** no notification route or dedicated screen found. Community has a notification information dialog (`_showNotifications`); Home documentation describes a notification action that reports the integration unavailable. Include notification dialogs/states under their owning screens, not as a standalone Notifications screen.
- **Settings:** no settings route/screen or settings feature documentation found in the focused route/docs checks. Do not add a Settings page unless later source/product scope establishes one.

## Additional shared and feature-local components to include

| Component area | Verified location | Migration note |
|---|---|---|
| Loading image / loading / skeleton family | `lib/shared/widgets/app_loading_image.dart`, `app_loading_screen.dart`, `app_skeleton.dart` | Includes image fallback, animated loading brand mark/bars, skeleton card/list. Inspect motion and status states as well as color. |
| Press-scale interaction and primary action helper | `lib/app/motion/app_motion.dart` | Motion/reduced-motion behavior is retained; primary action helper now uses warm-ivory foreground on crimson. |
| Concert-local reusable widgets | `concert_screen.dart`: calendar, concert list card, concert search, event info, primary button, eyebrow, unknown-concert state | These are private feature components, not shared widgets; keep concert-specific variants and redesign their states. |
| Community-local reusable widgets | `community_feed_screen.dart`: comments sheet, search dialog, circle item, feed tab button, post card, plus composer/empty/dialog states | No standalone post detail; cover modal and post interaction states with Community. |
| Journal-local form | `journal_screen.dart`: `_JournalEntryDialog` | Include create/edit/validation dialog styling. |
| Profile-local reusable UI | `profile_screen.dart` contains profile edit/preferences/tickets/collection widgets and local field/card/toast helpers | Inventory these with Profile; local styling can bypass global theme tokens. |
| Discover-local components | `discover_screen.dart` and `artist_detail_screen.dart` define screen-specific cards, filters, controls, and content sections | Audit feature-local text styles, colors, borders, radii, overlays and media treatment; token migration alone will not cover composition. |

The shared-widget and feature-local component lists are source-confirmed examples, not an exhaustive widget-by-widget style inventory. Private helper widgets may exist in feature files not named above; inspect them during each screen migration without rescanning unrelated project files.

## Figma mapping status

Only the Community Feed frame ID and dimensions are explicitly available in the supplied brief (`305:23`, 393×852); they are a provided reference, not a frame inspected in this task. Local Figma docs name screen families such as Home, Discover, Concert Details, Artist Profile, Payment, Ticket Booking, Profile, Personal Library, and Search but explicitly lack verified frame/node mappings. All screen-to-frame mappings beyond the cited Community reference are therefore **unverified**. No IDs are inferred from route names.
