# Figma component specifications and Flutter baseline

> Component descriptions below report current Flutter source values only. Figma variants and exact comparison remain `NEEDS CONFIRMATION` because node-level design context is unavailable.

| Component | Flutter baseline | Interaction/state | Figma comparison |
|---|---|---|---|
| Bottom navigation | `AppBottomNav`; height 74 px; top radii 36 px, bottom radii 14 px; five equal tabs (`Beranda`, `Komunitas`, `Jelajah`, `Konser`, `Profil`) | Current tab uses accent icon/text and a 56×32 px low-opacity pill; tab press switches branch *(resolved: 5 tabs replace older 4-tab Figma frames)* | `NEEDS CONFIRMATION` |
| Filled button | Shared theme minimum height 48 px, lime background, dark foreground, 12 px radius | Disabled uses raised surface/secondary text; individual screens may override | `NEEDS CONFIRMATION` |
| Form field | Shared dark surface fill; 12 px radius; neutral border, lime focused border, red error border | Validation uses feature-level `Form` validators | `NEEDS CONFIRMATION` |
| Home artist card | Image-first; 124 px image area; dark bottom overlay; name/genre over image | Whole card opens Artist Detail with press-scale feedback | `NEEDS CONFIRMATION` |
| Discover artist card | Image-first; 96 px image area; dark bottom overlay; name/genre over image | Whole card opens Artist Detail | `NEEDS CONFIRMATION` |
| Home concert card | Poster uses 153:240 aspect ratio; dark lower gradient; date/name/venue/detail label over image | Whole card opens concert details | `NEEDS CONFIRMATION` |
| Concert listing card | Full-area artwork, 190 px height, date chip and event data over gradient | Whole card opens concert details | `NEEDS CONFIRMATION` |
| Featured Discover card | 270 px card with 174 px artwork and recommendation content | Card/CTA opens Artist Detail; play reports unavailable preview rather than simulating playback | `NEEDS CONFIRMATION` |
| Ticket quantity selector | Quantity clamped 1–5; subtotal derived from event price | Disabled increment/decrement controls have distinct styling | `NEEDS CONFIRMATION` |
| Payment method choice | Credit, debit, and e-wallet choices use selected lime border/radio state | Card fields appear for card methods; one primary `BAYAR` action | `NEEDS CONFIRMATION` |
| Booking/ticket row | Shared local booking fields; total and status displayed in My Tickets/detail | Selecting a row opens Ticket Detail; status is unverified | `NEEDS CONFIRMATION` |

Additional component families (collection/review/user cards, chips, filters, dialogs, skeletons, confirmation states) exist in feature code to varying degrees. Their complete dimensions and Figma variants require frame-level inspection. Shared styling tokens are summarized in [design system baseline](FIGMA_DESIGN_SYSTEM.md).
