# Onboarding and authentication

An unauthenticated startup shows Welcome; the guest choice is kept in memory for the current process only. A persisted Supabase session may bypass Welcome. Guest entry clears the legacy onboarding preference and local demo profile/saved state. When Supabase initializes from Dart defines, registration and login use Supabase Auth email/password and registration sends `display_name` metadata. Without Supabase, auth forms explain that sign-in is unavailable and do not create a local signed-in marker. Profile sign-out clears the local profile cache and returns to Welcome. Supabase session expiry and password recovery are not exposed in the UI.

## Guest account gates (2026-12-09)

Account-only profile, ticket, community publishing/bookmark, and follow actions show the shared message `Untuk mengakses fitur ini, Anda harus login/daftar terlebih dahulu.` with a `Masuk / Daftar` action to Login. Guests retain access to concert schedules/details and public profiles. This is a client-side session gate; it does not change Supabase RLS or backend authorization.
