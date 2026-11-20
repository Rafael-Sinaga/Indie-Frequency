# Implementation status

Initial source review (2026-11-20). “Partial” means meaningful UI/interactions exist but production integrations or requirements are absent; see linked feature pages.

| Area | Status | Evidence / limitation |
|---|---|---|
| App shell, navigation, theme | Functional prototype | GoRouter, four tab shell, shared tokens; see [architecture](../ARCHITECTURE.md). |
| Home | Partial | Screen and navigation; static demo content, some placeholder actions. |
| Discover | Partial | Search/filter/follow/dismiss/refresh interactions on local demo lists. |
| Concerts/booking | Partial | Details and local booking simulation; no real purchase. |
| Profile | Partial | Local profile/preferences/collections and simulated tickets. |
| Onboarding | Partial | Splash/welcome completion routing works locally. |
| Authentication | Placeholder | Entry UI/routes; no auth integration identified. |
| Social features | Partial | Local interaction states, no backend identified. |
| Backend/API/payments | Not implemented in inspected project | No service integration/dependency identified; broader repository audit: NEEDS CONFIRMATION. |
| Tests | Present | Widget tests exist; not run for this documentation task. |

Update this file after each implementation that changes status or behavior.
