# Known issues and open questions

- Production payment gateway, backend, ticket inventory/issuance, and account authentication are not implemented. Confirm whether they are required for the intended demonstration or production scope.
- Only a single `Reguler` ticket type and the event's listed price exist in current concert data. Additional tiers/prices require product data; they must not be inferred.
- Payment form is local-only. The saved booking is `unverified_local`, is not an admission ticket, and has no QR identity.
- Local login/register records an email marker only; account verification, password policy, logout/session expiry, and account recovery are `NEEDS CONFIRMATION`.
- Artist Profile contains representative local bio/release/gallery content and device-local follow/save actions. This mock data is not verified artist metadata. Spotify and YouTube Music buttons open search pages, not verified artist pages. Figma frame-level structure, exact copy, image selection/crop, and visual alignment remain `NEEDS CONFIRMATION`; no direct Figma comparison was possible.
- README still contains Flutter starter text. Figma MCP is unavailable; the desktop board reported sync connectivity trouble and individual frames could not be zoomed for detailed measurements. The full Figma inventory and pixel-accurate alignment remain incomplete and `NEEDS CONFIRMATION`.
- Chrome DevTools showed two Issues entries (one breaking-change item and one possible improvement); details were not inspected, so their app impact is `NEEDS CONFIRMATION`.
- Physical-device/browser/desktop visual QA and target viewport requirements are `NEEDS CONFIRMATION`.

No other reproducible blocker was found in the focused Home, Discover, Artist Detail, concert checkout, payment, and My Tickets paths during this repair pass.
