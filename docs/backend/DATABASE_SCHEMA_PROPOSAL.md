# Database Schema Proposal

Status: discovery proposal only. No SQL/migration has been created or run. Names, nullability and indexes below are a proposed contract derived from current use; validate against product decisions and actual Supabase project configuration before implementation. All timestamps use `timestamptz` in UTC. UUIDs are used for server-owned records; natural demo IDs and local asset paths are not stable production identifiers.

## Recommended initial tables

Initial scope: `profiles`, `user_preferences`, `genres`, `artists`, `artist_genres`, `user_follows`, and `journal_entries`. Include `events` and `event_artists` only when an authoritative event catalog/source is confirmed. The former map directly to current profile editing, preference selection, artist detail/follow, and journal CRUD. Event data currently comes from three hard-coded demos and event-to-artist is one text field; normalization should wait for canonical catalog IDs.

### `profiles`

App profile keyed to Supabase Auth. Columns: `id uuid PK FK auth.users(id) ON DELETE CASCADE NOT NULL`; `display_name text NOT NULL DEFAULT 'Indie Listener'`; `username text NULL`; `bio text NULL`; `location text NULL`; `avatar_path text NULL`; `created_at timestamptz NOT NULL DEFAULT now()`; `updated_at timestamptz NOT NULL DEFAULT now()`. Unique: normalized username, only if usernames are confirmed as public/unique (store without `@`, case-insensitive uniqueness policy `NEEDS CONFIRMATION`). Index: unique index on `lower(username)` where non-null, if adopted. Owner: same user as `id`; private by default. Current source uses name, username with `@`, bio, location, and bundled avatar; no remote avatar upload yet.

### `user_preferences`

One row per user. Columns: `user_id uuid PK FK profiles(id) ON DELETE CASCADE NOT NULL`; `preferred_genres text[] NOT NULL DEFAULT '{}'`; `created_at timestamptz NOT NULL DEFAULT now()`; `updated_at timestamptz NOT NULL DEFAULT now()`. Index: normally none for small private preferences; add GIN only if server-side genre filtering is implemented. Owner-only. This models the current profile's selected genre list without inventing notification settings or personalization behavior.

### `genres`

Catalog lookup for normalized genres. Columns: `id uuid PK DEFAULT gen_random_uuid()`; `name text NOT NULL`; `slug text NOT NULL`; `created_at timestamptz NOT NULL DEFAULT now()`. Unique: `slug`; optionally unique normalized `name`. Index: unique `slug`. Read: approved catalog rows; writes restricted to trusted catalog/editor process. Current UI has genre strings but no managed genre catalog. `user_preferences.preferred_genres` may initially retain text labels; migrating to `user_preferred_genres(user_id, genre_id)` is preferable once canonical IDs exist (`NEEDS CONFIRMATION`).

### `artists`

Approved public catalog, not user accounts. Columns: `id uuid PK DEFAULT gen_random_uuid()`; `name text NOT NULL`; `slug text NOT NULL`; `bio text NULL`; `location text NULL`; `image_path text NULL`; `created_at timestamptz NOT NULL DEFAULT now()`; `updated_at timestamptz NOT NULL DEFAULT now()`. Unique: `slug`. Indexes: unique `slug`, optional `lower(name)` for search. Reads public only after editorial approval; catalog writes trusted operators only. Current artist IDs are implicit lowercased names and fields include name/genre/location/bio plus image asset path. Releases, gallery and similar artists are local presentation data, not a verified catalog contract.

### `artist_genres`

Many-to-many relation. Columns: `artist_id uuid FK artists(id) ON DELETE CASCADE NOT NULL`; `genre_id uuid FK genres(id) ON DELETE RESTRICT NOT NULL`; `created_at timestamptz NOT NULL DEFAULT now()`. PK `(artist_id, genre_id)`; index `(genre_id, artist_id)`. Catalog reads inherit public status; writes trusted only.

### `user_follows`

User follows catalog artists. Columns: `user_id uuid FK profiles(id) ON DELETE CASCADE NOT NULL`; `artist_id uuid FK artists(id) ON DELETE CASCADE NOT NULL`; `created_at timestamptz NOT NULL DEFAULT now()`. PK `(user_id, artist_id)`; index `(artist_id, user_id)` only if follower counts/public discovery are approved. Owner-only read/insert/delete; no update. This corresponds to the local `followed_demo_artists` list. Current follow targets are artist-name strings, so migration needs explicit name-to-ID reconciliation and duplicate/unknown handling.

### `journal_entries`

Private listening notes. Columns: `id uuid PK DEFAULT gen_random_uuid()`; `user_id uuid FK profiles(id) ON DELETE CASCADE NOT NULL`; `title text NOT NULL`; `note text NOT NULL DEFAULT ''`; `rating smallint NOT NULL DEFAULT 3 CHECK (rating BETWEEN 1 AND 5)`; `created_at timestamptz NOT NULL DEFAULT now()`; `updated_at timestamptz NOT NULL DEFAULT now()`. Index `(user_id, updated_at DESC)`. Owner-only CRUD. Current entry shape is title, note and 1–5 rating; no stable subject ID or source timestamp is stored. Do not add public reviews or a music-entity FK until confirmed.

## Deferred tables / candidates

These are not recommended for initial migration because current source does not establish a production requirement or contract:

- `albums`, `tracks`: release cards are display strings in mock artist data; no track/album playback, canonical IDs, or track CRUD exists. Add only with a catalog source and licensing/provenance decision.
- `posts`, `post_media`, `post_likes`, `comments`, `notifications`: Community content is fixed demo data; post creation is unavailable; likes/comments are in-session only; notifications are absent. Define visibility, moderation, deletion, reporting and notifications before schema/RLS.
- `collections`, `collection_items`: fixed public-looking demo collections have hard-coded owner/name/genre/items; bookmark state uses names, while Artist Detail stores artist-name membership in local keys. Product must decide editorial vs user-owned collection and item types before merging into one table design. Candidate split: `collections(owner_id nullable for editorial rows, visibility)` plus typed collection entries, and separate user bookmark join, but `owner_id nullable` must not imply public insert access.
- `event_favorites`: current event screen has calendar selection and follow-artist action; no event-favorite action found. Do not create until a favorite event flow is approved.
- `bookings`: local records are unverified and do not represent paid orders or valid tickets. Define inventory, price snapshots, payment/refund states, idempotency, ticket fulfillment and retention first. If approved, separate order and ticket item records; client must never directly mark payment successful.
- `event_artists`: events currently have one artist string. Normalize to a join table when multi-artist events or stable artist foreign keys are confirmed.
- `user_preferred_genres` join table: consider replacing the text array as part of a canonical genres migration, not before catalog IDs exist.

## Deferred event shape (if catalog is approved)

`events`: `id uuid PK`; `slug text UNIQUE NOT NULL`; `title text NOT NULL`; `starts_at timestamptz NOT NULL`; `venue_name text NOT NULL`; `location text NOT NULL`; `price_amount bigint NOT NULL CHECK (price_amount >= 0)`; `currency char(3) NOT NULL`; optional `doors_at timestamptz`, `age_limit smallint`, `description text`, `artwork_path text`; `status text NOT NULL` constrained to a documented lifecycle; `created_at`, `updated_at timestamptz NOT NULL DEFAULT now()`. Index `(starts_at)` for calendar/upcoming listing and `(status, starts_at)`. Public read only for published/upcoming status; writes trusted catalog operators. Exact amount/currency/timezone/status are `NEEDS CONFIRMATION`; source currently has integer ID/name/genre/date label/DateTime/venue/location/price/assets and optional fields.

`event_artists`: `event_id uuid FK events ON DELETE CASCADE NOT NULL`; `artist_id uuid FK artists ON DELETE RESTRICT NOT NULL`; `billing_order smallint NOT NULL DEFAULT 0`; `created_at timestamptz NOT NULL DEFAULT now()`; PK `(event_id, artist_id)`; index `(artist_id, event_id)`. Public read follows event publication; trusted catalog writes.

## ERD (recommended core plus deferred catalog relation)

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : "id / cascade"
  PROFILES ||--|| USER_PREFERENCES : owns
  PROFILES ||--o{ USER_FOLLOWS : follows
  ARTISTS ||--o{ USER_FOLLOWS : followed
  ARTISTS ||--o{ ARTIST_GENRES : tagged
  GENRES ||--o{ ARTIST_GENRES : categorizes
  PROFILES ||--o{ JOURNAL_ENTRIES : owns
  EVENTS ||--o{ EVENT_ARTISTS : features
  ARTISTS ||--o{ EVENT_ARTISTS : performs
```

`EVENTS` / `EVENT_ARTISTS` are deferred pending catalog confirmation. `AUTH_USERS` is Supabase-managed, not an application-created table.

## Integrity and operational conventions

- Use database-generated UUIDs for remote entities; never derive identity from display names. Preserve stable legacy IDs in a migration mapping until reconciliation completes.
- Use FK cascades for private child rows when an auth profile is deleted. Use `RESTRICT` where deleting a catalog row could invalidate historical references. Booking retention behavior must be decided before any such tables exist.
- Maintain `updated_at` with a database trigger or explicit trusted update function; client clocks are not authoritative. Set/check rating, quantity, status, and nonnegative amount constraints in PostgreSQL.
- Store event instants in UTC `timestamptz`; preserve display timezone if event-local time semantics matter (`NEEDS CONFIRMATION`).
- Never store passwords, access/refresh tokens outside Supabase Auth, card number, CVV, or service-role credentials in app tables.
