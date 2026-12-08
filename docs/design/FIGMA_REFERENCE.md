# Figma reference

Official file: [Indie Frequency — Figma](https://www.figma.com/design/GGkcNBKp3Mmlp7sokqeqpI/Indie-Frequecy?node-id=2-6).

## Inspected State & Confirmed Authoritative Mapping

- **Pages & palette:** Inspection via Figma MCP (`0:1` Moodboard, `2:2` Colour pallete, `2:6` Page 3 — 81 frames) confirms the **Dark Nocturnal Acid-Lime** visual system (`#121412` background, `#252B25` surface, `#B8F36B` accent, `#F1F0E8` text) with Oswald display headings, Space Grotesk UI/body text, and image-led mobile cards (393 × 852 reference frames).
- **Authoritative role in dual-theme system:** Figma's Nocturnal Acid-Lime palette is the confirmed **Dark** design system, paired as an equal first-class system with the **Warm Editorial Light** theme documented in [Design System V2](DESIGN_SYSTEM_V2.md). See [Design system](DESIGN_SYSTEM.md).
- **Internal Figma tab inconsistency (Resolved):** Earlier Figma frames (`Home`, `Discover`, `Concerts`, `Profile`, `Artist Profile`) depict a 4-tab bottom bar, while the newer `Community` frame (`305:23`) depicts a 5-tab bar. The confirmed product decision standardizes on **5 primary tabs**: **Home, Community, Discover, Concerts, Profile**.
- **Catalog context contradiction (Resolved):** Several Figma mock frames and local demo fixtures use non-Indonesian geography (e.g., Seattle, Portland, Oakland, Berlin). Confirmed product direction is **Indonesia-first** (prioritizing Indonesian independent artists, scenes, venues, and concerts while keeping architecture open to international music).

## Historical Note & Remaining Unknowns

Earlier desktop-app passes (`2026-11-20` / `2026-11-26`) could not zoom individual frames due to sync connectivity errors. While core screens (`11:23`, `37:160`, `56:758`, `72:757`, `88:508`, `92:878`, `134:1053`, `305:23`) and `Colour pallete` (`3:8`) have since been visually inspected, exact node-level measurements, component variants, and prototype transitions across all remaining frames (checkout sub-flows, 31 collection flows, guest/search states) remain `NEEDS CONFIRMATION`.

For token details and implementation contradictions, see [design system](DESIGN_SYSTEM.md) and [Figma design baseline](../FIGMA_DESIGN_SYSTEM.md).
