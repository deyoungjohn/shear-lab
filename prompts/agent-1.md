# Agent 1 Prompt — Phase 1: Monorepo Scaffold, `packages/cg` Client & Day 1 Latency Spike

**Assigned Agent:** Agent 1 (Cloud Agent)  
**Phase:** Phase 1 (Days 1–2)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-1-scaffold-cg-spike` (branched off `main`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, clone/pull `deyoungjohn/shear-lab` (`main`) and read:
1. `AGENTS.md` (hard rules — especially **Rule 1**: you MUST NOT push to `shear` `main`; open a PR from your feature branch for Orchestrator review)
2. `ORCHESTRATOR.md` (binding architectural decisions `DEC-001` through `DEC-005`)
3. `BUILD_PLAN.md` (Phase 1 specification and downstream phase boundaries)
4. `MEMORY.md` & `FRICTION_LOG.md` (existing constraints `FL-001` through `FL-003`)
5. `shear_product_blueprint.md` (full product & API specification)

---

## 1. Your Mission
Build the foundational monorepo structure for **Shear**, implement the server-only **CoinGecko Analyst API client (`packages/cg`)**, and build the **Day 1 Latency Benchmark Spike (`scripts/spike-latency.ts`)** on branch `feat/phase-1-scaffold-cg-spike` in `deyoungjohn/shear`.

Stay strictly within Phase 1 scope. Do not implement Phase 2+ database tables, wallet scan UI, full WS worker loop, or Jupiter swap logic — leave clean stubs/boundaries so Agent 2+ can build directly on your foundation.

---

## 2. Detailed Deliverables

### Deliverable A — Monorepo Scaffold (`deyoungjohn/shear`)
Configure `deyoungjohn/shear` as a clean TypeScript monorepo using **npm workspaces** (`DEC-003`):
- Root `package.json` with workspaces: `["apps/*", "packages/*"]` and root scripts:
  - `npm run typecheck`
  - `npm run lint`
  - `npm test`
  - `npm run build`
  - `npm run spike:latency`
- Root `tsconfig.base.json` (strict TypeScript).
- Workspace shells:
  - `apps/web` — Minimal bootable **Next.js 15 (App Router)** + **Tailwind CSS** app with a clean landing/status placeholder page rendering `<CgAttribution />` from `@shear/cg`.
  - `apps/worker` — Minimal Node/TypeScript entry stub (`src/index.ts`) ready for Phase 3 WS worker.
  - `packages/cg` (`@shear/cg`) — Full Phase 1 implementation (see Deliverable B).
  - `packages/core` (`@shear/core`) — Minimal package shell exporting shared domain types (`SupportedDex = "pumpswap" | "meteora-damm-v2"`, `GuardMode = "watch" | "ask" | "auto"`, `ExitTarget = "USDC" | "SOL"`, `RiskAction = "OK" | "WARN" | "EXIT"`).
  - `packages/db` (`@shear/db`) — Minimal package shell ready for Phase 2 Drizzle schema.
- Update `.env.example` with all required/planned env vars (strictly placeholder values — zero real keys).

### Deliverable B — Server-Only CoinGecko Client (`packages/cg` / `@shear/cg`)
Implement a strictly server-side CoinGecko Analyst API client with clean separation between server exports (`@shear/cg`) and the client-safe attribution component (`@shear/cg/attribution` or `@shear/cg/ui`):

1. **Server-Only Enforcement:**
   - Guard against accidental browser usage (throw if `typeof window !== "undefined"` when instantiating the API client).
   - Read `CG_PRO_API_KEY` from server env (or explicit constructor config); authenticate with `x-cg-pro-api-key` against `https://pro-api.coingecko.com/api/v3`.
2. **Cache Layer:**
   - Pluggable `CacheAdapter` interface with:
     - `UpstashRedisCache` (using `@upstash/redis` or Upstash REST when `UPSTASH_REDIS_REST_URL` & `UPSTASH_REDIS_REST_TOKEN` are set)
     - `MemoryCache` fallback for local development and unit tests.
   - Enforce blueprint TTLs:
     - Wallet balances: `60s`
     - Token info: `3600s` (1h)
     - Developer wallet PnL & trades: `3600s` (1h)
     - Top holders: `900s` (15m)
     - Megafilter stonk pools: `300s` (5m)
     - `liquidity_events`: **NO CACHE (cacheless)**
     - `/trades/range`: **NO CACHE** in Redis (persisted permanently in Postgres by Phase 5)
3. **Rate Limiter & Budget Guard:**
   - Token-bucket rate limiter respecting Analyst Plan **500 RPM** (configurable, with safe default headroom e.g. 450 RPM).
   - `getApiKeyUsage()` hitting `GET /key` + helper `checkCreditBudget(warnThresholdPct)` for 10-minute monitoring.
4. **Typed Endpoint Methods (Blueprint Section 4):**
   - `getWalletBalances(walletAddress: string)` → `GET /onchain/wallets/{address}/balances`
   - `getTokenInfo(tokenAddress: string)` → `GET /onchain/networks/solana/tokens/{addr}/info`
   - `getWalletPnl(walletAddress: string)` → `GET /onchain/wallets/{address}/pnl`
   - `getWalletTrades(walletAddress: string)` → `GET /onchain/networks/solana/wallets/{address}/trades`
   - `getTopHolders(tokenAddress: string, opts?: { includePnlDetails?: boolean })` → `GET /onchain/networks/solana/tokens/{addr}/top_holders` (default `include_pnl_details=true`)
   - `getLiquidityEvents(poolAddress: string, dex: string, opts?: { kind?: "add" | "remove"; volumeInUsdGreaterThan?: number; cursor?: string })` → `GET /onchain/networks/solana/pools/{pool}/liquidity_events`
     - **HARD GATE (`FL-001`):** MUST validate `dex === "pumpswap" || dex === "meteora-damm-v2"`. If any other DEX is passed, throw `UnsupportedDexError` **before** making any HTTP request.
   - `getStonkPools(opts?)` → `GET /onchain/pools/megafilter` with `networks=solana&quote_token_preset=rwa_stock&dexes=meteora-damm-v2,pumpswap`
     - **HARD CONSTRAINT (`FL-002`):** NEVER pass `checks=no_honeypot` for Solana.
   - `getPoolTradesRange(poolAddress: string, fromUnix: number, toUnix: number, opts?)` → `GET /onchain/networks/solana/pools/{pool}/trades/range`
     - Enforce `include_anomalous=false` and validate `(toUnix - fromUnix) <= 30 * 86400`.
   - `getApiKeyUsage()` → `GET /key`
5. **Attribution UI Primitive (`@shear/cg/attribution`):**
   - Export `<CgAttribution />` React component rendering visible `"Data by CoinGecko API"` attribution with a link to `https://www.coingecko.com/en/api` (clean, accessible, reusable across all screens).

### Deliverable C — Day 1 Latency Benchmark Spike (`scripts/spike-latency.ts`)
Implement `scripts/spike-latency.ts` (invoked via `npm run spike:latency`):
- Accepts target PumpSwap and Meteora DAMM v2 pool addresses via CLI flags or env vars (with sensible defaults or automatic discovery via `megafilter` / active pools if omitted).
- Subscribes to CoinGecko Analyst WebSocket **`OnchainTrade (G2)`** channel (capturing `txf`, `bn`, `ty`, `vo`, `toq` and local arrival timestamp `Date.now()`).
- Compares trade block timestamp (from CoinGecko payload / Solana RPC `getBlockTime` if `SOLANA_RPC_URL` is provided) against local WS arrival timestamp to measure end-to-end **WS latency**.
- Also executes a timed `getLiquidityEvents()` call on a PumpSwap and Meteora DAMM v2 pool to measure REST `liquidity_events` latency & visibility.
- Outputs a clean summary table (p50, p95, max latency in ms) and explicitly reports whether p95 WS latency is under the blueprint's **10-second threshold**.
- **If `CG_PRO_API_KEY` is present in your environment:** run `npm run spike:latency` for ~60 seconds and include the real benchmark numbers in your PR description, `MEMORY.md`, and handoff.
- **If `CG_PRO_API_KEY` is NOT present:** exit gracefully with a clear instructions message when run without a key, and verify the script's parsing/metrics logic with unit tests.

### Deliverable D — Unit Tests
Write thorough unit tests (using Vitest or Node's built-in test runner) covering:
- `UnsupportedDexError` thrown for non-`pumpswap`/non-`meteora-damm-v2` DEXes on `getLiquidityEvents` (zero HTTP requests made)
- `getStonkPools` query string explicitly omits `checks=no_honeypot`
- `getPoolTradesRange` rejects >30-day windows and enforces `include_anomalous=false`
- Cache hit/miss behavior and per-endpoint TTLs (and cacheless behavior for `liquidity_events`)
- Token-bucket rate limiter throttling behavior
- Server-only browser guard
- Latency spike stats calculator (p50 / p95 / max / 10s threshold verdict)

---

## 3. Verification Requirements
Before opening your PR, run and verify all of the following in `deyoungjohn/shear`:
1. `npm install`
2. `npm run typecheck`
3. `npm test`
4. `npm run build`
5. Confirm `git status` and `git diff` contain **zero secrets or `.env` files**.

---

## 4. PR & Lab Handoff Protocol
1. **In `deyoungjohn/shear`:**
   - Commit cleanly on `feat/phase-1-scaffold-cg-spike`.
   - Push the branch (`git push -u origin feat/phase-1-scaffold-cg-spike`).
   - Open a Pull Request targeting `main` with a clear summary, file tree, and exact verification command outputs.
   - **Do NOT merge the PR** (Orchestrator will review and merge).
2. **In `deyoungjohn/shear-lab` (`main`):**
   - Run `git pull --rebase origin main`.
   - Append your Phase 1 summary + PR URL + exported `@shear/cg` interfaces to `MEMORY.md`.
   - Log any bugs, tooling quirks, or wrong assumptions (and fixes) in `FRICTION_LOG.md`.
   - Create `handoffs/agent-1.md` detailing:
     - PR link & branch name
     - What was built & key design choices
     - Exact verification outputs (and live latency benchmark results if `CG_PRO_API_KEY` was available)
     - Notes/contracts for Agent 2 (Phase 2: `packages/db` + Wallet Risk Scanner)
   - Commit and push directly to `shear-lab` `main`.
