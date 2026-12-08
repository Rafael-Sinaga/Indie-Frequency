# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Indonesian indie music fans looking to discover independent artists and local concerts, read curated music stories, connect with other fans, and keep a personal listening and concert journal.

## Product Purpose

Help Indonesian independent music fans discover artists and curated editorial stories, find and book live concerts (currently a local unverified demo, with real concert ticketing and payments planned), engage in a fan community feed, and record personal listening/concert journals and saved collections. Success means fans regularly return across all four pillars—discovery, live gigs, community, and personal reflection—rather than treating the app as a single-use checkout.

## Positioning

Unites independent gig discovery and concert ticketing with editorial music curation, fan community interaction, and a personal listening/concert journal in one mobile product built around the Indonesian indie music scene.

## Operating Context

Mobile app organized around onboarding/splash and a five-tab shell (Home, Community, Discover, Concerts, Profile), with nested flows for Artist Detail, curated story detail, multi-step concert ticket booking, My Tickets, Personal Library / Saved Collections, and Journal & Reviews. Currently runs with local catalogs and on-device `shared_preferences` / in-memory state while backend services and payment processing remain unconnected.

## Capabilities and Constraints

- **Core product pillars:** Concert discovery and ticket booking, editorial Discover feed (artists, curated stories, search/genre filters), Community feed (circle stories and feed interactions), and Personal Library / Journal & Reviews (1–5 ratings, listening notes, saved collections).
- **Bottom navigation (Confirmed):** Standardized on **five primary tabs**: **Home**, **Community**, **Discover**, **Concerts**, and **Profile**.
- **Theme system (Confirmed):** Both **Dark** (*Nocturnal Acid-Lime*, based on the official Figma palette) and **Light** (*Warm Editorial*, based on the implemented palette) are first-class design systems with equivalent visual quality, accessibility, and component coverage. The product supports system appearance and a user-selectable theme preference. *(Implementation gap: current Flutter code implements Light mode only.)*
- **Music catalog & geographic positioning (Confirmed):** **Indonesia-first** positioning—prioritize Indonesian independent artists, local music scenes, venues, concerts, and editorial stories, replacing geographically irrelevant placeholder content with Indonesian context while keeping the product architecture open to international music capabilities.
- **Ticketing boundary:** Real concert ticketing and payments are on the roadmap, but the current checkout creates a local `unverified_local` booking only—no payment processing, inventory reservation, QR code, or valid admission ticket exists yet.
- **Technical & data constraints:** Flutter/Dart codebase (`indie_frequency`) using local catalogs and on-device `shared_preferences`; no live payment gateway, audio playback, or server-synced auth/social graph is active yet (`supabase_flutter` is present in dependencies, but server sync is not connected).
- **Open policy decisions (NEEDS CONFIRMATION):** Key UI flows currently use Indonesian; whether the UI supports additional languages (e.g., bilingual/English), monetization/ticketing fee models, community moderation, public vs. private journal visibility, and formal success metrics remain undecided.

## Brand Commitments

- **Name:** Indie Frequency (`indie_frequency`).
- **Dual-theme visual commitment:** Dark (*Nocturnal Acid-Lime*, [Figma](https://www.figma.com/design/GGkcNBKp3Mmlp7sokqeqpI/Indie-Frequecy?node-id=2-6)) and Light (*Warm Editorial*, [DESIGN_SYSTEM_V2.md](docs/design/DESIGN_SYSTEM_V2.md)) are both authoritative design systems.
- **Binding references:** Existing bundled assets (`assets/images/`, `assets/icons/`) and the official Figma file ([Indie Frequency — Figma](https://www.figma.com/design/GGkcNBKp3Mmlp7sokqeqpI/Indie-Frequecy?node-id=2-6)) are binding brand and product commitments (where Figma shows 4 tabs on older frames vs. 5 tabs on Community, the confirmed 5-tab navigation governs).

## Evidence on Hand

- Working local Flutter prototype (`lib/app/`, `lib/features/`, `lib/shared/`) covering onboarding, five main tabs, local concert booking flow, artist/story detail views, community feed demo, and personal journal/collections.
- Project documentation under `docs/` ([PROJECT_OVERVIEW.md](docs/PROJECT_OVERVIEW.md), [ARCHITECTURE.md](docs/ARCHITECTURE.md), [IMPLEMENTATION_STATUS.md](docs/development/IMPLEMENTATION_STATUS.md), [FIGMA_REFERENCE.md](docs/design/FIGMA_REFERENCE.md)).
- Bundled local media/icon assets in `assets/images/` and `assets/icons/`.
- **Absences not to fabricate:** No verified payment receipts, live ticket inventory, real customer testimonials, production user metrics, or verified live artist/member profiles exist in the repository.

## Product Principles

- **Four connected pillars:** Treat editorial discovery, live concerts, community, and personal music journaling as one cohesive fan journey rather than bolt-ons around ticketing.
- **Honest boundaries:** Clearly distinguish local demo states (such as unverified bookings and in-memory social interactions) from live transactions or synced account actions.
- **Platform-respectful mobile craft:** Adapt navigation, gestures, and native conventions appropriately across iOS and Android while preserving Indie Frequency's brand commitments.
- **Grounded content:** Never invent live metrics, verified reviews, or production ticketing guarantees where only local data exists.
