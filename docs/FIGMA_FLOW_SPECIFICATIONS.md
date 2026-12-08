# Figma flow specifications and observed Flutter behavior

> Flutter routes below are observed from `lib/app/router/`. Figma prototype reactions, transition durations/easing, and overlay destinations were not accessible and are `NEEDS CONFIRMATION`.

| Flow | Current Flutter route/behavior | Product/design boundary |
|---|---|---|
| Startup/onboarding | `/splash` → `/loading` → `/welcome` or `/app/home` based on local completion | Frame reactions/timings: `NEEDS CONFIRMATION` |
| Login/Register | `/auth/login`, `/auth/register`; accepts email and stores local marker | Not production authentication; account rules: `NEEDS CONFIRMATION` |
| App navigation | Five persistent branches: `/app/home`, `/app/community`, `/app/discover`, `/app/concerts`, `/app/profile` | Standardized on 5 primary tabs (Home, Community, Discover, Concerts, Profile); resolves 4-tab vs. 5-tab Figma drift |
| Discovery | Discover query/tabs → local music/people/collection results; artist results → Artist Detail | Follow persistence and public social rules: `NEEDS CONFIRMATION` |
| Booking | Concert list → details → tickets → order → payment → result → My Tickets → ticket detail | One Reguler type, quantity 1–5; local `unverified_local` booking only; no inventory or valid ticket |
| Payment | Method selection and card validation in local form → saved local booking/result | No gateway, card persistence, or financial transaction |
| Profile | Profile → edit/preferences/tickets/collections/journal; local state | Authentication/access policy and account sync: `NEEDS CONFIRMATION` |
| Journal | Journal list → local create/edit/delete form and rating | Public/private review, ownership, and reactions: `NEEDS CONFIRMATION` |
| Collections | Discover/Profile collection list → local detail/save action | Ownership, visibility, duplicate-item rules, create/edit: `NEEDS CONFIRMATION` |

Do not treat these routes as proof of Figma prototype behavior. The current code behavior and product unknowns are documented in [user flows](product/USER_FLOWS.md), [business rules](product/BUSINESS_RULES.md), and feature pages.
