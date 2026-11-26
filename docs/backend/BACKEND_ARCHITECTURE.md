# Backend Architecture

Status: **discovery proposal, not an approved production design**. It reflects the inspected Flutter source and marks unresolved product/security choices `NEEDS CONFIRMATION`. No application source, Supabase project, or database was changed.

## Current implementation

- `lib/main.dart` initializes `supabase_flutter` only when both `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` are supplied as Dart defines. Initialization does not implement data access, auth, or prove a database query works.
- `shared_preferences` stores a local email marker, onboarding completion, editable local profile/preferences, followed artist names, saved collection names and artist names per named collection, journal JSON, and booking JSON.
- Artist, concert, curated story, community post, member, collection and release catalogs are Dart constants/assets. Community likes and comments exist only in widget/session memory. Profile avatar is a bundled asset.
- GoRouter exposes welcome/login/register, Home, Community, Discover/story/artist, Concerts/checkout, and Profile/tickets/collections/journal routes. The registration form asks for name/email/password; login asks for email/password, but both use the local marker store. There is no Supabase Auth flow or logout flow.
- Checkout stores concert ID, ticket type, quantity, unit price, payment method and `unverified_local`; payment form details are not persisted or sent. There is no inventory, payment provider, ticket issuance, or verified booking.

## Proposed MVP architecture

Use Supabase Auth + Postgres + private Storage as the backend for identity, profile, user preferences, followed artists, private journal entries, and (after product confirmation) event favorites. Keep Flutter as the client and call Supabase through the existing SDK with the publishable key and authenticated user's JWT. PostgreSQL constraints and RLS are the authorization boundary; client-side filters are not security controls.

Supabase is sufficient for these CRUD and read flows. No concrete current requirement justifies adding an Express/Node server. Do not expose a secret/service-role key in Flutter. Keep curated music/event data as local mock content until a catalog source, ownership, editorial workflow, and provenance are defined.

### Authentication proposal (not implemented)

- Email/password registration: `auth.signUp`; collect display name as profile metadata or create/update `profiles` after sign-up. Handle email confirmation and the no-session-until-confirmed case.
- Login/logout: `signInWithPassword` and `signOut`; derive signed-in state from Supabase Auth session/auth-state stream, never from the local email marker.
- Session persistence: use the SDK's supported persisted session on each target platform; treat refresh tokens as credentials, rely on SDK storage, and never log tokens. Confirm web storage/redirect behavior and deep links before release.
- Password reset: Supabase reset email flow with a configured redirect/deep link; completion route and allowed redirect URLs are `NEEDS CONFIRMATION`.
- Profile relation: `profiles.id` is UUID PK and FK to `auth.users.id` with `ON DELETE CASCADE`. Auth owns credentials/email; `profiles` owns app-facing display fields. Create profile server-side with a narrowly scoped `auth.users` trigger or authenticated insert/upsert; choose and test one before implementation. Avoid client write access to auth internals.
- Lifecycle: sign-up creates identity; profile can be lazily created/upserted; sign-out clears the SDK session; account deletion must be an explicit authenticated server-side operation and specify export/retention behavior. Auth user deletion cascades private user rows; public content retention/anonymization is `NEEDS CONFIRMATION`.

## Data access boundaries

Public catalog reads should be available only for records explicitly approved as public. Private user rows are selected/inserted/updated/deleted only when `auth.uid()` owns them. Community posts, public profiles, collections, comments, and notifications are not part of the MVP schema until their visibility, moderation, and lifecycle are specified. See [schema proposal](DATABASE_SCHEMA_PROPOSAL.md) and [security matrix](RLS_SECURITY_MATRIX.md).

## Server-side logic

No Edge Function is currently required for profile, preference, follow, journal, or read-only catalog CRUD. Use an Edge Function or another trusted server component only when a confirmed feature needs a privileged external secret or atomic server-side operation. Candidate future cases: payment provider checkout/webhook, ticket inventory allocation/issuance, account deletion orchestration, or moderation. Payment and ticketing are not implemented; do not treat current local checkout as a backend contract.

## Decisions required before production

- `NEEDS CONFIRMATION`: target markets, age/privacy requirements, profile discoverability, public social/community scope and moderation.
- `NEEDS CONFIRMATION`: canonical artist/event catalog source, IDs, editorial ownership, image licensing and update process.
- `NEEDS CONFIRMATION`: whether saved collections are bookmarks of public editorial collections, user-owned collections, or both; current code mixes a fixed public demo list with locally saved artist names.
- `NEEDS CONFIRMATION`: whether journal notes remain private and whether ratings attach to artists/albums/tracks/events.
- `NEEDS CONFIRMATION`: ticket inventory, payment provider, refunds, ticket validity, booking retention, and account deletion policy.
- `NEEDS CONFIRMATION`: auth email confirmation, password reset redirect/deep links, and session behavior on supported platforms.
