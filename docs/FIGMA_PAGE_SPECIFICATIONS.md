# Figma page specifications and Flutter mapping

> **Status:** This is a traceable implementation inventory, not a completed Figma specification. Figma MCP is unavailable and node-level frame data could not be read. Frame node IDs, dimensions, child hierarchy, exact measurements, visual states, and prototype destinations are `NEEDS CONFIRMATION`. Do not infer them from route names.

| Feature / frame family requested | Flutter implementation | Observed implementation status | Figma frame/node data |
|---|---|---|---|
| Splash, loading, Welcome/onboarding | `lib/features/onboarding/{splash_screen.dart,welcome_screen.dart}` and shared loading | Local startup/onboarding flow exists | `NEEDS CONFIRMATION` |
| Login/Register | `lib/features/onboarding/auth_entry_screen.dart` | Local email marker only; no provider/backend | `NEEDS CONFIRMATION` |
| Home / scrolled Home | `lib/features/home/screens/home_screen.dart` | Static/local sections; cards and main navigation work | `NEEDS CONFIRMATION` |
| Discover: Music, People, Collections | `lib/features/discover/discover_screen.dart` | Local search/filter/follow/dismiss/refresh; artist results open Artist Detail | `NEEDS CONFIRMATION` |
| Artist/Band Profile / Artist Detail | `lib/features/discover/artist_detail_screen.dart` | Local image hero, catalogue notes, concert links, genre CTA; no linked releases | `NEEDS CONFIRMATION` |
| Album/Song Detail | No route/screen identified | Not implemented; search result uses local informational feedback | `NEEDS CONFIRMATION` |
| Concert listing and Concert Details | `lib/features/concerts/screens/concert_screen.dart` | Local event list and detail routes | `NEEDS CONFIRMATION` |
| Ticket Selection | `TicketSelectionScreen` in `concert_screen.dart` | One data-backed ticket type; quantity 1–5 | `NEEDS CONFIRMATION` |
| Reserved Seat / Festival Area Selection | No route/screen identified | Not implemented; ticket tier/inventory product rules absent | `NEEDS CONFIRMATION` |
| Order Summary, Payment, Payment Result | `lib/features/concerts/screens/demo_checkout_screen.dart` | Local total/payment form/result, no financial transaction | `NEEDS CONFIRMATION` |
| Ticket Confirmation, My Tickets, Ticket Detail | `DemoPaymentResultScreen`, `MyTicketsScreen`, `ticket_detail_screen.dart` | Locally persisted unverified booking; no valid entry ticket/QR | `NEEDS CONFIRMATION` |
| Profile, Edit Profile, Music Preferences | `ProfileScreen`, `EditProfileScreen`, `EditMusicPreferencesScreen` in `profile_screen.dart` | Local profile/preferences | `NEEDS CONFIRMATION` |
| Journal, Review Detail/Create/Edit | `lib/features/profile/journal_screen.dart` | Local journal CRUD and rating; public review behavior absent | `NEEDS CONFIRMATION` |
| Saved/Explore Collections, Collection Detail | Profile, Discover, `collection_detail_screen.dart` | Local collection browsing/detail/save; create/edit sharing rules absent | `NEEDS CONFIRMATION` |
| Find Your People / user cards | People tab and suggested-user widgets in `discover_screen.dart` | Local follow/dismiss interaction; no account graph | `NEEDS CONFIRMATION` |
| Dialogs, sheets, validation, empty/loading/error states | Distributed across feature widgets | Some forms, snackbars and loading/error branches exist; exhaustive state inventory unavailable | `NEEDS CONFIRMATION` |

Use `docs/ARCHITECTURE.md` for route hierarchy and feature pages for observed behavior. This inventory must be expanded with actual frame names/node IDs and measured properties after Figma frame inspection becomes possible.
