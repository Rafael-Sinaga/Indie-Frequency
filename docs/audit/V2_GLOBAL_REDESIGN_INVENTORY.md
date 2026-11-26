# V2 Global Redesign Inventory

**Design authority:** [Design System V2](../design/DESIGN_SYSTEM_V2.md)  
**Inventory date:** 2026-11-26  
**Status:** Source-based preparation only. No application source was changed.  
**Verification boundary:** Locations and existing behavior are based on current source and project docs. Individual UI states are not exhaustively rendered or Figma-mapped; mark as **Needs verification** where applicable.

## Global foundations

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| App bootstrap | `lib/main.dart` | Existing V1 | P2 | Theme applied at app root; preserve bootstrap behavior. |
| Global colors | `lib/app/theme/app_colors.dart` | Existing V1 | P1 | Central palette includes lime `#B8F36B`; replace with V2 semantic tokens. |
| Global theme | `lib/app/theme/app_theme.dart` | Existing V1 | P1 | Material component defaults currently use V1 accent. |
| Typography | `lib/app/theme/app_typography.dart` | Existing V1 | P1 | Fonts align in family; sizes/line-height need V2 mapping. |
| Spacing | `lib/app/theme/app_spacing.dart` | Existing V1 | P1 | Existing scale lacks V2 20/40/64 entries. |
| Motion and press controls | `lib/app/motion/app_motion.dart` | Existing V1 | P1 | Contains literal V1 lime default; preserve behavior and states. |
| Bottom navigation | `lib/shared/widgets/app_bottom_nav.dart` | Existing V1 | P1 | Five branches; lime selected state; verify all states/layouts. |
| Loading image | `lib/shared/widgets/app_loading_image.dart` | Needs verification | P2 | Shared media presentation; audit fallback and loading states. |
| Loading screen | `lib/shared/widgets/app_loading_screen.dart` | Existing V1 | P2 | Contains green-tinted gradient/lime; inspect animation and loading states. |
| Skeletons | `lib/shared/widgets/app_skeleton.dart` | Existing V1 | P2 | Shared surface colors/radii; check shimmer contrast and motion. |

## Onboarding and authentication

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| Splash | `lib/features/onboarding/splash_screen.dart` | Existing V1 | P2 | Green-toned literal gradient and lime accents. |
| Welcome | `lib/features/onboarding/welcome_screen.dart` | Existing V1 | P2 | Green-toned visual accents; preserve onboarding navigation. |
| Login/Register | `lib/features/onboarding/auth_entry_screen.dart` | Existing V1 | P2 | Local email marker only; preserve current auth boundary. |
| Onboarding preferences | `lib/features/onboarding/onboarding_preferences.dart` | Needs verification | P3 | Data/flow support file; determine whether it renders UI. |
| Local auth store | `lib/features/onboarding/local_auth_store.dart` | UI only / local behavior | P3 | Data utility rather than screen; no visual redesign unless it owns UI. |

## Main destinations and detail screens

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| Home | `lib/features/home/screens/home_screen.dart` | Existing V1; mock data | P2 | Replace lime styling and refine editorial hierarchy; preserve destinations. |
| Community Feed (pilot) | `lib/features/community/community_feed_screen.dart` | Existing V1; mock data | P1 — pilot | Lime accent appears across header, controls, dialogs and post interactions. Preserve local feed behavior. |
| Community feed data | `lib/features/community/data/community_feed_data.dart` | Mock data | P3 | Data support; not a visual surface. |
| Discover | `lib/features/discover/discover_screen.dart` | Existing V1; mock data | P2 | Search, tabs, filters, stories, cards and states; screen contains local styles. |
| Artist Detail | `lib/features/discover/artist_detail_screen.dart` | Existing V1; mock data | P2 | Media-led page, local actions and supporting cards; audit local styles. |
| Curated Story Detail | `lib/features/discover/curated_story_detail_screen.dart` | Existing V1; mock data | P2 | Metadata-only content; preserve disclosure of unavailable full story. |
| Curated story data | `lib/features/discover/data/curated_story_data.dart` | Mock data | P3 | Content records, not a visual surface. |
| Concerts list/calendar | `lib/features/concerts/screens/concert_screen.dart` | Existing V1; mock data | P2 | Includes listing and detail/ticket selection widgets; broad route source. |
| Concert detail | `lib/features/concerts/screens/concert_screen.dart` | Existing V1; mock data | P2 | Review detail content, fallbacks, follow state and CTA. |
| Ticket selection | `lib/features/concerts/screens/concert_screen.dart` | Existing V1; UI only/local | P2 | One ticket type, quantity 1–5; preserve current rules. |
| Checkout/order/payment/result | `lib/features/concerts/screens/demo_checkout_screen.dart` | Existing V1; UI only/local | P2 | No real payment. Preserve validation and unverified booking disclosure. |
| Ticket detail | `lib/features/concerts/screens/ticket_detail_screen.dart` | Existing V1; mock/local booking | P2 | Must not imply valid admission ticket. |
| Concert demo catalog | `lib/features/concerts/data/concert_demo_data.dart` | Mock data | P3 | Data support; do not change catalog for visual pass. |
| Demo booking store | `lib/features/concerts/data/demo_booking_store.dart` | Mock data / local persistence | P3 | Local unverified bookings; no visual redesign unless UI included. |

## Profile and personal music records

| Screen/component | Existing location | Current visual status | Redesign priority | Notes |
|---|---|---|---|---|
| Profile and profile edit/preferences/My Tickets | `lib/features/profile/profile_screen.dart` | Existing V1; local data | P2 | Contains multiple subpage widgets and local styles; preserve all routes/actions. |
| Journal | `lib/features/profile/journal_screen.dart` | Existing V1; local data | P2 | CRUD and rating are local; redesign list/form/empty/dialog states. |
| Collection detail | `lib/features/profile/collection_detail_screen.dart` | Existing V1; mock/local | P2 | Preserve local save/detail behavior. |
| Profile data store | `lib/features/profile/data/local_profile_store.dart` | Local persistence | P3 | Data support, not visual surface. |
| Collection data | `lib/features/profile/data/local_collection_data.dart` | Mock/local data | P3 | Data support, not visual surface. |
| Ticket navigation helper | `lib/features/profile/ticket_navigation.dart` | Needs verification | P3 | Routing helper; no direct visual surface. |

## Coverage and known gaps

| Item | Current status | Follow-up |
|---|---|---|
| Implemented screens | Partially verified | Listed source entry points and nested screen families; individually inspect each rendered screen and state during redesign. |
| Shared widgets | Partially verified | Shared theme, motion, nav, image, loading and skeleton identified; inventory additional reusable widgets during feature pass. |
| Lime references | Partially verified | Central `AppColors.homeAccent` and `app_motion.dart` literal confirmed; feature screens broadly use `homeAccent`; literal green gradients exist in splash/loading/welcome. Perform targeted residual scan after migration. |
| Hardcoded styling | Needs verification | Feature files define local text, borders, radii, gradients and colors; exhaustive widget-by-widget catalogue not completed. |
| Figma mapping | Needs verification | Figma node/frame access unavailable; do not infer exact frames or prototype states. |
| Album/Song detail, post detail, notification/settings routes | Pending / Needs verification | No corresponding screen route identified in existing mapping. Confirm Figma scope; do not invent paths/features. |
| Responsive/rendered QA | Needs verification | Validate at 360, 393, 430 px and inspect screenshots; no V2 screen render has been verified. |
| Functionality preservation | Required | Keep routes, local/mock distinctions, data models, business rules and existing interactions intact. |

## Recommended implementation order

1. Migrate semantic color, typography, spacing and radius foundations plus shared theme/components.
2. Redesign Community Feed as the pilot; validate its rendered screen and interaction states at all three widths.
3. Migrate Home, Discover, Concerts, Profile and their secondary screens.
4. Migrate onboarding/auth, story/artist/collection/journal/ticket/checkout details and all shared states.
5. Run residual V1 accent/style searches, inspect each screen/state for overflow/readability, and document visual evidence and remaining work.

This document is an inventory, not a claim that any screen has been redesigned or visually verified.
