# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — tracked in `DEC-006`*)
- **Current Phase:** Phase 5 (`Agent 1`) implemented & verified on `feat/phase-5-replay-lab` (`a440e63`) — packaged in `shear-phase-5-handoff.zip` for Orchestrator review & PR merge (`DEC-006`).
- **Operational Rule (Bundle Hygiene):** Always **move (`mv`, never copy)** handoff zips from `/mnt/c/Users/DELL/Downloads` into `shear-lab/.bundles/` to keep Windows Downloads uncluttered (`ORCHESTRATOR.md` Rule 3 / `DEC-006`).

## Key Interfaces & Contracts
*(Populated as phases merge into `shear` `main`)*
- `packages/cg` (`@shear/cg` & `@shear/cg/attribution`):
  - Server-only client: `CoinGeckoClient`, `createCoinGeckoClient(config?)`, `assertServerEnvironment()`, `DEFAULT_CG_PRO_BASE_URL`, `MAX_TRADES_RANGE_WINDOW_SECONDS`
  - Endpoints: `getWalletBalances`, `getTokenInfo`, `getWalletPnl`, `getWalletTrades`, `getTopHolders`, `getLiquidityEvents` (DEX-gated to `pumpswap` | `meteora-damm-v2`, cacheless), `getStonkPools` (omits `checks=no_honeypot`), `getPoolTradesRange` (≤30d, `include_anomalous=false`, cacheless), `getApiKeyUsage`, `checkCreditBudget(warnThresholdPct?)`
  - Cache & rate limit: `CacheAdapter`, `MemoryCache`, `UpstashRedisCache`, `createCacheAdapterFromEnv`, `CG_CACHE_TTLS`, `TokenBucketRateLimiter`
  - Errors: `ServerOnlyError`, `UnsupportedDexError`, `InvalidTimeRangeError`, `CoinGeckoApiError`
  - WS types: `OnchainSimpleTokenPriceMessage` (G1), `OnchainTradeMessage` (G2), `OnchainPoolStatsMessage` (G5)
  - Client-safe UI (`@shear/cg/attribution`): `<CgAttribution className? />`
- `packages/core` (`@shear/core`):
  - Domain types: `SUPPORTED_DEXES`, `SupportedDex`, `isSupportedDex`, `GuardMode`, `ExitTarget`, `RiskAction`, `RiskRuleName`
  - Deterministic Drain Velocity Engine (`src/engine.ts`): `DECAY_HALF_LIFE_MS = 180_000`, `SIGNAL_WEIGHTS`, `evaluatePoolRisk`, `DrainVelocityTracker`
  - Verifiable Receipts (`src/receipt.ts`): `buildIncidentReceipt`, `canonicalizeReceipt`, `hashIncidentReceipt` (64-char SHA-256 hex digest)
  - Advisory Rationale (`src/rationale.ts`): `buildDeterministicRationale`, `generateIncidentRationale` (OpenAI/Gemini + deterministic template fallback; strictly read-only per Rule 5)
- `packages/db` (`@shear/db`):
  - Drizzle ORM Postgres schema (`src/schema.ts`) & initial SQL migration (`drizzle/0000_slow_micromacro.sql`): `guards`, `poolProfiles`, `signals`, `exits`, `replayFixtures`, `replayEvents`
  - Client & repositories: `createDb(databaseUrl?)`, `getDatabaseUrlFromEnv()`, `GuardRepository`, `PostgresGuardRepository`, `MemoryGuardRepository`, `createGuardRepositoryFromEnv()`, `validateCreateGuardInput`, `validateUpdateGuardInput`, `GuardValidationError`
- `apps/worker` (`@shear/worker`):
  - WS Manager (`src/ws-manager.ts`), Reactive LP Poller (`src/reactive-poller.ts`), Event Bus (`src/event-bus.ts`), `WorkerRiskPipeline` (`src/risk-pipeline.ts`), `GuardSyncLoop`, `CreditBudgetMonitor`, `createHealthServer`, `Dockerfile`, `fly.toml`.
- `apps/web` (`@shear/web`):
  - API routes: `GET`/`POST /api/scan`, `GET`/`POST /api/guards`, `PATCH`/`DELETE /api/guards/[id]`, `GET /api/events/stream`, `GET /api/stonks`, `GET /api/replay/fixtures` (zero live CoinGecko calls), `GET /api/replay/[slug]` (chronological playback + SHA-256 receipt)
  - UI: `SolanaWalletProvider`, `ShearDashboard` (`Wallet Scanner` | `Stonk Pools (MEME / TSLAx)` | `Replay Lab (60-Token Proof)`), `RiskCard`, `GuardSettingsDrawer`, `StonkPoolsView`, `ReplayLabView` (interactive SVG chart, tripwire board, 60-token calibration table, `<CgAttribution />`)
- `scripts/`:
  - `spike:latency` (`scripts/spike-latency.ts`), `replay:ingest` (`scripts/ingest-replay.ts`), `replay:calibrate` (`scripts/calibrate-replay.ts`)

---

## Chronological Log

### 2026-12-02 — Phase 0: Workspace, Governance & Build Plan Initialized (Orchestrator)
- **Repos:** `deyoungjohn/shear-lab` (private) & `deyoungjohn/shear` (public)
- **Summary:** Established 7-phase build plan, `AGENTS.md`, `ORCHESTRATOR.md` (`DEC-001`–`DEC-005`), `MEMORY.md`, `FRICTION_LOG.md`.

### 2026-12-02 — Phase 1: Monorepo Scaffold, `@shear/cg` Client & Day 1 Latency Spike (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/1` · merged at `33996dc`
- **Summary:** Scaffolded npm workspaces monorepo, built server-only `@shear/cg` client + `<CgAttribution />`, and Day 1 latency spike. Verified 14/14 tests.

### 2026-12-02 — Phase 2: `@shear/db` Drizzle Schema, Wallet Risk Scanner API & Connect & Scan UI (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/2` · merged at `45e7982`
- **Summary:** Built 6-table Drizzle schema + migration (`@shear/db`), `/api/scan` + `/api/guards` CRUD routes, `SolanaWalletProvider`, `ShearDashboard`, `RiskCard`, `GuardSettingsDrawer`. Verified 23/23 tests.

### 2026-12-03 — Phase 3: Long-Running CoinGecko WS Worker, Reactive LP Poller & SSE Stream (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/3` · merged at `73f991a`
- **Summary:** Built `CoinGeckoWsManager` (`G1`/`G2`/`G5`), `ReactiveLiquidityPoller`, `UpstashRedisEventBus` + `MemoryEventBus`, `GuardSyncLoop`, `CreditBudgetMonitor`, `/health`, `Dockerfile`/`fly.toml`, and `/api/events/stream` SSE route. Verified 29/29 tests.

### 2026-12-03 — Phase 4: Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/4` · merged at `981ff12`
- **Summary:** Built pure `@shear/core` Drain Velocity Engine + SHA-256 receipts + advisory LLM rationale writer, wired `WorkerRiskPipeline` into `apps/worker`, built `/api/stonks` + `StonkPoolsView`. Verified 40/40 tests.

### 2026-12-03 — Phase 5: Replay Lab & 60-Token Empirical Calibration (Agent 1)
- **PR / Commit:** Branch `feat/phase-5-replay-lab` · commit `a440e63` (packaged in `shear-phase-5-handoff.zip` per `DEC-006`)
- **Summary:**
  - Built historical ingestion CLI (`scripts/ingest-replay.ts`, `scripts/ingest-replay-lib.ts`, `scripts/replay-manifest.example.json`, `npm run replay:ingest`) enforcing `FL-001` DEX gate and `<= 30d` window, upserting into `@shear/db` `replay_fixtures` & `replay_events`, and exiting cleanly when credentials are unset (`DEC-005`).
  - Built deterministic calibration runner (`apps/web/src/lib/replay-calibration.ts`, `scripts/calibrate-replay.ts`, `npm run replay:calibrate`) executing the exact `@shear/core` `DrainVelocityTracker` (`DEC-004`) across a 60-token dataset (`apps/web/src/lib/replay-fixtures.ts`: 30 PumpSwap/Meteora DAMM v2 rugs + 30 healthy tokens, including 3 flagship trade-by-trade rugs).
  - Empirical 60-token calibration metrics (`seeded-fixtures`): **Precision 96.5%** (28 TP / 1 FP), **Recall 93.3%** (28/30 rugs caught, 2 flash rugs FN), **F1 94.9%**, **FPR 3.3%**, **Median Lead Time 115s / 288 blocks** before ≥80% liquidity collapse.
  - Built zero-live-call API routes (`GET /api/replay/fixtures`, `GET /api/replay/[slug]`) reading from Postgres when populated or falling back cleanly to `seeded-fixtures` (`apps/web/src/lib/replay-store.ts`).
  - Built interactive Replay Lab Hero UI (`apps/web/src/components/ReplayLabView.tsx` + tab in `ShearDashboard.tsx`) with 3 flagship rug cards, Play/Pause/Step/Reset/Speed (`1x`/`2x`/`5x`)/Scrubber, pure-SVG Reserve & Drain Velocity chart with `WARN`/`EXIT`/`Collapse` markers, 5-card Tripwire Status Board, SHA-256 Incident Receipt banner, event tape, filterable 60-token table, and visible `<CgAttribution />`.
- **Verification:**
  - `npm install` — passed
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build including `/api/replay/fixtures` and `/api/replay/[slug]`)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (11 test files, **45/45** tests green)
  - `npm run replay:calibrate` — passed (96.5% precision, 93.3% recall, 3.3% FPR, 115s / 288 blocks median lead time)
  - `npm run replay:ingest` (no keys) — exited cleanly with code 0 (`DEC-005`)
- **Next:** Orchestrator to review/merge `feat/phase-5-replay-lab` via worktree (`DEC-006`), apply `shear-lab-agent-1-phase-5.bundle`, and dispatch Phase 6 (Jupiter Swap API, Solana Actions/Blinks `/api/actions/exit/[pool]`, policy-bounded `Auto` executor, Telegram alerts, Solana Memo receipts + "USD Saved" cron, and Live Feed & Receipts UI).

### 2026-12-03 — Live CoinGecko Analyst Benchmark Run & Track Finalized (Orchestrator)
- **Command:** `npm run spike:latency -- --duration-sec 60` (using gitignored, untracked `shear/.env`)
- **Results (2026-12-03T10:47:59Z):**
  - **REST `liquidity_events`:** PumpSwap `466 ms` (OK), Meteora DAMM v2 `440 ms` (OK) — both verified live with sub-500ms latency.
  - **WS `OnchainTrade (G2)` (`n = 4`):** `min = 3,164 ms`, `p50 = 4,929 ms`, `p95/max = 106,229 ms` (1 outlier), `verdict = NO_GO` on strict `<10s` p95 gate.
- **Decision (`DEC-007`):** Finalized track as **`AI Agents`**. With ~4.9s median WS latency and ~450ms `liquidity_events` probes, Shear excels at multi-minute drains, developer-history risk cards, Ask-mode Solana Blinks, and Replay Lab calibration (not single-slot MEV frontrunning).

### 2026-12-03 — Phase 5 PR #5 Merged, High-Volume Benchmark Run 2 & Phase 6 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/5` · merged into `shear` `main` at `5cbb8dc`
- **Summary:**
  - Moved `shear-phase-5-handoff.zip` out of Windows Downloads into `.bundles/phase-5/`, applied in `.worktrees/agent-1-phase-5`, verified secret scan (0 matches), `npm run build`, `npm run typecheck`, `npm run lint`, `npm test` (45/45 across 11 files), `npm run replay:calibrate` (96.5% precision / 93.3% recall / 3.3% FPR / 115s median lead time), and `npm run replay:ingest` (graceful no-key exit).
  - Merged PR #5 into `deyoungjohn/shear` `main` (`5cbb8dc`) and merged `shear-lab-agent-1-phase-5.bundle` cleanly into `shear-lab` `main`.
  - **High-Volume Live Benchmark Run 2 (`2026-12-03T10:54:49Z`):** Verified live `liquidity_events` returning **4 real LP-remove events** on PumpSwap (`1,188 ms`) and **2 real LP-remove events** on Meteora DAMM v2 (`536 ms`). Confirmed `FL-011` (CoinGecko WS sends an initial last-trade snapshot on `set_pools` subscribe; live trades in Run 1 arrived in **3.16s–4.93s**).
  - Authored `prompts/agent-1-phase-6.md` for Phase 6 (Jupiter Swap API, Solana Actions/Blinks, policy-bounded `Auto` executor, Telegram alerts, Solana Memo receipts + "USD Saved" cron, Live Feed & Receipts UI tab, plus `FL-011` WS snapshot filter).
- **Next:** Agent 1 implements Phase 6 on `feat/phase-6-execution-blinks`.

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
