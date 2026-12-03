# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — tracked in `DEC-006`*)
- **Current Phase:** Phase 4 merged (`PR #4`, `981ff12`) → Dispatching **Phase 5 (Agent 1 — Cloud)** (`prompts/agent-1-phase-5.md`).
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
  - Deterministic Drain Velocity Engine (`src/engine.ts`): `DECAY_HALF_LIFE_MS = 180_000`, `SIGNAL_WEIGHTS` (`LP_REMOVE: 50`, `DEV_SELL: 45`, `SELLER_SURGE: 20`, `WHALE_EXIT: 15`, `SERIAL_RUGGER: 10`), `WARN_THRESHOLD = 40`, `EXIT_THRESHOLD = 70`, `INSTANT_EXIT_LP_REMOVE_PCT = 30`, `decayFactor(ageMs)`, `evaluatePoolRisk(snapshot, config?, nowMs?)`, `DrainVelocityTracker` (`setPoolContext`, `ingestReserveUpdate`, `ingestTrade`, `ingestPoolStats`, `ingestLiquidityRemove`, `evaluate`, `getCurrentScore`)
  - Verifiable Receipts (`src/receipt.ts`): `buildIncidentReceipt`, `canonicalizeReceipt` (recursive sorted-key JSON), `hashIncidentReceipt` (64-char SHA-256 hex digest)
  - Advisory Rationale (`src/rationale.ts`): `buildDeterministicRationale`, `generateIncidentRationale(evaluation, options?)` (OpenAI/Gemini via native `fetch` with 4s timeout + instant deterministic template fallback; strictly read-only per Rule 5)
- `packages/db` (`@shear/db`):
  - Drizzle ORM Postgres schema (`src/schema.ts`) & initial SQL migration (`drizzle/0000_slow_micromacro.sql`): `guards`, `poolProfiles`, `signals`, `exits`, `replayFixtures`, `replayEvents`
  - Client & repositories: `createDb(databaseUrl?)`, `getDatabaseUrlFromEnv()`, `GuardRepository`, `PostgresGuardRepository`, `MemoryGuardRepository`, `createGuardRepositoryFromEnv()`, `validateCreateGuardInput`, `validateUpdateGuardInput`, `GuardValidationError`
- `apps/worker` (`@shear/worker`):
  - WS Manager (`src/ws-manager.ts`), Reactive LP Poller (`src/reactive-poller.ts`), Event Bus (`src/event-bus.ts`, now including `RiskSignalEvent`), `WorkerRiskPipeline` (`src/risk-pipeline.ts` wiring `DrainVelocityTracker` + rationale + SHA-256 receipt + DB `signals` persister + reactive poller wake at `score >= 20`), `GuardSyncLoop`, `CreditBudgetMonitor`, `createHealthServer`, `Dockerfile`, `fly.toml`.
- `apps/web` (`@shear/web`):
  - API routes: `GET`/`POST /api/scan`, `GET`/`POST /api/guards`, `PATCH`/`DELETE /api/guards/[id]`, `GET /api/events/stream`, `GET /api/stonks` (`StonkPoolsScanResult` via `@shear/cg` omitting `checks=no_honeypot`, with labeled `source: "demo"` fallback)
  - UI: `SolanaWalletProvider`, `ShearDashboard` (Wallet Scanner | Stonk Pools tab switcher), `RiskCard`, `GuardSettingsDrawer`, `StonkPoolsView` (dual-risk callout + guard config + `<CgAttribution />`)

---

## Chronological Log

### 2026-12-02 — Phase 0: Workspace, Governance & Build Plan Initialized (Orchestrator)
- **Repos:** `deyoungjohn/shear-lab` (private) & `deyoungjohn/shear` (public)
- **Summary:**
  - Read `shear_product_blueprint.md` and established the 7-phase build plan in `BUILD_PLAN.md`.
  - Created `AGENTS.md`, `ORCHESTRATOR.md` (`DEC-001`–`DEC-005`), `MEMORY.md`, `FRICTION_LOG.md`, and `prompts/agent-1.md`.
- **Next:** Dispatch Cloud Agent 1 with `prompts/agent-1.md`.

### 2026-12-02 — Phase 1: Monorepo Scaffold, `@shear/cg` Client & Day 1 Latency Spike (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/1` · merged at `33996dc`
- **Summary:** Scaffolded npm workspaces monorepo, built server-only `@shear/cg` client + `<CgAttribution />`, and Day 1 latency spike (`scripts/spike-latency.ts`). Verified 14/14 tests.

### 2026-12-02 — Phase 2: `@shear/db` Drizzle Schema, Wallet Risk Scanner API & Connect & Scan UI (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/2` · merged at `45e7982`
- **Summary:** Built 6-table Drizzle schema + migration (`@shear/db`), `/api/scan` + `/api/guards` CRUD routes, `SolanaWalletProvider`, `ShearDashboard`, `RiskCard`, `GuardSettingsDrawer`. Verified 23/23 tests.

### 2026-12-03 — Phase 3: Long-Running CoinGecko WS Worker, Reactive LP Poller & SSE Stream (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/3` · merged at `73f991a`
- **Summary:** Built `CoinGeckoWsManager` (`G1`/`G2`/`G5`), `ReactiveLiquidityPoller`, `UpstashRedisEventBus` + `MemoryEventBus`, `GuardSyncLoop`, `CreditBudgetMonitor`, `/health`, `Dockerfile`/`fly.toml`, and `/api/events/stream` SSE route. Verified 29/29 tests.

### 2026-12-03 — Phase 4: Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner (Agent 1)
- **PR / Commit:** Branch `feat/phase-4-risk-engine-stonks` · commit `5e7bee0` (packaged in `shear-phase-4-handoff.zip` per `DEC-006`)
- **Summary:**
  - Implemented pure, side-effect-free Drain Velocity Score engine (`packages/core/src/engine.ts`) with 3-minute half-life decay, all 5 blueprint tripwires (`LP_REMOVE` 50 + ≥30% instant `EXIT` override, `DEV_SELL` 45, `SELLER_SURGE` 20, `WHALE_EXIT` 15, `SERIAL_RUGGER` 10 static prior), `evaluatePoolRisk()`, and rolling `DrainVelocityTracker`.
  - Implemented verifiable incident receipt builder, canonicalizer, and 64-char SHA-256 hex hasher (`packages/core/src/receipt.ts`).
  - Implemented strictly advisory LLM incident rationale writer (`packages/core/src/rationale.ts`) supporting OpenAI/Gemini with 4s timeout and instant deterministic template fallback (Rule 5 compliant).
  - Wired `WorkerRiskPipeline` (`apps/worker/src/risk-pipeline.ts`) into `apps/worker/src/index.ts`, adding `RiskSignalEvent` to `EventBus`, waking `ReactiveLiquidityPoller` automatically at `score >= 20`, and persisting `WARN`/`EXIT` signals to `@shear/db`'s `signals` table when Postgres is configured.
  - Built `GET /api/stonks` (`apps/web/src/lib/stonks.ts`, `route.ts`) using `@shear/cg`'s `getStonkPools()` (omitting `checks=no_honeypot` per `FL-002`) with labeled demo fallback, and added **Stonk Pools (`MEME / TSLAx`)** tab (`StonkPoolsView.tsx`) to `ShearDashboard` with dual-risk callout, guard configuration, and `<CgAttribution />`.
- **Verification:**
  - `npm install` — passed
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build including `/api/stonks`)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (9 test files, **40/40** tests green)
- **Next:** Orchestrator to review/merge `feat/phase-4-risk-engine-stonks` via worktree (`DEC-006`), apply `shear-lab-agent-1-phase-4.bundle`, and dispatch Phase 5 (Replay Lab historical ingestion, 60-token calibration runner, and trade-by-trade playback UI).

### 2026-12-03 — Phase 4 PR #4 Merged, Move-Bundles Rule Added & Phase 5 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/4` · merged into `shear` `main` at `981ff12`
- **Summary:**
  - Moved `shear-phase-1-handoff.zip` through `shear-phase-4-handoff.zip` out of `/mnt/c/Users/DELL/Downloads` into `.bundles/phase-{1..4}/` and recorded the **move-never-copy** rule in `ORCHESTRATOR.md` (Rule 3 / `DEC-006`) and `MEMORY.md`.
  - Applied `shear-phase-4.bundle` in dedicated worktree `.worktrees/agent-1-phase-4`, reviewed `@shear/core` (`engine.ts`, `receipt.ts`, `rationale.ts` — Rule 5 compliant, zero secret patterns), and verified `npm run build`, `npm run typecheck`, `npm run lint`, and `npm test` (40/40 across 9 files).
  - Pushed `feat/phase-4-risk-engine-stonks`, opened and merged PR #4 into `deyoungjohn/shear` `main`, fast-forwarded `shear-lab` `main`, and authored `prompts/agent-1-phase-5.md`.
- **Next:** Agent 1 implements Phase 5 (Replay Lab historical ingestion script, 60-token empirical calibration runner, zero-live-call playback API, and interactive Replay Lab Hero UI).

### 2026-12-03 — Live CoinGecko Analyst Benchmark Run & Track Finalized (Orchestrator)
- **Command:** `npm run spike:latency -- --duration-sec 60` (using gitignored, untracked `shear/.env`)
- **Results (2026-12-03T10:47:59Z):**
  - **REST `liquidity_events`:** PumpSwap `466 ms` (OK), Meteora DAMM v2 `440 ms` (OK) — both verified live with sub-500ms latency.
  - **WS `OnchainTrade (G2)` (`n = 4`):** `min = 3,164 ms`, `p50 = 4,929 ms`, `p95/max = 106,229 ms` (1 outlier), `verdict = NO_GO` on strict `<10s` p95 gate.
- **Decision (`DEC-007`):** Finalized track as **`AI Agents`**. With ~4.9s median WS latency and ~450ms `liquidity_events` probes, Shear excels at multi-minute drains, developer-history risk cards, Ask-mode Solana Blinks, and Replay Lab calibration (not single-slot MEV frontrunning).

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
