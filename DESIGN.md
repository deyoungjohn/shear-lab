# DESIGN.md — Shear Design System & Page Architecture

> Derived directly from `UI/ref/` (`hero.webp`, `full-landing-page.webp`, `landing-template.webp`, `multiple-sections.webp`, `slant-sections.webp`).
> All external and internal Shear screens follow this unified design language.

---

## 1. Color Tokens

| Token | Hex / Value | Role |
| :--- | :--- | :--- |
| `--bg-canvas` | `#07060D` | Root page background |
| `--bg-surface` | `#0E0C1A` | Section frames, sidebar, outer dashboard shell |
| `--bg-card` | `#131122` | Feature cards, risk cards, table containers |
| `--bg-elevated` | `#1B1830` | Inputs, hover states, nested KPI wells |
| `--border-subtle` | `rgba(255, 255, 255, 0.09)` | Default card and divider hairlines |
| `--border-violet` | `rgba(140, 82, 255, 0.35)` | Section containers, highlighted cards, active focus |
| `--brand-violet` | `#8C52FF` | Primary brand mark (`icon.svg`), active pills, accents |
| `--brand-violet-deep` | `#6D28D9` | Solid CTA button fill & highlighted tier gradient |
| `--accent-lime` | `#C4F82A` | `NEW` announcement pill, `1/2/3/4` workflow step badges, `Default` badge (dark text `#090812`) |
| `--text-primary` | `#FFFFFF` | Display headlines, KPI numbers, primary buttons |
| `--text-secondary` | `#B4B0C8` | Subheadlines, card body copy, nav links |
| `--text-muted` | `#746F8C` | Metadata, table headers, timestamps |
| `--status-safe` | `#10B981` | Active guards, verified checks, positive USD saved |
| `--status-warn` | `#F59E0B` | `WARN` state, medium risk, demo mode badge |
| `--status-exit` | `#F43F5E` | `EXIT` state, high risk, LP drain tripwire |

### Hero Silk Wave Backdrop
Multi-layered radial and conic silk ribbon gradient spanning the hero and fading seamlessly into `#07060D` behind the framed SaaS dashboard preview:
- Base: Deep midnight indigo `#0D0628` → `#1E1054`
- Left-to-right silk wave sweep: Vibrant magenta-violet `#9333EA` / `#7C3AED` → electric cobalt `#2563EB` → warm golden-amber horizon `#EAB308` / `#F59E0B`
- Bottom feather mask: `linear-gradient(to bottom, transparent 58%, #07060D 100%)` so the dark SaaS dashboard floats naturally out of the luminous wave.

---

## 2. Typography

- **Display Headings & Wordmark (`font-display`):** `Bricolage Grotesque` (600, 700, 800) — applied to `h1`, `h2`, `h3`, and the `SHEAR` wordmark.
- **Body Copy & UI Controls (`font-sans`):** `Inter` (400, 500, 600, 700) — applied to paragraphs, nav links, inputs, and buttons.
- **Addresses, Hashes & Telemetry (`font-mono`):** `JetBrains Mono` (400, 500, 600) with `tabular-nums` for Solana addresses, `shear:v1:<sha256>` receipts, USD figures, Drain Velocity scores, and block numbers.

| Scale | Size | Line Height | Weight | Tracking | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Hero H1 | `52px–60px` (`text-4xl sm:text-6xl`) | `1.06` | `700` | `-0.03em` | Landing hero headline |
| Section H2 | `32px–40px` (`text-3xl sm:text-4xl`) | `1.14` | `700` | `-0.02em` | Landing section headings |
| Eyebrow Pill | `11px` | `1.2` | `600` | `+0.08em` uppercase | Section eyebrows (with small violet icon dot) |
| Card Title | `18px` (`text-lg`) | `1.3` | `600` | `-0.01em` | Feature cards, mode cards, risk cards |
| Body | `14px–15px` | `1.6` | `400` | `0` | Subtitles, explanations, GitBook prose |
| Micro / Meta | `11px–12px` | `1.4` | `500` | `0` | Badges, table headers, monospace tags |

---

## 3. Card & Chrome Patterns

1. **Liquid-Glass External Nav Bar (`.site-bar`, adapted from `liquid-glass-formula.md` §4):**
   - Fixed full-width bar (`h-16`): `background: rgba(255, 255, 255, 0.008)`, `border-bottom: 1px solid rgba(255, 255, 255, 0.1)`, `backdrop-filter: blur(3px)`, `box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.08)` with `@supports not (backdrop-filter: blur(1px))` fallback (`rgba(0, 0, 0, 0.88)`).
   - Active tab highlight (`.nav-pill-active`): `background: rgba(140, 82, 255, 0.26)`, `box-shadow: inset 0 0 0 1px rgba(167, 139, 250, 0.5)`.
   - Center tabs strictly: **How it works**, **Docs**, **Demo**; Left: `#8C52FF` Shear logo + Bricolage Grotesque `SHEAR` wordmark; Right: Solid `#7C3AED` **`Launch App ↗`** button.
2. **Hero Announcement Pill:**
   - `rounded-full border border-white/20 bg-white/10 backdrop-blur-md p-1 pr-3.5`
   - Inner lime badge `bg-[#C4F82A] text-[#090812] rounded-full px-2.5 py-0.5 text-[11px] font-bold` (`NEW`) + `"2-Wallet SPL Approve & 60-Token Replay Lab Live →"`
3. **Hero CTAs:**
   - Primary: Crisp white `rounded-xl bg-white px-6 py-3 text-sm font-semibold text-[#090812] shadow-lg shadow-black/25` (`Try Interactive Demo ↗`)
   - Secondary: Frosted circular play icon + text (`See How It Works`)
4. **Outer Purple-Bordered Section Frame (`rounded-3xl border border-[#8C52FF]/35 bg-[#0D0B18] p-6 sm:p-10`):**
   - Houses the 5-card asymmetric bento grid (`3` top cards + `2` wide bottom cards), 4-step workflow hub, and 3-column proof cards with subtle radial violet edge illumination.
5. **Highlighted Center Tier Card (`Ask — Default`):**
   - Full vibrant violet gradient fill (`bg-gradient-to-b from-[#8C52FF] to-[#5B21B6]`) with crisp white CTA button (`bg-white text-[#090812]`), flanked by dark `#12101F` cards (`Watch` and `Auto`) with `#7C3AED` violet buttons.
6. **4-Step Numbered Workflow Hub:**
   - Central circular glowing dashboard core connected to 4 dark glass cards (`01`–`04`) anchored by acid-lime `#C4F82A` numbered circles (`1`, `2`, `3`, `4`).

---

## 4. Page & Route Architecture (No Login Pages)

### External Pages (`ExternalShell` — Top Pill Nav: `How it works` · `Docs` · `Demo` + `Launch App ↗`)
- `/` — Full Techneo-styled landing page (Hero + live SaaS dashboard preview + capability marquee + 5-card bento features + Solana integrations wave + 4-step workflow hub + 3-column custody modes + 3-card empirical proof + bottom CTA + footer with `<CgAttribution />` and giant `SHEAR` wordmark).
- `/demo` — Interactive zero-wallet 60-second demo (built-in Test Wallet `7xKX...gAsU`, 3 scenario cards, real `@shear/core` Drain Velocity + `AgentSafetyGuard` + SPL `Approve` + SHA-256 Memo receipt).
- `/how-it-works` — Visual architecture breakdown: CoinGecko WS `G1`/`G2`/`G5` + cacheless `liquidity_events`, deterministic Drain Velocity formula, 2-wallet SPL `Approve` custody model, and all 5 `AgentSafetyGuard` guardrails.
- `/docs` — GitBook-standard 3-column documentation portal (sticky left section nav, center prose/tables/code blocks, right "On this page" anchor TOC, prev/next section links).

### Internal SaaS App (`AppShell` — Standard Left Sidebar: `Scanner`, `Stonk`, `Replay`, `Live feed`, `Settings`)
- `/app` — Wallet Risk Scanner (default internal view; wallet connect + paste address + Demo Wallet + RiskCards + GuardSettingsDrawer).
- `/app/stonk` — Stonk Pools (`MEME / TSLAx` dual-risk scanner).
- `/app/replay` — 60-Token Replay Lab (trade-by-trade playback + empirical calibration table).
- `/app/live-feed` — Live SSE Telemetry Feed, Active Alerts & Solscan Memo Receipts.
- `/app/settings` — Agent Guardrails, Server Delegate Pubkey (`/api/delegate`), Kill Switch & Policy Configuration reference.
