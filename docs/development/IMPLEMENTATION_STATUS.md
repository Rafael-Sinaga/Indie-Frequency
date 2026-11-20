# Implementation status

Frontend status after the critical repair pass (2026-11-20). “Functional” means locally interactive; it does not imply a production service. See feature pages for details.

| Area | Status | Current behavior / boundary |
|---|---|---|
| App shell, navigation, theme | Functional prototype | GoRouter, five persistent tabs, unified dark Material palette and Oswald/Space Grotesk text theme; see [architecture](../ARCHITECTURE.md). Exact Figma measurements remain unverified. |
| Home | Partial | Static local content and working links to concerts, artists, Discover, and My Tickets. Home concert cards share the Concerts catalog; concert and artist cards use image-first overlays. Exact Figma frame comparison remains unverified. |
| Discover | Partial | Editorial music feed, local search/filter/genre chips, follow/dismiss/refresh; featured artist, artist cards, and music artist search results open Artist Detail. Curated stories open a metadata-only local detail page. Latest/popular sorting lacks source metadata; full story content and audio playback are unavailable. Exact Figma comparison remains unverified. |
| Concerts and booking | Functional local flow | Concert calendar selects the nearest upcoming date, marks event dates, shows all same-day events, and handles empty dates. Event detail displays available local event fields and fallbacks; Follow uses local artist state. Detail → one supported ticket type → quantity 1–5 → order → payment form → local result → My Tickets → detail. Totals derive from the concert price. Exact Figma visual comparison remains unverified. |
| Payment and ticket validity | Not implemented in production | Card fields are validated only in the UI and are never persisted/sent. Checkout writes a local `unverified_local` booking; no transaction, inventory reservation, QR, or valid admission ticket is issued. |
| Artist Detail | Functional local prototype; visual alignment unverified | Hero, local bio/releases/gallery/similar artist mock data, persistent local follow/save actions, external Spotify/YouTube Music search links, related local concert links, and genre CTA. Saved artists appear in the selected local collection detail. Source imagery/content pairing and frame geometry are `NEEDS CONFIRMATION`. |
| Profile and My Tickets | Partial | Profile edit covers name, username, bio, and location; music preferences and journal preview use local persistence. Saved collections reuse the shared local demo catalog; current local followed-artist names are shown. Avatar upload, social follower counts, account sync, and Discover personalization are unavailable without supporting services. Home and Profile ticket shortcuts share one destination; booking detail explicitly shows unverified status. |
| Authentication | Local prototype | Login/register accepts an email and records a local signed-in marker; no password is retained, and there is no identity provider or server account. Guest ticket shortcut returns to My Tickets after this local step. |
| Journal and collections | Functional locally | CRUD/save interactions persist on device; no remote publishing or account sync. |
| Community Feed | Partial | Local mock feed with For You/Following filtering, circle scrolling, in-memory likes/comments, search, and caption copy/share. Post publication, notifications, and member profiles are unavailable without a social service. Figma node-level comparison remains unverified. |
| Social features | Partial | Local follow/dismiss and community demo interactions; no social backend or synced account graph. |
| Automated checks | Passing | `flutter analyze` clean; widget suite includes Community Feed coverage. Browser/Figma visual comparison remains unverified. |

Open scope questions and known technical limits: [known issues](KNOWN_ISSUES.md). Update this page after future behavior changes.
