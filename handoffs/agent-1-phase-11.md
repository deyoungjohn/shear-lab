# Agent 1 Handoff — Phase 11: Exact WebP Background Artwork, Solid Black Canvas & `@modern-web-guidance` Site-Wide Audit

- **Agent:** Agent 1 (Cloud Agent)
- **Date:** 2026-12-04
- **Code Branch (`deyoungjohn/shear`):** `feat/phase-11-bg-images-solid-black-mwg` (branched off `main` `e0dc5ff`)
- **Lab Docs (`deyoungjohn/shear-lab`):** `main` (`handoffs/agent-1-phase-11.md`)
- **Bundle Archive:** `shear-phase-11-handoff.zip` (`shear-phase-11.bundle`, `shear-lab-agent-1-phase-11.bundle`, `agent-1-phase-11-handoff.md`)

---

## What Was Built

### 1. Optimized Exact Background Artwork (`apps/web/public/images/`)
- Converted the exact reference PNGs from `shear-lab/UI/ref/` into web-optimized WebP (`quality=85, method=6`):
  - `hero-bg.webp` (`1448×1086`): **1,323.0 KB → 23.1 KB (98.3% reduction)**
  - `lander-section-bg.webp` (`1740×904`): **1,261.7 KB → 15.8 KB (98.7% reduction)**
- Wired `/images/hero-bg.webp` into `/` (Hero + Integrations band), `/demo`, and `/how-it-works` as explicit decorative `<img>` elements with `fetchPriority="high"` on above-the-fold heroes and `loading="lazy" decoding="async"` below the fold.
- Wired `/images/lander-section-bg.webp` (`loading="lazy" decoding="async"`) into the **Built-In Useful Features**, **4-Step Workflow Hub**, and **Empirically Battle-Tested** violet-framed containers.

### 2. Solid Black (`#000000`) Backgrounds Across Non-Gradient Sections & All `/app/*` Pages
- Switched root canvas, `ExternalShell`, non-artwork landing sections, `AppShell` (sidebar, header, main canvas, footer), and all in-app components (`ShearDashboard`, `RiskCard`, `GuardSettingsDrawer`, `StonkPoolsView`, `ReplayLabView`, `LiveFeedReceiptsView`, `/app/settings`, `/docs`) to pure `#000000` with `#0A0A0E` elevated cards and `#7C3AED` violet / `#C4F82A` lime / crisp white standout controls.

### 3. Chrome `@modern-web-guidance` Site-Wide Audit & Upgrades (All 9 Pages)
- **LCP & Image Priority:** Replaced CSS `background-image` with explicit HTML `<img>` + `fetchPriority="high"` + explicit `width`/`height` (zero CLS) on hero artwork and `loading="lazy" decoding="async"` on below-the-fold sections.
- **Dark Mode FOUC Prevention:** Added `<meta name="color-scheme" content="dark" />` in `<head>` and `color-scheme: dark;` on `:root`.
- **Native `<dialog>` Modal:** Upgraded `GuardSettingsDrawer.tsx` from a custom `<div role="dialog" aria-modal="true">` to a native `<dialog>` opened via `showModal()` with `aria-labelledby`, native top-layer rendering, built-in `Esc` handling, `::backdrop`, and light-dismiss click-outside fallback.
- **Accessibility & Motion:** Added skip-to-main-content links (`.skip-link`) and `aria-current="page"` in `ExternalShell` and `AppShell`, global `:focus-visible` outline rings, and `@media (prefers-reduced-motion: reduce)` smooth-scroll opt-out.

### 4. Verification
- Rendered all 9 routes (`/`, `/demo`, `/how-it-works`, `/docs`, `/app`, `/app/stonk`, `/app/replay`, `/app/live-feed`, `/app/settings`) in headless Chromium and visually verified pixel fidelity against `UI/ref/hero.webp` and `UI/ref/full-landing-page.webp`.
- `npm run build` — PASS (19 routes)
- `npm run typecheck` — PASS (0 errors)
- `npm run lint` — PASS (0 warnings/errors)
- `npm test` — PASS (19 files, 73/73 tests green)
- `npm run audit:submission` — PASS (6/6 gates green across 142 tracked files)

---

## Orchestrator Apply Instructions (`DEC-006`)
```bash
mv /mnt/c/Users/DELL/Downloads/shear-phase-11-handoff.zip .bundles/
mkdir -p .bundles/phase-11 && unzip -o .bundles/shear-phase-11-handoff.zip -d .bundles/phase-11
git -C shear fetch ../.bundles/phase-11/shear-phase-11.bundle feat/phase-11-bg-images-solid-black-mwg:feat/phase-11-bg-images-solid-black-mwg
git fetch .bundles/phase-11/shear-lab-agent-1-phase-11.bundle main:refs/remotes/bundle/phase-11 && git merge --ff-only bundle/phase-11
```
