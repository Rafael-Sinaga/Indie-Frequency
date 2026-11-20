# Figma implementation tracker

**Scope:** full Indie Frequency application from the supplied master brief.

**Evidence limit:** the workspace does not contain `INDIE_FREQUENCY_FIGMA_AUDIT.md`, and no Figma MCP connector is available. Figma is reported to contain 81 frames/6,724 nodes, but only the user-provided design facts and feature requirements are currently available. Frame IDs, per-frame measurements, image hashes, component variants, and prototype reactions remain `NEEDS CONFIRMATION`. Do not mark visual alignment complete without direct frame comparison.

Status meanings: **Implemented/partial** describes source behavior; visual status is tracked separately. A present screen is not automatically aligned.

| Screen/flow from available brief | Flutter source | Source status | Visual verification | Remaining work |
|---|---|---|---|---|
| Splash, loading, Welcome | `lib/features/onboarding/` and shared loading widgets | Implemented locally | Not frame-verified | Compare frame hierarchy, motion, images and states |
| Login/Register | `lib/features/onboarding/auth_entry_screen.dart` | Local email marker; no provider | Not frame-verified | Compare form states; product authentication boundary remains local |
| Home, scrolled Home | `lib/features/home/screens/home_screen.dart` | Partial local content and links | Not frame-verified | Verify exact sections, card density and image crops |
| Discover Music/People/Collections | `lib/features/discover/discover_screen.dart` | Partial local search/filter/social interactions | Not frame-verified | Verify all filters, lists, states and supplied frames |
| Artist Profile | `lib/features/discover/artist_detail_screen.dart` | Local prototype structure/actions present: hero, bio, releases, listening search links, concerts, gallery, similar artists, follow/save | Not frame-verified | Verify exact source content, frame layout, artwork/crops, sizes, and interactions; connect collection membership to collection data |
| Album/Song detail | No route/screen identified | Missing | Not frame-verified | Map only if present in Figma inventory and scope |
| Concert list/details | `lib/features/concerts/screens/concert_screen.dart` | Partial local event data | Not frame-verified | Verify upcoming/past filters, event metadata and detail sections |
| Ticket selection/order | `concert_screen.dart`, `demo_checkout_screen.dart` | Local booking simulation | Not frame-verified | Add Figma seat/area states only if source inventory requires them |
| Payment/status/confirmation | `demo_checkout_screen.dart` | Local non-financial flow | Not frame-verified | Match each simulation state and disclaimer; no real processing |
| My Tickets/Ticket Detail | `profile_screen.dart`, `ticket_detail_screen.dart` | Local unverified bookings | Not frame-verified | Compare ticket/status states; no valid ticket/QR issued |
| Profile/edit/preferences | `profile_screen.dart` | Local persistence | Not frame-verified | Compare all profile, guest, settings and privacy states |
| Music Journal/reviews | `journal_screen.dart` | Local CRUD/rating only | Not frame-verified | Add required search/filter/sort, visibility, validation, detail and unsaved-change states |
| Collections | `profile_screen.dart`, `collection_detail_screen.dart`, Discover collections | Partial local browse/detail/save | Not frame-verified | Implement the 31-state collection feature and rules from brief |
| Find Your People/social | Discover People tab | Local follow/dismiss | Not frame-verified | Compare user/public profile and activity states; preserve guest restrictions |

## Progress

- **Stage 1 — audit/design system:** source/docs mapped; shared dark tokens and theme exist. Exact frame specifications are blocked by missing audit artifact/Figma MCP; core values supplied in brief are recorded separately from node-level facts.
- **Stage 2 — core navigation/discovery:** source implementation exists; pixel comparison remains pending.
- **Stage 3 — artist/social:** Artist Profile structure and local mock interactions implemented; direct Figma comparison and other social/public profile states remain open.
- **Stages 4–8:** not yet verified against frame inventory. Use the flow/component docs and this tracker; update each row after implementation and direct visual check.

Do not infer that the list above names all 81 frames. Expand it from the actual audit document or Figma node inventory when available.
