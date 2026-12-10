# Implementation status

Updated 2026-12-10. The app still runs a fixed Light theme. Existing local design documentation calls the Dark palette â€œNocturnal Acid-Lime,â€ which conflicts with the current approved REDLINE ZINE direction â€œNocturnal Industrial Red.â€ Dark-mode implementation is `NEEDS CONFIRMATION` until approved REDLINE Dark tokens are available to this workspace.

Frontend status after the Warm Editorial light-theme pass (2026-11-26). â€œFunctionalâ€ means locally interactive; it does not imply a production service. See feature pages for details.

| Area | Status | Current behavior / boundary |
|---|---|---|
| App shell, navigation, theme | Warm Editorial light theme implemented | Cream/ivory surfaces, ink text, crimson actions, shared component styling, and fixed light mode; existing navigation/routes retained. Rendered appearance remains unverified. |
| Home | Partial live API integration | Featured hero, musician rail, genre picks, and latest releases allocate distinct artists/tracks from the public catalog. Concerts and community highlights use their live services with editorial empty states. Concert ordering is client-side; booking remains local and unverified. |
| Discover | Partial live API integration | Music feed uses cached, deterministic multi-entity search, dedicated genre queries, and distinct artwork representatives. Existing results stay visible during background searches; bottom overscroll does not trigger a reload. People loads Supabase profiles and ranks them with Jaccard taste similarity. |
| Concerts and booking | Partial live catalog; local booking prototype | Concerts merge MusicBrainz Events results with the Supabase `concerts` table when initialized. Empty or unavailable sources show an editorial empty state; remote posters are optional and otherwise use typographic date cards. Ticket checkout appears only when a live source supplies a positive price; local bookings remain unverified. |
| Payment and ticket validity | Not implemented in production | Checkout offers only a local demo e-wallet choice and writes an `unverified_local` booking; there are no card fields, transaction, inventory reservation, QR, or valid admission ticket. The local invoice shows booking details and date when recorded. |
| Artist Detail | Functional local prototype; visual alignment unverified | Hero, local bio/releases/gallery/similar artist mock data, persistent local follow/save actions, external Spotify/YouTube Music search links, related local concert links, and genre CTA. Followed artists resolve through the shared demo catalog and appear as tappable profile rows. Saved artists appear in the selected local collection detail. Source imagery/content pairing and frame geometry are `NEEDS CONFIRMATION`. |
| Profile and My Tickets | Partial | Guest entry shows `Tamu Indie` (`@guest`) and clears local saved profile state. Profile offers Login / Daftar for guests and Keluar for authenticated users. Mini-player Like/Save records appear in Profile's existing local music collection; no Supabase collection sync is implemented. My Tickets requires a real Supabase session; booking details remain local and unverified. |
| Authentication | Partial Supabase integration | Configured app startup initializes Supabase; email/password registration and sign-in use Supabase Auth. Guest choice lasts for the current process only; unauthenticated startup returns to Welcome. Missing Supabase config does not create a local signed-in marker. No password recovery UI. |
| Profile sync | Partial Supabase integration with local fallback | Authenticated Profile load/refresh fetches `display_name`, `username`, `bio`, and `favorite_genres`; edits save locally and upsert those fields by user ID. Location, avatar, favorite artists, and other profile-adjacent state remain local. |
| Journal and collections | Functional locally | CRUD/save interactions persist on device; no remote publishing or account sync. |
| Community Feed | Partial Supabase integration | Posts and profiles load from `community_posts` and `profiles`; posts are ordered newest first and author profiles are mapped into the feed. Authenticated users can publish text posts. Friend suggestions use Jaccard taste matches. Empty/offline reads render editorial empty states. Story uploads and viewing state remain local/session-only. |
| Social features | Partial Supabase integration | Community profiles and posts use Supabase; taste suggestions rank public profile preferences against the current local taste profile. Follow and saved state are not yet synchronized as a social graph. |
| Automated checks | Passing (2026-12-10) | `flutter analyze --no-pub` reports no issues; all 70 `flutter test` tests pass, including catalog ranking and deduplication, mini-player collection persistence, Home/Discover widget behavior, Jaccard/hybrid ranking, and offline empty states. Rendered-device QA was not run. |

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
