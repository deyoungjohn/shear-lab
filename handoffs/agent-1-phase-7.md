# Handoff — Agent 1 (Phase 7: Submission Polish, Compliance Audit, Mainnet QA & Judge-Ready README)

- **Agent:** Agent 1 (Cloud — final build phase)
- **Date:** 2026-12-03
- **Target Repo / Branch:** `deyoungjohn/shear` · `chore/phase-7-qa-submission` (commit `d710124`, branched off `main` `c76a687`)
- **Bundle Handoff (`DEC-006`):** Packaged in `shear-phase-7-handoff.zip` containing `shear-phase-7.bundle`, `shear-lab-agent-1-phase-7.bundle`, and `agent-1-phase-7-handoff.md`.

---

## What Was Built

### 1. Judge-Ready `README.md` (`deyoungjohn/shear/README.md`)
- Tailored to **`AI Agents`** track (`DEC-007`: *"does it act reliably on its own, and are its answers grounded in data?"*) and **100% Solana Mainnet / zero custom Anchor program** (`DEC-008`).
- Includes Mermaid system architecture diagram, one-command local setup (`cp .env.example .env && npm install && npm run build && npm run dev:web`), zero-config Demo Mode guide, complete **"How CoinGecko API is used"** table + Dec 3 live benchmark findings, **"How Solana is used"**, 60-token Replay Lab calibration table (`96.5%` precision / `93.3%` recall / `3.3%` FPR / `115s / 288 blocks` median lead time), `docs/screenshots/.gitkeep` media placeholders, 3-minute demo storyboard, and visible **"Data by CoinGecko API"** attribution.

### 2. Automated Submission Compliance & Security Audit (`scripts/audit-submission-lib.ts`, `scripts/audit-submission.ts`)
- Invoked via `npm run audit:submission` — programmatically checks all 6 Long Tail gates:
  1. `GATE-1`: Zero `.env` files tracked in git & zero leaked secret patterns across all 113 tracked files.
  2. `GATE-2`: Zero `CG_PRO_API_KEY` or `AUTO_DELEGATE_PRIVATE_KEY` references in `NEXT_PUBLIC_*` or `"use client"` components.
  3. `GATE-3`: `<CgAttribution />` rendered across all 4 UI views (`ShearDashboard.tsx`, `StonkPoolsView.tsx`, `ReplayLabView.tsx`, `LiveFeedReceiptsView.tsx`).
  4. `GATE-4`: `README.md` contains all mandatory Long Tail sections.
  5. `GATE-5`: `.env.example` present with placeholder values only.
  6. `GATE-6`: `/actions.json` (`GET`/`OPTIONS`) and `/api/actions/exit/[pool]` (`GET`/`POST`/`OPTIONS`) verified.
- Covered by unit tests in `scripts/test/audit-submission.test.ts` (including negative tests catching intentionally leaked secrets/client key exposure).

### 3. Mainnet Burner-Wallet E2E QA Script (`scripts/qa-mainnet-blink.ts`)
- Invoked via `npm run qa:mainnet-blink -- --url <http://localhost:3000 | https://your-app.vercel.app>`.
- Verifies `GET /actions.json`, `GET /api/actions/exit/<pool>`, `POST /api/actions/exit/<pool>?simulate=1` (base64 tx + 64-char `memoHash`), `GET /api/replay/fixtures`, `GET /api/stonks?demo=1`, `GET /api/exits`, and `GET /api/events/stream?once=1`.

### 4. Deployment & Blink Branding Polish
- Added root `vercel.json` configured for Next.js 15 monorepo deployment (`npm ci` / `npm run build` / `apps/web/.next`).
- Added `outputFileTracingRoot: path.join(__dirname, "../../")` in `apps/web/next.config.ts` (`FL-013`).
- Created branded dark emerald `apps/web/src/app/icon.svg` and wired `${baseAppUrl}/icon.svg` into `GET /api/actions/exit/[pool]` metadata so Phantom/Solflare/dial.to Blinks render a crisp Shear icon.

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `chore/phase-7-qa-submission` (`d710124`):

| Command | Result |
| :--- | :--- |
| `npm install` | Passed |
| `npm run build` | Passed (all 5 workspaces + Next.js 15 production build including `/icon.svg`, 0 lockfile warnings) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (15 test files, **59/59** tests green) |
| `npm run audit:submission` | **PASS (ALL 6 GATES GREEN across 113 tracked files)** |
| `npm run qa:mainnet-blink` (no server) | Passed (exited code 0 with clear setup instructions) |

---

## Final Launch & Submission Checklist for Orchestrator

1. **Merge PR #7** (`chore/phase-7-qa-submission`) into `deyoungjohn/shear` `main` via `.worktrees/agent-1-phase-7`.
2. **Full Git History Secret Scan:** Run `gitleaks detect --source . --verbose` on `deyoungjohn/shear`.
3. **Deploy Live URLs:**
   - Deploy `apps/web` to **Vercel** (set `CG_PRO_API_KEY`, `DATABASE_URL`, `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`, `NEXT_PUBLIC_APP_URL`, optional `OPENAI_API_KEY`/`GEMINI_API_KEY`).
   - Deploy `apps/worker` to **Fly.io** (`fly deploy -c apps/worker/fly.toml`) or **Railway** (verify `GET /health`).
4. **Live Mainnet Burner QA:**
   - Run `npm run qa:mainnet-blink -- --url https://<deployed-vercel-url>`.
   - Execute a real $2–$5 BONK/WIF mainnet exit via the 1-tap Blink and capture the Solscan link showing the `shear:v1:<sha256>` Memo receipt.
5. **Finalize Media & Submit:**
   - Drop 2–4 screenshots/GIFs into `docs/screenshots/` and insert live Vercel + Demo Video URLs in `README.md`.
   - Record ≤3-minute demo video and submit to **Superteam Earn — Long Tail Hackathon (`AI Agents` track)** before **December 15, 2026, 23:59 UTC**.
