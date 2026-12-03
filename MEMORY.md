# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — tracked in `DEC-006`*)
- **Current Phase:** Phase 3 (`Agent 1`) implemented & verified on `feat/phase-3-ws-worker` (`2b1dd6c`) — packaged in `shear-phase-3-handoff.zip` for Orchestrator review & PR merge (`DEC-006`).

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
  - Phase 1 domain types: `SUPPORTED_DEXES`, `SupportedDex`, `isSupportedDex`, `GuardMode`, `ExitTarget`, `RiskAction` *(Phase 4 adds Drain Velocity Score engine & SHA-256 receipt hashing)*
- `packages/db` (`@shear/db`):
  - Drizzle ORM Postgres schema (`src/schema.ts`) & initial SQL migration (`drizzle/0000_slow_micromacro.sql`): `guards` (unique `(wallet_address, pool_address)`), `poolProfiles` (`pool_profiles`), `signals`, `exits`, `replayFixtures` (`replay_fixtures`), `replayEvents` (`replay_events`)
  - Inferred types: `Guard`, `NewGuard`, `PoolProfile`, `NewPoolProfile`, `Signal`, `NewSignal`, `ExitRecord`, `NewExitRecord`, `ReplayFixture`, `NewReplayFixture`, `ReplayEvent`, `NewReplayEvent`
  - Client & repositories: `createDb(databaseUrl?)`, `getDatabaseUrlFromEnv()`, `GuardRepository`, `PostgresGuardRepository`, `MemoryGuardRepository`, `createGuardRepositoryFromEnv()`, `validateCreateGuardInput`, `validateUpdateGuardInput`, `GuardValidationError`
- `apps/worker` (`@shear/worker`):
  - WS Manager (`src/ws-manager.ts`): `CoinGeckoWsManager`, `MAX_WS_CONNECTIONS = 10`, `MAX_SUBS_PER_CHANNEL = 100`, `computeBackoffMs`, subscribes to `G1` (`OnchainSimpleTokenPrice`), `G2` (`OnchainTrade`), `G5` (`OnchainPoolStats`), heartbeat ping/pong watchdog, jittered exponential backoff reconnect, `onNormalizedEvent` hook for Phase 4.
  - Reactive LP Poller (`src/reactive-poller.ts`): `ReactiveLiquidityPoller`, `shouldTriggerReactivePoll({ reserveDropPct, currentScore })` (`>5%` or `>=20`), DEX-gated (`FL-001`), cooldown + per-pool event-ID deduplication.
  - Event Bus (`src/event-bus.ts`): `ShearLiveEvent` discriminated union (`reserve_update` | `trade` | `pool_stats` | `liquidity_remove` | `credit_budget` | `worker_status`), `UpstashRedisEventBus` (`LPUSH`+`LTRIM` 200 ring buffer + `PUBLISH`), `MemoryEventBus`, `createEventBusFromEnv()`.
  - Ops & Runtime: `GuardSyncLoop` (15s Postgres active-guard sync + `WORKER_WATCH_POOLS` fallback), `CreditBudgetMonitor` (10-min `/key` check), `createHealthServer` (`GET /health`), `startWorkerFromEnv(options)`, `apps/worker/Dockerfile`, `apps/worker/fly.toml`.
- `apps/web` (`@shear/web`):
  - API routes: `GET`/`POST /api/scan`, `GET`/`POST /api/guards`, `PATCH`/`DELETE /api/guards/[id]`, `GET /api/events/stream` (SSE bridge over Upstash Redis ring buffer with `?pool=` filter and keepalive comments)
  - UI: `SolanaWalletProvider` (Phantom, Solflare, Wallet Standard/Backpack), `ShearDashboard`, `RiskCard`, `GuardSettingsDrawer`, visible `<CgAttribution />`

---

## Chronological Log

### 2026-12-02 — Phase 0: Workspace, Governance & Build Plan Initialized (Orchestrator)
- **Repos:** `deyoungjohn/shear-lab` (private) & `deyoungjohn/shear` (public)
- **Summary:**
  - Read `shear_product_blueprint.md` and established the 7-phase build plan in `BUILD_PLAN.md`.
  - Created `AGENTS.md` with hard rules (Rule 1: only Orchestrator pushes to `shear` `main`; agents branch + PR; agents may push docs directly to `shear-lab` `main`).
  - Created `ORCHESTRATOR.md` with initial ADRs (`DEC-001` through `DEC-005`).
  - Created `MEMORY.md` and `FRICTION_LOG.md` (pre-seeded with verified CoinGecko/Solana API constraints).
  - Configured `shear-lab/.gitignore` to ignore the nested `shear/` repository.
  - Set default branch to `main` and removed `master` on both repositories.
  - Authored `prompts/agent-1.md` for Cloud Agent 1 (Phase 1: monorepo scaffold, `packages/cg`, Day 1 latency spike script).
- **Next:** Dispatch Cloud Agent 1 with `prompts/agent-1.md`.

### 2026-12-02 — Phase 1: Monorepo Scaffold, `@shear/cg` Client & Day 1 Latency Spike (Agent 1)
- **PR / Commit:** Branch `feat/phase-1-scaffold-cg-spike` · commit `237062e` (packaged in `shear-phase-1.bundle` for push + PR targeting `main`, as cloud sandbox lacks GitHub push credentials — see `FL-005`)
- **Orchestrator Notice (`DEC-001`):** User changed `deyoungjohn/shear-lab` visibility to **public** so it could be attached to the cloud agent chat. Review `DEC-001` / repo privacy once cloud agent handoffs are complete (see `FL-004`).
- **Summary:**
  - Scaffolded npm workspaces monorepo (`apps/web`, `apps/worker`, `packages/cg`, `packages/core`, `packages/db`, `scripts/`) with strict `tsconfig.base.json` and Vitest (`vitest.config.ts`).
  - Built bootable Next.js 15 App Router + Tailwind CSS shell in `apps/web` rendering `<CgAttribution />` from `@shear/cg/attribution`, plus minimal entry stubs for `apps/worker`, `packages/core`, and `packages/db`.
  - Implemented full server-only `@shear/cg` client with browser guard (`ServerOnlyError`), `UpstashRedisCache` + `MemoryCache` with exact blueprint TTLs, 450 RPM `TokenBucketRateLimiter`, `/key` `checkCreditBudget()`, strict DEX gate (`UnsupportedDexError` for non-`pumpswap`/`meteora-damm-v2`), Solana `megafilter` omitting `checks=no_honeypot`, and ≤30d `include_anomalous=false` `getPoolTradesRange()`.
  - Implemented Day 1 latency benchmark spike (`scripts/spike-latency.ts` + testable `scripts/spike-latency-lib.ts`) supporting WS `OnchainTrade (G2)` + REST `liquidity_events` timing and 10s p95 GO/NO_GO reporting.
  - Updated `.env.example` with `CG_API_BASE_URL`, `CG_WS_URL`, `SPIKE_PUMPSWAP_POOL`, `SPIKE_METEORA_POOL`, `SPIKE_DURATION_SEC` (all placeholder/empty values; zero secrets).
- **Verification:**
  - `npm install` — passed (409 packages)
  - `npm run build` — passed (all 5 workspaces + Next.js 15 static prerender)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (2 test files, 14/14 tests passed)
  - `npm run spike:latency` (without `CG_PRO_API_KEY`) — exited cleanly with setup instructions (`DEC-005`)
- **Next:** Orchestrator to push `feat/phase-1-scaffold-cg-spike` from bundle, open/review/merge PR, run live `CG_PRO_API_KEY=... npm run spike:latency -- --duration-sec 60` to finalize track positioning, and dispatch Agent 2 (Phase 2: `packages/db` Drizzle schema + Wallet Risk Scanner).

### 2026-12-02 — Phase 1 PR #1 Merged & Bundle/Worktree Workflow Adopted (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/1` · merged into `shear` `main` at `33996dc`
- **Summary:**
  - Adopted `DEC-006` (per-agent git worktree under `.worktrees/<agent>` + git bundle handoff workflow) in `ORCHESTRATOR.md`, `AGENTS.md`, and `.gitignore`.
  - Applied `shear-phase-1.bundle` into `.worktrees/agent-1`, reviewed all `@shear/cg` constraints (`FL-001`, `FL-002`, `ServerOnlyError`, `<CgAttribution />`), verified zero secret patterns, and ran `npm ci`, `build`, `typecheck`, `lint`, `test` (14/14), and `spike:latency` (graceful no-key exit).
  - Pushed `feat/phase-1-scaffold-cg-spike`, opened PR #1, merged into `deyoungjohn/shear` `main`, and fast-forwarded `shear-lab` `main` with `shear-lab-agent-1.bundle`.
- **Next:** Run live `spike:latency` once `CG_PRO_API_KEY` is available, and author `prompts/agent-2.md` for Phase 2 (`packages/db` + Wallet Risk Scanner).

### 2026-12-02 — Phase 2: `@shear/db` Drizzle Schema, Wallet Risk Scanner API & Connect & Scan UI (Agent 1)
- **PR / Commit:** Branch `feat/phase-2-db-wallet-scanner` · commit `e65fbe6` (packaged in `shear-phase-2-handoff.zip` per `DEC-006`)
- **Summary:**
  - Implemented full Drizzle ORM + `postgres` schema in `packages/db/src/schema.ts` across all 6 tables (`guards`, `pool_profiles`, `signals`, `exits`, `replay_fixtures`, `replay_events`), Drizzle Kit config, initial SQL migration (`packages/db/drizzle/0000_slow_micromacro.sql`), `createDb()`, and `GuardRepository` (`PostgresGuardRepository` + `MemoryGuardRepository` fallback + strict input validators).
  - Built server-only Wallet Risk Scanner (`apps/web/src/lib/scanner.ts`) and Next.js API routes: `GET`/`POST /api/scan`, `GET`/`POST /api/guards`, `PATCH`/`DELETE /api/guards/[id]`. Includes base58 validation, zero-liquidity dust filtering, top-15 cap, serial-rugger `/pnl` analysis, top-10 holder concentration, stonk-pool tagging, and clearly labeled `source: "demo"` fallback when `CG_PRO_API_KEY` is unset.
  - Built Connect & Scan + Guard Settings UI (`SolanaWalletProvider`, `ShearDashboard`, `RiskCard`, `GuardSettingsDrawer`) with Phantom/Solflare/Wallet Standard (Backpack) support, paste-any-wallet search + Demo Wallet button, summary metrics, risk pills, Watch/Ask/Auto guard policy drawer, and visible `<CgAttribution />`.
  - Added root `package.json` React 19 `overrides` to prevent `@solana/wallet-adapter-wallets` transitive deps from hoisting `react-dom@16` (`FL-007`).
- **Verification:**
  - `npm install` + `npm run db:generate --workspace=@shear/db` — passed (SQL migration generated)
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (4 test files, **23/23** tests passing)
- **Next:** Orchestrator to review/merge `feat/phase-2-db-wallet-scanner` via worktree (`DEC-006`), apply `shear-lab-agent-1-phase-2.bundle`, and dispatch Phase 3 (`apps/worker` CoinGecko WS manager & reactive `liquidity_events` poller).

### 2026-12-02 — Phase 2 PR #2 Merged & Windows Downloads Auto-Ingest Enabled (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/2` · merged into `shear` `main` at `45e7982`
- **Summary:**
  - Applied `shear-phase-2.bundle` in dedicated worktree `.worktrees/agent-1-phase-2`, reviewed `@shear/db` schema/repositories, `/api/scan`, `/api/guards`, and `ShearDashboard` (`<CgAttribution />` verified, zero secret matches).
  - Verified `npm ci` (1,403 packages), `npm run build` (5 workspaces + Next.js 15), `npm run typecheck`, `npm run lint`, and `npm test` (23/23 tests across 4 files).
  - Pushed `feat/phase-2-db-wallet-scanner`, opened and merged PR #2 into `deyoungjohn/shear` `main`, and fast-forwarded `shear-lab` `main` with `shear-lab-agent-1-phase-2.bundle`.
  - Updated `DEC-006` and `.gitignore` (`.bundles/`): going forward, Orchestrator copies cloud agent handoff zips directly from `/mnt/c/Users/DELL/Downloads` upon user nudge (no chat uploads required).
- **Next:** Dispatch Phase 3 (`apps/worker` CoinGecko WS manager & reactive `liquidity_events` poller).

### 2026-12-03 — Phase 3: Long-Running CoinGecko WS Worker, Reactive LP Poller & SSE Stream (Agent 1)
- **PR / Commit:** Branch `feat/phase-3-ws-worker` · commit `2b1dd6c` (packaged in `shear-phase-3-handoff.zip` per `DEC-006`)
- **Summary:**
  - Built `CoinGeckoWsManager` (`apps/worker/src/ws-manager.ts`) subscribing to `G1` (`OnchainSimpleTokenPrice`), `G2` (`OnchainTrade` with `txf`), and `G5` (`OnchainPoolStats`), enforcing Analyst plan caps (`MAX_WS_CONNECTIONS = 10`, `MAX_SUBS_PER_CHANNEL = 100`), ping/pong heartbeat watchdog, jittered exponential backoff reconnect, and `onNormalizedEvent` hook for Phase 4.
  - Built `ReactiveLiquidityPoller` (`apps/worker/src/reactive-poller.ts`) strictly dormant by default, triggered only on `reserveDropPct > 5` or `score >= 20`, hard-gated to `pumpswap` & `meteora-damm-v2` (`FL-001`), with per-pool cooldown and bounded event-ID deduplication.
  - Built normalized `EventBus` (`UpstashRedisEventBus` via Upstash REST pipeline `LPUSH`+`LTRIM`+`PUBLISH` and `MemoryEventBus` fallback), `GuardSyncLoop` (15s active-guard Postgres sync + `WORKER_WATCH_POOLS` fallback), `CreditBudgetMonitor` (10-min `/key` check), `GET /health` HTTP server, graceful shutdown, `apps/worker/Dockerfile`, and `apps/worker/fly.toml`.
  - Built `GET /api/events/stream` SSE endpoint in `apps/web` bridging Upstash Redis ring buffer to UI with `?pool=` filter and keepalive comments.
  - Updated `.env.example` with `WORKER_PORT`, `WORKER_WATCH_POOLS`, `WORKER_SYNC_INTERVAL_MS`, `WORKER_CREDIT_CHECK_INTERVAL_MS`.
- **Verification:**
  - `npm install` — passed
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build including `/api/events/stream`)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (6 test files, **29/29** tests green)
  - `node apps/worker/dist/index.js` (no key) — exited cleanly with instructions (`DEC-005`)
- **Next:** Orchestrator to review/merge `feat/phase-3-ws-worker` via worktree (`DEC-006`), apply `shear-lab-agent-1-phase-3.bundle`, and dispatch Phase 4 (`packages/core` Drain Velocity Engine, LLM rationale writer, and Stonk Pool scanner).

### 2026-12-03 — Phase 3 PR #3 Merged & Phase 4 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/3` · merged into `shear` `main` at `73f991a`
- **Summary:**
  - Copied `shear-phase-3-handoff.zip` directly from `/mnt/c/Users/DELL/Downloads` into `.bundles/phase-3/`, applied `shear-phase-3.bundle` in dedicated worktree `.worktrees/agent-1-phase-3`, reviewed `reactive-poller.ts` and `/api/events/stream` (`FL-001` gate, zero secret patterns).
  - Verified `npm ci`, `npm run build`, `npm run typecheck`, `npm run lint`, `npm test` (29/29 across 6 files), and `node apps/worker/dist/index.js` graceful no-key exit.
  - Pushed `feat/phase-3-ws-worker`, opened and merged PR #3 into `deyoungjohn/shear` `main`, fast-forwarded `shear-lab` `main`, and authored `prompts/agent-1-phase-4.md`.
- **Next:** Agent 1 implements Phase 4 (`@shear/core` Deterministic Drain Velocity Engine, advisory LLM rationale writer, worker integration, and `MEME / TSLAx` Stonk Pool scanner).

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
