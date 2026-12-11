# Booking flow

Flow: concert detail → ticket selection → order summary → human verification → payment demo → result → My Tickets → ticket detail. Perorangan is fixed to one ticket; Rombongan/Kolektif allows 2–5 (or the event's `max_tickets_per_user`, capped at 5), stored as one non-splittable bundle with consecutive seat codes and one structured QR payload. Event price determines subtotal and total, with no additional fee.

Payment offers only local demo methods; no transaction or card details are processed. A human-verification dialog gates recording a booking. Local records persist a device fingerprint and reject repeat account or device purchases for the same concert. The QR encodes the bundle record and is marked non-splittable. Local locks can be cleared with app data and cannot prevent cross-device or concurrent purchases; production enforcement needs server-side Turnstile verification, an authenticated atomic ticket-issuance function, and database uniqueness constraints/RLS. The client uses `concert_tickets` if that optional table is available; no schema, policies, or server function were deployed. The web widget is configured using `--dart-define=TURNSTILE_SITE_KEY=...`, and the client token still requires server verification. The demo QR is not a valid entry ticket. Refund/cancellation/inventory rules: `NEEDS CONFIRMATION`.

## Guest access and editorial checkout update (2026-12-09)

- Concert schedules and event details remain open to guests. Ticket checkout entry, ticket selection progression, demo payment save, and My Tickets require a Supabase session and use the shared Indonesian login prompt.
- Payment selection now presents QRIS, Virtual Account, and E-Wallet as local demo methods. Fees remain Rp0. The order summary is a gig receipt; the result is a collectible stub with a decorative barcode and a clear unverified warning.
- **SIMPAN PESANAN DEMO** still only records an `unverified_local` device booking. It does not process payment or issue a valid entry ticket.
