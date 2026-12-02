# Handoff — Agent 1 (Phase 1: Monorepo Scaffold, `@shear/cg` & Day 1 Latency Spike)

- **Agent:** Agent 1 (Cloud)
- **Date:** 2026-12-02
- **Target Repo / Branch:** `deyoungjohn/shear` · `feat/phase-1-scaffold-cg-spike` (commit `237062e`, branched off `main` `33e7838`)
- **PR Status:** Ready for push & PR creation targeting `main` via `shear-phase-1.bundle` (cloud sandbox lacks GitHub write credentials / `gh` CLI — see `FL-005`). Did **not** push to or merge into `shear` `main`.

---

## Orchestrator Notification — `shear-lab` Visibility Decision (`DEC-001`)

The user made `deyoungjohn/shear-lab` **public** on 2026-12-02 so it could be attached to this cloud agent chat session.
- **Action for Orchestrator:** Review `DEC-001` (which originally designated `shear-lab` as private) and decide whether to keep it public during remaining cloud-agent phases or revert it to private after handoffs. All files remain strictly secret-free per Rule 3.

---

## What Was Built

### 1. Monorepo Scaffold (`deyoungjohn/shear`)
- Root `package.json` using npm workspaces (`apps/*`, `packages/*`) with scripts: `typecheck`, `lint`, `test`, `build`, `spike:latency`, `dev:web`, `dev:worker`.
- Root `tsconfig.base.json` (strict TS, `noUncheckedIndexedAccess`, `NodeNext`) and `vitest.config.ts`.
- `apps/web` (`@shear/web`): Bootable Next.js 15 App Router + Tailwind CSS app transpiling `@shear/cg` and `@shear/core`, rendering a clean Phase 1 landing/status page with `<CgAttribution />`.
- `apps/worker` (`@shear/worker`): Minimal Node/TS entry stub (`src/index.ts`) ready for Phase 3 WS manager.
- `packages/core` (`@shear/core`): Shared domain types (`SUPPORTED_DEXES`, `SupportedDex`, `isSupportedDex`, `GuardMode`, `ExitTarget`, `RiskAction`).
- `packages/db` (`@shear/db`): Minimal package shell (`DatabaseConfig`, `getDatabaseUrlFromEnv`) ready for Phase 2 Drizzle schema.
- `.env.example`: Updated with `CG_API_BASE_URL`, `CG_WS_URL`, `SPIKE_PUMPSWAP_POOL`, `SPIKE_METEORA_POOL`, `SPIKE_DURATION_SEC` (zero real keys).

### 2. Server-Only CoinGecko Client (`packages/cg` / `@shear/cg`)
- Clean export split:
  - `@shear/cg`: strictly server-only (`assertServerEnvironment()` throws `ServerOnlyError` if `typeof window !== "undefined"`), authenticates via `x-cg-pro-api-key` against `https://pro-api.coingecko.com/api/v3`.
  - `@shear/cg/attribution`: client-safe `<CgAttribution />` React component rendering `"Data by CoinGecko API"` linked to `https://www.coingecko.com/en/api`.
- **Caching (`src/cache.ts`):** `CacheAdapter` interface with `UpstashRedisCache` (native fetch against Upstash REST API) and `MemoryCache` fallback, enforcing exact blueprint TTLs (`60s` balances, `3600s` token info / PnL / trades, `900s` top holders, `300s` stonk pools, `0` cacheless for `liquidity_events` and `/trades/range`).
- **Rate Limiter & Budget Guard (`src/rate-limiter.ts`, `src/client.ts`):** `TokenBucketRateLimiter` defaulting to 450 RPM (headroom under 500 RPM Analyst limit) + `getApiKeyUsage()` & `checkCreditBudget(warnThresholdPct)` on `GET /key`.
- **Typed Endpoints & Hard Constraints:**
  - `getWalletBalances`, `getTokenInfo`, `getWalletPnl`, `getWalletTrades`, `getTopHolders` (default `include_pnl_details=true`)
  - `getLiquidityEvents` — **hard-gated** to `pumpswap` and `meteora-damm-v2` (throws `UnsupportedDexError` before any HTTP request per `FL-001`), strictly cacheless.
  - `getStonkPools` — hits `/onchain/pools/megafilter` with `networks=solana&quote_token_preset=rwa_stock&dexes=meteora-damm-v2,pumpswap` and **never** sends `checks=no_honeypot` (`FL-002`).
  - `getPoolTradesRange` — enforces `include_anomalous=false`, validates `0 < (toUnix - fromUnix) <= 30 * 86400` (`InvalidTimeRangeError`), cacheless in Redis.
- Exported WS payload types (`OnchainSimpleTokenPriceMessage` G1, `OnchainTradeMessage` G2, `OnchainPoolStatsMessage` G5) for `scripts/spike-latency.ts` and Phase 3 `apps/worker`.

### 3. Day 1 Latency Benchmark Spike (`scripts/spike-latency.ts` + `scripts/spike-latency-lib.ts`)
- Invoked via `npm run spike:latency` (accepts `--pumpswap-pool`, `--meteora-pool`, `--duration-sec`, `--rpc-url` or env vars; auto-discovers pools if omitted).
- Subscribes to CoinGecko WS `OnchainTrade (G2)`, compares block timestamp (payload `t` or Solana RPC `getBlockTime`) vs. local arrival `Date.now()`, and probes REST `getLiquidityEvents()` on both DEXes.
- Outputs JSON + Markdown summary with p50/p95/max latency and explicit `GO` / `NO_GO` verdict against the 10-second threshold.
- Exits gracefully with setup instructions when `CG_PRO_API_KEY` is unset (`DEC-005`).

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `feat/phase-1-scaffold-cg-spike`:

| Command | Result |
| :--- | :--- |
| `npm install` | Passed (409 packages installed) |
| `npm run build` | Passed (`@shear/core`, `@shear/cg`, `@shear/db`, `@shear/worker`, `@shear/web` Next.js 15 production build) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (2 test files, **14/14** tests green: `packages/cg/test/client.test.ts` 9/9, `scripts/test/spike-latency.test.ts` 5/5) |
| `npm run spike:latency` (no key) | Passed (exited code 0 with clear setup instructions per `DEC-005`) |
| Secret / `.env` check | Clean (`git status` / `git diff` verified — zero real keys or `.env` files) |

### Live Latency Spike Status (`DEC-005`)
`CG_PRO_API_KEY` was not present in the cloud sandbox environment, so the live 60-second benchmark was not executed here. After pushing/merging Phase 1, run locally:
```bash
CG_PRO_API_KEY=<your-key> npm run spike:latency -- --duration-sec 60
```
Record the p50/p95/max results in `MEMORY.md` to finalize track positioning (`AI Agents` vs. `Trading & Financial Markets`).

---

## Known Gaps & Notes for Agent 2 (Phase 2: `packages/db` + Wallet Risk Scanner)

1. **Git Push Needed:** Apply `shear-phase-1.bundle` to push `feat/phase-1-scaffold-cg-spike` and open the PR on `deyoungjohn/shear`, and apply `shear-lab-agent-1.bundle` to push `MEMORY.md`, `FRICTION_LOG.md`, and `handoffs/agent-1.md` to `deyoungjohn/shear-lab` `main`.
2. **Using `@shear/cg` in Next.js API Routes:**
   - Import server client only in API routes / Server Components: `import { createCoinGeckoClient } from "@shear/cg";`
   - Import `<CgAttribution />` in client or server UI components via `@shear/cg/attribution` (never import from `@shear/cg` root in `"use client"` components).
3. **`packages/db` Ready for Drizzle:** `packages/db/package.json` is already wired into root `npm run build` and `npm run typecheck`. Add `drizzle-orm` + `postgres` (or `@neondatabase/serverless`) and export schema tables (`guards`, `pool_profiles`, `signals`, `exits`, `replay_fixtures`, `replay_events`) from `packages/db/src/index.ts`.
4. **Wallet Scan Endpoints Available Now:** `client.getWalletBalances(addr)`, `client.getTokenInfo(mint)`, `client.getWalletPnl(devAddr)`, `client.getWalletTrades(devAddr)`, and `client.getTopHolders(mint)` are all implemented, typed, cached with blueprint TTLs, and rate-limited.
