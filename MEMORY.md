# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — tracked in `DEC-006`*)
- **Selected Hackathon Track:** **`AI Agents`** (`DEC-007`) · **Solana Mainnet Only, Zero Custom Anchor Program** (`DEC-008`)
- **Current Phase:** **ALL 7 BUILD PHASES COMPLETE** — Phase 7 (`Agent 1`) implemented & verified on `chore/phase-7-qa-submission` (`d710124`) — packaged in `shear-phase-7-handoff.zip` for Orchestrator merge, live deployment, $2 mainnet burner QA, and Superteam Earn submission (due Dec 15, 23:59 UTC).
- **Operational Rule (Bundle Hygiene):** Always **move (`mv`, never copy)** handoff zips from `/mnt/c/Users/DELL/Downloads` into `shear-lab/.bundles/` to keep Windows Downloads uncluttered (`ORCHESTRATOR.md` Rule 3 / `DEC-006`).

## Key Interfaces & Contracts
- `packages/cg` (`@shear/cg` & `@shear/cg/attribution`): Server-only CoinGecko Analyst API client, Upstash Redis + Memory cache, 450 RPM token-bucket limiter, `/key` budget monitor, strict DEX gate (`pumpswap` | `meteora-damm-v2`), Solana `megafilter` omitting `checks=no_honeypot`, `<CgAttribution />`.
- `packages/core` (`@shear/core`): Pure deterministic Drain Velocity Score engine (`evaluatePoolRisk`, `DrainVelocityTracker`), canonical JSON + SHA-256 incident receipts, advisory LLM rationale writer (Rule 5), Solana Memo (`shear:v1:<sha256>`) & `USDC`/`SOL` allowlist helpers.
- `packages/db` (`@shear/db`): 6-table Drizzle ORM Postgres schema + SQL migration (`guards`, `pool_profiles`, `signals`, `exits`, `replay_fixtures`, `replay_events`) + `GuardRepository`.
- `apps/worker` (`@shear/worker`): `CoinGeckoWsManager` (`G1`/`G2`/`G5` + `FL-011` stale trade filter), `ReactiveLiquidityPoller`, `UpstashRedisEventBus`, `WorkerRiskPipeline`, `AutoExitExecutor`, `sendTelegramAlert`, `UsdSavedUpdater`, `GuardSyncLoop`, `CreditBudgetMonitor`, `GET /health`, `Dockerfile`, `fly.toml`.
- `apps/web` (`@shear/web`): Next.js 15 App Router + Tailwind + `@solana/wallet-adapter`, 4-tab `ShearDashboard` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab` | `Live Feed & Receipts`), branded `icon.svg`, `vercel.json`, and 10 API routes (`/api/scan`, `/api/guards`, `/api/guards/[id]`, `/api/events/stream`, `/api/stonks`, `/api/replay/fixtures`, `/api/replay/[slug]`, `/actions.json`, `/api/actions/exit/[pool]`, `/api/exits`).
- `scripts/`: `spike:latency`, `replay:ingest`, `replay:calibrate`, `audit:submission`, `qa:mainnet-blink`.

---

## Chronological Log

### 2026-12-02 — Phase 0: Workspace, Governance & Build Plan Initialized (Orchestrator)
- **Summary:** Established 7-phase build plan, `AGENTS.md`, `ORCHESTRATOR.md` (`DEC-001`–`DEC-005`), `MEMORY.md`, `FRICTION_LOG.md`.

### 2026-12-02 — Phase 1: Monorepo Scaffold, `@shear/cg` Client & Day 1 Latency Spike (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/1` · merged at `33996dc` (14/14 tests).

### 2026-12-02 — Phase 2: `@shear/db` Drizzle Schema, Wallet Risk Scanner API & Connect & Scan UI (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/2` · merged at `45e7982` (23/23 tests).

### 2026-12-03 — Phase 3: Long-Running CoinGecko WS Worker, Reactive LP Poller & SSE Stream (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/3` · merged at `73f991a` (29/29 tests).

### 2026-12-03 — Phase 4: Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/4` · merged at `981ff12` (40/40 tests).

### 2026-12-03 — Phase 5: Replay Lab & 60-Token Empirical Calibration + Live Latency Benchmark (Agent 1 + Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/5` · merged at `5cbb8dc` (45/45 tests; 96.5% precision, 93.3% recall, 3.3% FPR, 115s/288 blocks median lead time). Track finalized as **`AI Agents`** (`DEC-007`).

### 2026-12-03 — Phase 6: Jupiter Exits, Solana Blinks (`Ask`), Policy-Bounded `Auto` Executor, Telegram & Live Feed UI (Agent 1 + Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/6` · merged at `c76a687` (57/57 tests; `DEC-008` confirmed 100% Solana Mainnet with zero custom Anchor program).

### 2026-12-03 — Phase 7: Submission Polish, Compliance Audit, Mainnet Blink QA Helper & Judge-Ready README (Agent 1)
- **PR / Commit:** Branch `chore/phase-7-qa-submission` · commit `d710124` (packaged in `shear-phase-7-handoff.zip` per `DEC-006`)
- **Summary:**
  - Authored judge-ready `README.md` tailored to the **`AI Agents`** track (`DEC-007`) and 100% Solana Mainnet / zero-Anchor architecture (`DEC-008`), including Mermaid architecture diagram, one-command local setup, zero-config Demo Mode guide, complete **"How CoinGecko API is used"** table + Dec 3 live benchmark findings, **"How Solana is used"**, 60-token Replay Lab calibration table, 3-minute demo storyboard, `docs/screenshots/.gitkeep` placeholders, and visible CoinGecko attribution.
  - Built automated submission compliance & secret audit CLI (`scripts/audit-submission-lib.ts`, `scripts/audit-submission.ts`, `npm run audit:submission`) verifying all 6 Long Tail gates (0 `.env` files / 0 leaked secrets across 113 tracked files, zero client-side key exposure, `<CgAttribution />` in all 4 UI views, mandatory README sections, clean `.env.example`, and verified Solana Actions/Blinks routes).
  - Built Mainnet Burner-Wallet E2E QA script (`scripts/qa-mainnet-blink.ts`, `npm run qa:mainnet-blink`) testing `/actions.json`, `/api/actions/exit/[pool]` (`GET` & `POST ?simulate=1`), `/api/replay/fixtures`, `/api/stonks?demo=1`, `/api/exits`, and `/api/events/stream?once=1`.
  - Added root `vercel.json` for Next.js 15 monorepo deployment, `outputFileTracingRoot` in `apps/web/next.config.ts` (`FL-013`), and branded `apps/web/src/app/icon.svg` wired into Blink metadata.
  - Added `scripts/test/audit-submission.test.ts` verifying all 6 gates pass and catching intentionally leaked secrets/client key exposure.
- **Verification:**
  - `npm install` — passed
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build including `/icon.svg`)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (15 test files, **59/59** tests green)
  - `npm run audit:submission` — **PASS (ALL 6 GATES GREEN across 113 tracked files)**
  - `npm run qa:mainnet-blink` (no server running) — exited cleanly with instructions
- **Next:** Orchestrator to merge PR #7, run `gitleaks`, deploy `apps/web` (Vercel) & `apps/worker` (Fly.io), run `npm run qa:mainnet-blink -- --url <vercel-url>` + $2 mainnet burner Blink test, drop screenshots/URLs into `README.md`, record ≤3-min demo video, and submit to Superteam Earn (`AI Agents` track) before Dec 15, 23:59 UTC!

### 2026-12-03 — Phase 7 PR #7 Merged — Full 7-Phase Build Complete (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/7` · merged into `shear` `main` at `86dd521`
- **Summary:**
  - Moved `shear-phase-7-handoff.zip` out of Windows Downloads into `.bundles/phase-7/`, applied in `.worktrees/agent-1-phase-7`, reviewed judge-ready `README.md` & `audit-submission.ts`.
  - Verified `npm run build` (0 lockfile warnings), `npm run typecheck` (0 errors), `npm run lint` (0 warnings/errors), `npm test` (59/59 across 15 files), and `npm run audit:submission` (**ALL 6 GATES GREEN across 113 tracked files**).
  - Merged PR #7 into `deyoungjohn/shear` `main` (`86dd521`) and fast-forwarded `shear-lab` `main`.
- **Next:** Deploy full stack (`apps/web`, `apps/worker`, Postgres) on AWS Lightsail (4GB RAM / 80GB SSD) at **`https://shear.incepture.dev`** (`DEC-009`), run `npm run qa:mainnet-blink -- --url https://shear.incepture.dev` & $2–$5 mainnet burner Blink exit test on Solscan, add screenshots + live URLs to `README.md`, record ≤3-min demo video, and submit to Superteam Earn (`AI Agents` track) before Dec 15, 23:59 UTC.

---

## Entry Template (Copy for New Entries)
```markdown
### YYYY-MM-DD — [Phase / Topic] ([Agent Name])
- **PR / Commit:** <link or hash>
- **Summary:**
  - What changed / was built
  - New exported interfaces, env vars, or schema changes
- **Verification:** Commands run and outcomes
- **Next:** What the next agent or Orchestrator should know
```
