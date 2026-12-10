# Booking flow

Flow: concert detail → ticket selection → order summary → payment → result → My Tickets → ticket detail. Quantity is clamped to 1–5. Current concert data supplies one `Reguler` type and one event price; subtotal and total are `quantity × unit price`, with no additional fee. The same locally persisted booking supplies the result and My Tickets details.

Payment offers only a local demo e-wallet choice; no card details are collected. Tapping **SIMPAN PESANAN DEMO** records a booking with `unverified_local`; it does not process a financial transaction or issue a valid entry ticket. Result and ticket detail screens can open a local invoice containing event, order, ticket quantity/type, totals, payment label, creation date when available, and unverified status. Older stored bookings without a creation date display that it was not recorded. No QR is implemented because the project has no QR generation dependency; a real QR ticket requires an approved dependency and verified payment/admission flow. Ticket detail Back returns to My Tickets. Status: **Functional local prototype; real purchase and admission validation are not implemented**. Refund/cancellation/inventory rules: `NEEDS CONFIRMATION`.

## Guest access and editorial checkout update (2026-12-09)

- Concert schedules and event details remain open to guests. Ticket checkout entry, ticket selection progression, demo payment save, and My Tickets require a Supabase session and use the shared Indonesian login prompt.
- Payment selection now presents QRIS, Virtual Account, and E-Wallet as local demo methods. Fees remain Rp0. The order summary is a gig receipt; the result is a collectible stub with a decorative barcode and a clear unverified warning.
- **SIMPAN PESANAN DEMO** still only records an `unverified_local` device booking. It does not process payment or issue a valid entry ticket.
