# Booking flow

Flow: concert detail → ticket selection → order summary → payment → result → My Tickets → ticket detail. Quantity is clamped to 1–5. Current concert data supplies one `Reguler` type and one event price; subtotal and total are `quantity × unit price`, with no additional fee. The same locally persisted booking supplies the result and My Tickets details.

Payment form validates demo card formatting/expiry/CVV locally. No card data is persisted or sent. Tapping **BAYAR** records a booking with `unverified_local`; it does not process a financial transaction or issue a valid entry ticket. No QR is implemented. Ticket detail Back returns to My Tickets. Status: **Functional local prototype; real purchase and admission validation are not implemented**. Refund/cancellation/inventory rules: `NEEDS CONFIRMATION`.
