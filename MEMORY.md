# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — Orchestrator notified for `DEC-001` review*)
- **Current Phase:** Phase 1 (`Agent 1`) merged into `shear` `main` via PR #1 (`33996dc`) → Ready for live `spike:latency` run & Phase 2 (`Agent 2`).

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
- `packages/db` (`@shear/db`): Phase 1 shell (`DatabaseConfig`, `getDatabaseUrlFromEnv`); *Pending Phase 2 Drizzle schema*
- `apps/worker` (`@shear/worker`): Phase 1 entry stub (`getWorkerInfo`); *Pending Phase 3 WS worker*
- `apps/web` (`@shear/web`): Next.js 15 App Router + Tailwind CSS landing/status page rendering `<CgAttribution />`; *Pending Phase 2–6 screens*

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
