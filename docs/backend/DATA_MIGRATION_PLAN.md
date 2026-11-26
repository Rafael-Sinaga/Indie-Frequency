# Data Migration Plan

This plan preserves the existing mock catalogs and local stores throughout rollout. No data has been migrated and no local store or mock data was removed.

## Phase 0 — decisions and inventory

1. Approve auth confirmation/reset/deep-link behavior, profile visibility, catalog ownership/source, journal privacy, collection semantics, event data/timezone/currency, account deletion, and eventual ticketing rules (`NEEDS CONFIRMATION`).
2. Inventory real opt-in test accounts/devices and local preference keys without collecting secrets. Do not inspect, export, or upload users' local data automatically.
3. Map local demo names/IDs to canonical UUIDs only after approved catalog records exist. Keep an explicit reconciliation report for unknown/ambiguous names.

## Phase 1 — backend foundation

1. Create reviewed, versioned migrations only after schema/security approval. Enable RLS and verify policies before any production table is exposed.
2. Configure Supabase Auth email confirmation, password reset redirect URLs, session persistence for web/mobile, and account deletion lifecycle.
3. Seed only editorially approved catalog rows with stable IDs and provenance; demo fixtures remain available to the app during this phase.

## Phase 2 — additive read integration

1. Add a repository/data-source boundary in a later implementation task (not in this discovery change): existing mock source remains the fallback; Supabase becomes an opt-in/read path.
2. Integrate one public catalog at a time, starting with artists/genres, then events only after canonical data approval. Define loading/empty/error behavior and avoid mixing partial remote rows with fixtures without stable IDs.
3. Keep local fixture data for development and offline preview. Record catalog version/source so remote and fixture content are distinguishable.

## Phase 3 — authentication and user-owned writes

1. Replace the local email marker only after auth UX, session restoration, sign-out, reset, email confirmation and account lifecycle are implemented and tested. Do not silently interpret an old local email as a verified account.
2. On successful sign-in, create/reconcile the profile. If profile creation fails, retain authenticated session but present a recoverable profile setup state; exact UX needs product decision.
3. Migrate follows, preferences and journal per user only after explicit consent/selection and verified ownership. Use idempotent upserts and a local migration marker/version. Preserve source local values until server confirmation.
4. Reconcile followed artist names against catalog; skip ambiguous/unmatched names with a visible report rather than guessing identity.

## Phase 4 — verification and controlled cutover

1. Test RLS with anon, owner and non-owner sessions; verify no cross-account reads/writes.
2. Compare local and remote counts/content for opted-in migration; check timestamps, Unicode, empty values and rating constraints. Do not log email, tokens, journal contents, or keys.
3. Roll out per feature behind a remote/local data-source switch. Use remote as primary only after reliability, recovery, and backup behavior are defined. Retain mock fallback for development and transient outages.
4. Keep local values until the user confirms sync and backup policy is known. Revisit deletion/export and conflict handling before removing any local persistence.

## Per-data migration notes

| Current source | Shape / operations | Proposed destination | Migration caveat |
|---|---|---|---|
| `demo_profile` SharedPreferences JSON | name, `@username`, bio, location, genres; edit profile and preferences | `profiles` + `user_preferences` | Split fields; normalize username only under approved uniqueness rule; local defaults are not necessarily user statements. |
| `followed_demo_artists` string list | toggle follow by lowercased artist name | `user_follows` | Resolve to canonical artist UUID; ambiguous/missing mappings require user choice or skip. |
| `demo_music_journal` JSON list | title, note, rating; create/edit/delete | `journal_entries` | No source ID/timestamps/entity relationship; generate remote UUID and preserve order in a migration mapping if needed. Journal text is private/sensitive. |
| `saved_demo_collections` string list | toggle static collection names | Deferred collection bookmark model | Determine if these are editorial bookmarks or actual user collections; resolve names to canonical IDs. |
| `demo_artist_collection_{name}` lists | artist names saved under fixed collection option names | Deferred `collection_items` or saved-artist relation | Current key semantics do not clearly match the public-looking collection catalog. Do not merge until UX meaning is confirmed. |
| `indie_frequency_bookings_v2` JSON | ID, concert ID, ticket type, quantity, unit price, payment method, `unverified_local` | No direct production booking migration | These are not paid orders/tickets. Keep as local history or provide an explicit future import/export path after ticketing design; never mark paid. |
| onboarding bool/local account marker | one-time onboarding state and normalized email string | Auth session/profile | Do not convert the local email marker to an authenticated identity. Onboarding completion can remain device-local. |
| Dart mock catalogs/assets | fixed artist/event/story/community/collection rows | No automatic migration | Establish source, rights, stable IDs and editorial ownership first. |

## Rollback and conflict handling

- Preserve a local snapshot until each user's remote write is confirmed. Make migration repeatable and idempotent; store only migration version/status, not credentials.
- On network/write failure, leave local data intact and retry later with bounded retries; avoid duplicate rows through stable mapping/upsert keys.
- For concurrent edits, a user-facing conflict/last-write-wins policy is `NEEDS CONFIRMATION`; do not silently overwrite private journal/profile changes during initial sync.
- Provide a supportable rollback switch to local reads while leaving successfully migrated remote rows intact. Do not perform destructive reverse writes automatically.
