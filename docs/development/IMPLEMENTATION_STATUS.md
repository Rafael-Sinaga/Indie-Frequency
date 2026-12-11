# Implementation status

Updated 2026-12-11. The app still runs a fixed Light theme. Existing local design documentation calls the Dark palette â€œNocturnal Acid-Lime,â€ which conflicts with the current approved REDLINE ZINE direction â€œNocturnal Industrial Red.â€ Dark-mode implementation is `NEEDS CONFIRMATION` until approved REDLINE Dark tokens are available to this workspace.

Frontend status after the Warm Editorial light-theme pass (2026-11-26). â€œFunctionalâ€ means locally interactive; it does not imply a production service. See feature pages for details.

| Area | Status | Current behavior / boundary |
|---|---|---|
| App shell, navigation, theme | Warm Editorial light theme implemented | Cream/ivory surfaces, ink text, crimson actions, shared component styling, and fixed light mode; existing navigation/routes retained. Rendered appearance remains unverified. |
| Home | Partial live API integration | Featured hero, musician rail, genre picks, and latest releases allocate distinct artists/tracks from the public catalog. Concerts and community highlights use their live services with editorial empty states. Concert ordering is client-side; booking remains local and unverified. |
| Discover | Partial Supabase/API integration | Music and People tabs; canonical genres, deduplicated artist cards, and text-free artwork fallbacks. People excludes self and scores normalized shared genres/artists with Jaccard. User follows persist through `following_user_ids` where schema/RLS permits. |
| Concerts and booking | Partial event sources; safeguarded local demo | Concerts merge upcoming MusicBrainz/Supabase events with labeled local showcases as needed. The calendar snapshots the full schedule and offers date-specific/all-upcoming views regardless of followed-artist count; artist-specific demo entries survive refresh. Checkout offers Perorangan (1) or Rombongan/Kolektif (2–5/event cap), an interactive verification gate, local persistent device/account checks, and one non-splittable QR bundle. No server issuance/validation exists. |
| Payment and ticket validity | Not implemented in production | Payment methods remain demo-only and no transaction is processed. QR represents an unverified local order, not a valid admission ticket. The configured web widget requires `--dart-define=TURNSTILE_SITE_KEY=...`; its token must be verified by a server function before production ticket issuance. Production anti-scalping also needs an authenticated issuance function, ticket schema/uniqueness constraints, and RLS. |
| Artist Detail | Partial public catalog integration | Targeted search merges Deezer tracks/artists and previews, Wikipedia biography/image enrichment, iTunes on native platforms, and cached profile releases as the Popular Tracks fallback. Upcoming matching events and demo artist schedules remain. Followed artist names sync to Supabase when available, with local-first fallback. External Spotify/YouTube Music links remain. |
| Profile and My Tickets | Partial | Guest entry shows `Tamu Indie` (`@guest`) and clears local saved profile state. Profile offers Login / Daftar for guests and Keluar for authenticated users. Profile photos are stored per account locally and sync as `avatar_url` when Supabase is available. Mini-player Like/Save records remain local; they trigger a followed-artist profile sync. My Tickets requires a real Supabase session, filters local bookings by account ID, and shows booking mode, seats, and non-splittable bundle details; records remain unverified. |
| Authentication | Partial Supabase integration | Configured app startup initializes Supabase; email/password registration and sign-in use Supabase Auth. Guest choice lasts for the current process only; unauthenticated startup returns to Welcome. Missing Supabase config does not create a local signed-in marker. No password recovery UI. |
| Profile sync | Partial Supabase integration with local fallback | Authenticated profile reads/writes normalized `favorite_genres` and `followed_artists`; user follows read/write `following_user_ids` and counters derive from profile relationships. Profile photos are account-scoped locally and `avatar_url` sync is best-effort; remote behavior depends on deployed columns/RLS. |
| Journal and collections | Functional locally | CRUD/save interactions persist on device; no remote publishing or account sync. |
| Community Feed | Partial Supabase integration | Posts and profiles load from `community_posts` and `profiles`; posts are ordered newest first and author profiles are mapped into the feed. Authenticated users can publish text posts and session replies show authenticated author identity. Friend suggestions use normalized Jaccard taste matches. User follows use `profiles.following_user_ids`; story uploads, replies, and viewing state remain local/session-only. |
| Social features | Partial Supabase integration | Community posts/profiles use Supabase; replies show author identity and recommendations use normalized shared genres/artists with self exclusion. User follow state syncs to profile arrays where available; replies and post interactions remain local/session-based. |
| Automated checks | Updated 2026-12-11 | `flutter analyze --no-pub` reports 0 errors and four informational web interop notices; `flutter test` passes all 101 tests. Rendered-device QA was not run. |

Open scope questions and known technical limits: [known issues](KNOWN_ISSUES.md). Update this page after future behavior changes.

## 2026-12-09 auth-gate and checkout update

Guest account-only actions now share the same login/registration prompt; guest browsing remains open for public concert and profile content. Checkout has QRIS, Virtual Account, and E-Wallet demo choices, Rp0 service fee, and an editorial receipt/result layout. These remain local prototype screens: demo bookings are unverified and do not represent payment or valid admission. Validation: `flutter analyze --no-pub` clean; all 55 tests pass.

## 2026-12-10 music catalog defaults

Artist/release lookup, Discover search, and public music collections now default to empty data. Home and Discover show editorial empty cards, and Artist Detail handles a missing remote image with a neutral music placeholder. Concert schedule fixtures remain local demo content. Validation: `flutter analyze --no-pub` reports no issues and all 54 tests pass.

## 2026-12-10 public catalog API update

Home and Discover now query Jamendo (when its client ID define is available), iTunes Search, MusicBrainz, and best-effort TheAudioDB enrichment. Results are merged into normalized tracks and artist profiles; the in-memory cache is bounded and source failures return available results or an empty snapshot. MusicBrainz calls are spaced at least one second apart. Search is debounced, and pull-to-refresh forces a reload. Artist Detail renders returned artwork, origin/genre, bio, releases, and plays available preview URLs through the shared in-app player. These are direct public API requests from the app client; there is no Supabase-backed catalog. Validation: `flutter pub get` completed; `flutter analyze --no-pub` reports no issues; all 58 tests pass.

## 2026-12-10 in-app player and discovery update

Audio preview URLs now play in-app through `audioplayers` 6.7.1. A shared mini-player exposes play/pause, seek, close, and playback errors above the bottom navigation, including on Artist Detail. Home has an API-populated featured hero with loading/empty presentation. Discover Music now fetches by tapped genre, shows release artwork cards and a compact track list, and omits the former curated-story section. The external Spotify/YouTube service links on Artist Detail remain external destinations. Validation: `flutter pub get` succeeded; `flutter analyze --no-pub` is clean; all 58 `flutter test` tests pass.

## 2026-12-10 concerts and community live-data update

Removed seeded concert events, social posts, story profiles, recommendation profiles, and their app-visible dummy photos. Concert screens and Home now load MusicBrainz Events plus Supabase `concerts` rows; missing sources return empty results, with optional remote poster images and typographic date cards. Community posts and `profiles` are fetched from Supabase; authenticated text publishing is enabled. Community and Discover friend suggestions use the documented Jaccard taste service, and catalog track recommendations combine genre/follow/save/history signals with bounded community interaction weights. Missing tables, denied reads, and offline failures fall back to the editorial empty states. Publishing expects the deployed `community_posts` table to accept `user_id` and `content`; no schema or policy was changed here. Validation: `flutter analyze --no-pub` reports no issues and all 63 tests pass.

## 2026-12-11 checkout safeguards

Booking now supports fixed-size Perorangan and capped Rombongan/Kolektif modes, an interactive CAPTCHA-style confirmation gate, stable local device fingerprinting, per-concert local account/device duplicate checks, and a single non-splittable QR bundle record. These are local demo controls: without a deployed ticket schema, server-side Cloudflare Turnstile verification, and authenticated issuance function they do not enforce global anti-scalping rules or produce valid admission. See [Booking flow](../features/BOOKING_FLOW.md).

## 2026-12-11 profile, recommendation, and ticket persistence follow-up

Taste profiles normalize artist/genre values before comparison and render explicit shared-taste labels. Account avatar bytes and URLs use account-specific storage keys and remote profile sync is best-effort. Local ticket orders preserve event snapshots, account-filter My Tickets, and continue when the remote ticket schema or network is unavailable; detected remote duplicates still reject checkout. Validation: `flutter test --reporter expanded` passes all 97 tests; `flutter analyze --no-pub` reports zero errors and two informational web interop notices.
