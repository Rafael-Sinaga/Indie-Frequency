# RLS and Security Matrix

This is a proposed baseline, not deployed policy. Enable RLS on every exposed application table before adding data. Use the authenticated JWT's `auth.uid()` as the ownership source. Publishable/anon keys are client identifiers, not authorization; never embed a Supabase secret/service-role key in Flutter.

| Table | Anonymous read | Authenticated read | Authenticated write | Trusted write / notes |
|---|---|---|---|---|
| `profiles` | None by default | Own row only | Insert/update own row; `id = auth.uid()`; protect identity/role fields | Optional narrowly scoped signup trigger. Public profile discovery requires explicit public fields and product approval. |
| `user_preferences` | None | Own row only | Own insert/update/delete; `user_id = auth.uid()` | None expected. |
| `genres` | Published/approved rows only if catalog is public | Same | None | Catalog editor/service only. |
| `artists` | Published/approved rows only | Same | None | Catalog editor/service only. Do not make client-writable catalog. |
| `artist_genres` | Rows only for public artists/genres | Same | None | Catalog editor/service only. |
| `user_follows` | None (do not expose graph/counts by default) | Own rows only | Own insert/delete, user_id fixed to auth.uid(); no update | If public follower counts are approved, expose aggregate safely without private user identities. |
| `journal_entries` | None | Own rows only | Own insert/update/delete, user_id fixed to auth.uid() | No moderation/read role by default. |
| `events` (deferred) | Published events only | Published events only | None | Catalog editor/service only. Never trust client-supplied prices or publication status. |
| `event_artists` (deferred) | Rows for published events | Same | None | Catalog editor/service only. |
| Community tables (deferred) | None until visibility/moderation approved | None until policy approved | No policy proposed | Need author ownership, public/private rules, moderation and report/takedown flows first. |
| Collections/bookings/notifications (deferred) | None by default | None by default | No policy proposed | Decide public/editorial/user-owned semantics, payment authority, and recipient visibility first. |

## Policy invariants

- Every user-owned row must have an immutable owner FK and policies for both `USING` (existing rows) and `WITH CHECK` (new/changed rows). A user cannot transfer a row by updating owner ID.
- Profile writes must not allow users to set privileged role, moderation status, catalog publication, or another user's `id`. Use column grants or a controlled trigger/function if field-level ownership is needed.
- Public catalog SELECT must be scoped to published records; internal drafts and editorial metadata stay inaccessible to the client role.
- Do not use an unfiltered client query as a substitute for RLS. Test policies as anon, user A, and user B, including direct REST requests and update attempts changing owner IDs.
- Account deletion should cascade private preferences, follows and journal entries. If public posts are later approved, choose delete vs anonymize and define retention before policy implementation.

## Storage proposal

No upload is currently implemented; avatars/media are bundled assets. Add Storage only when upload behavior and content rights are decided.

- Keep user avatar uploads in a private `user-avatars` bucket by default. Object path must be namespaced by authenticated user UUID (for example `{uid}/avatar/{object-id}`); policy requires first path segment = `auth.uid()`. Public profile/avatar access is `NEEDS CONFIRMATION`; if public delivery is required, publish only a separate derived image or approved public bucket, never loosen the private bucket globally.
- Apply explicit limits (proposed: image MIME allowlist JPEG/PNG/WebP, max 5 MiB, image-only; exact values `NEEDS CONFIRMATION`), validate file content server-side where practical, randomize object names, and prevent HTML/SVG execution unless sanitized. Client MIME/extension checks alone are insufficient.
- Future post/event media must use separate bucket/policies according to visibility and moderation. Do not let arbitrary users overwrite another user's objects or upload executable documents.
- Deletion flow must remove owned objects on account deletion; specify orphan cleanup and retention before launch.

## Secrets and external operations

Keep publishable key in client configuration and rely on RLS. Payment-provider secrets, service-role keys, and admin operations belong only in Edge Functions or another trusted service. Payment webhooks must verify provider signatures and use idempotency; client navigation/form success cannot establish payment status. Current app stores no card details, and that must remain true unless a compliant payment SDK/provider design is approved.
