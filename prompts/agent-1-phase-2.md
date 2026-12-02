# Agent 1 Prompt — Phase 2: Database Schema (`@shear/db`) & Wallet Risk Scanner

**Assigned Agent:** Agent 1 (Cloud Agent — continuing from Phase 1)  
**Phase:** Phase 2 (Days 2–3)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-2-db-wallet-scanner` (branched off latest `main` `33996dc`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (note updated **Rule 1 & Rule 2** for the `DEC-006` git bundle handoff workflow!)
2. `ORCHESTRATOR.md` (including `DEC-006`)
3. `BUILD_PLAN.md` (Phase 2 specification & Phase 3+ boundaries)
4. `MEMORY.md` & `FRICTION_LOG.md`

---

## 1. Your Mission
Build **Phase 2** on branch `feat/phase-2-db-wallet-scanner` off `deyoungjohn/shear` `main`:
1. **`packages/db` (`@shear/db`):** Complete Drizzle ORM + Postgres schema covering all Shear entities (`guards`, `pool_profiles`, `signals`, `exits`, `replay_fixtures`, `replay_events`), DB client factory, and Drizzle Kit migration config.
2. **Wallet Risk Scan & Guard CRUD APIs (`apps/web/src/app/api/*`):**
   - `GET /api/scan?wallet=<address>` (and/or `POST /api/scan`) using server-only `@shear/cg` (`getWalletBalances`, `getTokenInfo`, `getWalletPnl`, `getTopHolders`) with graceful mock/demo fallback mode if `CG_PRO_API_KEY` is not set locally.
   - `GET /api/guards`, `POST /api/guards`, `PATCH /api/guards/[id]`, `DELETE /api/guards/[id]` backed by `@shear/db` (with an in-memory store fallback when `DATABASE_URL` is unset so the UI is immediately testable without Postgres).
3. **Connect & Scan + Guard Settings UI (`apps/web`):**
   - Solana wallet connection via `@solana/wallet-adapter` (Phantom, Solflare, Backpack) **plus** a paste-any-Solana-wallet input (so judges/users can scan any address without connecting a wallet).
   - **Risk Cards** per detected holding / pool showing: token symbol & USD value, DEX badge (`pumpswap` / `meteora-damm-v2` / other with support indicator), `developer_holding_percentage`, **Serial-Rugger badge** (from dev `/pnl` prior profitable exits), top-10 holder concentration, LP depth (`reserve_in_usd`), security flags (`gt_verified`, `is_honeypot`, `mint_authority`, `freeze_authority`), and **Stonk Pool** tag when applicable.
   - **Guard Settings** drawer/modal/panel per pool: mode (`Watch` / `Ask` / `Auto`), `slippage_bps` cap (default `150`, configurable), exit target (`USDC` or `SOL`), and LP-remove threshold % (default `15%`), persisted via `/api/guards`.
   - Visible `<CgAttribution />` from `@shear/cg/attribution` on every data screen (Rule 4).

Stay strictly within Phase 2 scope. Do not implement the Phase 3 WebSocket worker, Phase 4 Drain Velocity Engine scoring loop, Phase 5 Replay Lab ingestion, or Phase 6 Jupiter/Blink swap execution.

---

## 2. Detailed Deliverables

### Deliverable A — Drizzle ORM Schema & Client (`packages/db` / `@shear/db`)
Add `drizzle-orm`, `postgres` (or `@neondatabase/serverless` — pick `postgres` or `@neondatabase/serverless` compatible with Neon/Supabase Postgres), and `drizzle-kit` (devDependency) to `packages/db`:
- **Schema (`packages/db/src/schema.ts`):**
  1. `guards`:
     - `id` (uuid/text PK), `walletAddress` (text, indexed), `poolAddress` (text, indexed), `tokenMint` (text), `tokenSymbol` (text), `dex` (text — `"pumpswap" | "meteora-damm-v2"`), `mode` (text — `"watch" | "ask" | "auto"`, default `"ask"`), `slippageBps` (integer, default `150`), `exitTarget` (text — `"USDC" | "SOL"`, default `"USDC"`), `lpRemoveThresholdPct` (real/numeric, default `15`), `status` (text — `"active" | "paused" | "triggered"`, default `"active"`), `createdAt`, `updatedAt`.
     - Unique constraint on `(walletAddress, poolAddress)`.
  2. `pool_profiles`:
     - `poolAddress` (text PK), `tokenMint` (text, indexed), `dex` (text), `developerAddress` (text, nullable), `developerHoldingPct` (real, nullable), `isSerialRugger` (boolean, default `false`), `serialRugCount` (integer, default `0`), `top10ConcentrationPct` (real, nullable), `reserveUsd` (real, nullable), `gtVerified` (boolean, nullable), `isHoneypot` (boolean, nullable), `mintAuthority` (text, nullable), `freezeAuthority` (text, nullable), `isStonkPool` (boolean, default `false`), `updatedAt`.
  3. `signals`:
     - `id` (uuid/text PK), `guardId` (FK → `guards.id`, nullable), `poolAddress` (text, indexed), `dex` (text), `score` (real), `action` (text — `"OK" | "WARN" | "EXIT"`), `triggeredRules` (jsonb — array of rule names), `evidence` (jsonb), `rationale` (text, nullable), `blockNumber` (bigint/integer, nullable), `createdAt`.
  4. `exits`:
     - `id` (uuid/text PK), `guardId` (FK → `guards.id`, nullable), `signalId` (FK → `signals.id`, nullable), `poolAddress` (text, indexed), `walletAddress` (text, indexed), `mode` (text — `"ask" | "auto"`), `route` (text — e.g. `"JUPITER_TO_USDC"`), `txSig` (text, nullable), `memoHash` (text, nullable), `receiptJson` (jsonb), `exitPriceUsd` (real, nullable), `price15mLaterUsd` (real, nullable), `usdSaved` (real, nullable), `status` (text — `"pending" | "confirmed" | "failed"`), `createdAt`.
  5. `replay_fixtures`:
     - `id` (uuid/text PK), `slug` (text, unique), `label` (text — `"rug" | "healthy"`), `poolAddress` (text, indexed), `tokenMint` (text), `tokenSymbol` (text), `dex` (text), `developerAddress` (text, nullable), `windowFromUnix` (integer), `windowToUnix` (integer), `peakReserveUsd` (real, nullable), `minReserveUsd` (real, nullable), `isFeatured` (boolean, default `false`), `createdAt`.
  6. `replay_events`:
     - `id` (uuid/text PK), `fixtureId` (FK → `replay_fixtures.id`, indexed), `eventType` (text — `"trade" | "liquidity_remove" | "liquidity_add" | "pool_stats"`), `timestampUnix` (integer, indexed), `blockNumber` (integer, nullable), `payload` (jsonb).
- **Client & Exports (`packages/db/src/index.ts`):**
  - Export all table definitions, inferred select/insert types (`Guard`, `NewGuard`, `PoolProfile`, `Signal`, `ExitRecord`, `ReplayFixture`, `ReplayEvent`), `createDb(databaseUrl?)`, and `drizzle.config.ts` + generated initial SQL migration (`packages/db/drizzle/`).
- **In-Memory Guard Repository Fallback:**
  - Export a clean `GuardRepository` interface with `PostgresGuardRepository` and `MemoryGuardRepository` so `apps/web` API routes work seamlessly both with Postgres (`DATABASE_URL`) and in zero-config local/test runs.

### Deliverable B — Wallet Scan & Guard API Routes (`apps/web/src/app/api/*`)
1. **Wallet Risk Scanner Service (`apps/web/src/lib/scanner.ts`) + `GET /api/scan`:**
   - Validate Solana base58 wallet address (`32–44` base58 chars; return HTTP 400 on invalid address).
   - Server-only: instantiate `@shear/cg` client (NEVER expose `CG_PRO_API_KEY` to client).
   - Pipeline:
     1. Call `client.getWalletBalances(wallet)` (60s Redis cache).
     2. Skip zero-liquidity dust holdings.
     3. For each qualifying SPL token holding (cap concurrency safely, e.g., top 15 holdings by USD value to protect credit budget):
        - Fetch `client.getTokenInfo(tokenMint)` (1h cache) → extract `developer_address`, `developer_holding_percentage`, `gt_verified`, `is_honeypot`, `mint_authority`, `freeze_authority`.
        - If `developer_address` exists, fetch `client.getWalletPnl(developer_address)` (1h cache) → compute deterministic `isSerialRugger` & `serialRugCount` (profitable exits across ≥3 prior dead/illiquid tokens or documented heuristic from PnL payload).
        - Fetch `client.getTopHolders(tokenMint, { includePnlDetails: true })` (15m cache) → compute `top10ConcentrationPct` and flag high-unrealized-PnL whale holders.
     4. Return normalized `WalletScanResult` JSON (with `source: "live" | "demo"` indicator; if `CG_PRO_API_KEY` is unset and `?demo=1` is passed — or in demo mode — return realistic, clearly labeled fixture data for UI exploration without faking live data).
2. **Guards CRUD (`apps/web/src/app/api/guards/route.ts` & `apps/web/src/app/api/guards/[id]/route.ts`):**
   - `GET /api/guards?wallet=<address>`: list guards for wallet.
   - `POST /api/guards`: validate payload (`dex` must be `pumpswap` or `meteora-damm-v2`, `mode` in `watch|ask|auto`, `slippageBps` between `10` and `5000`, `exitTarget` in `USDC|SOL`, `lpRemoveThresholdPct` between `1` and `90`) and upsert guard.
   - `PATCH /api/guards/[id]`: update mode/slippage/target/threshold/status.
   - `DELETE /api/guards/[id]`: remove guard.

### Deliverable C — Connect & Scan + Guard Settings UI (`apps/web`)
- Add `@solana/wallet-adapter-base`, `@solana/wallet-adapter-react`, `@solana/wallet-adapter-react-ui`, `@solana/wallet-adapter-wallets`, and `@solana/web3.js` to `apps/web`.
- Wrap app in a client-side `SolanaWalletProvider` (Phantom, Solflare, Backpack; using `NEXT_PUBLIC_SOLANA_RPC_URL` with mainnet-beta default).
- Build a sharp, responsive dark-mode **Connect & Scan** dashboard (`apps/web/src/app/page.tsx` + modular components under `apps/web/src/components/`):
  - Header with Shear branding, **Connect Wallet** button, and **Paste Wallet Address** search bar + **"Try Demo Wallet"** quick button.
  - Summary metrics strip (Total Guarded Value, High-Risk Holdings, Active Guards, Supported Pools).
  - **Risk Card** grid per holding:
    - Token name/symbol, balance, USD value, LP depth (`reserve_in_usd`), DEX badge (`PumpSwap` / `Meteora DAMM v2` / unsupported indicator).
    - Security & risk pills: `Dev Holding %`, `Serial-Rugger` warning badge, `Top-10 Concentration %`, `Honeypot` / `Mint Auth` / `Freeze Auth` flags, `Stonk Pool` tag.
    - Action button: **Configure Guard** / **Edit Guard** (disabled with tooltip on unsupported DEXes for LP-event protection, or clearly marked WS-only).
  - **Guard Settings Drawer / Modal:**
    - Mode selector (`Watch` / `Ask` *(default)* / `Auto`) with concise custody explanations from Blueprint Section 6.
    - Max slippage (`slippage_bps`) input/presets (e.g., `50`, `150`, `300` bps).
    - Exit target (`USDC` or `SOL`).
    - LP-remove threshold % slider/input (default `15%`, noting instant EXIT override at `≥30%`).
    - Save / Pause / Remove guard wired to `/api/guards`.
  - Render `<CgAttribution />` (from `@shear/cg/attribution`) visibly in the dashboard footer/header.

### Deliverable D — Unit & Integration Tests
Add Vitest tests covering:
- `packages/db`: schema export integrity, `MemoryGuardRepository` CRUD + upsert uniqueness, input validation.
- `apps/web` scanner & guards API logic:
  - Base58 wallet address validation
  - Wallet scan aggregation & risk calculation (mocked `@shear/cg` client — zero real network calls): dust filtering, serial-rugger detection, top-10 concentration calculation, `CG_PRO_API_KEY` never leaked in response
  - `/api/guards` validation (rejects unsupported DEX, out-of-range slippage, invalid mode; succeeds on valid `pumpswap` & `meteora-damm-v2` guards).

---

## 3. Verification Requirements
Run and verify all of the following in `deyoungjohn/shear`:
1. `npm install`
2. `npm run build`
3. `npm run typecheck`
4. `npm run lint`
5. `npm test`
6. Confirm zero secrets or `.env` files in `git status` / `git diff`.

---

## 4. Cloud Agent Bundle Handoff Protocol (`DEC-006`)
Because cloud agents cannot push directly to GitHub:
1. **In `deyoungjohn/shear`:**
   - Ensure all work is cleanly committed on `feat/phase-2-db-wallet-scanner` (branched off `main` `33996dc`).
   - Export bundle: `git bundle create shear-phase-2.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main` (off `origin/main` `deb0c21`):
     - Append Phase 2 summary & exported `@shear/db` + API contracts to `MEMORY.md`
     - Log any bugs, tooling quirks, or wrong assumptions in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-2.md` with verification outputs and Phase 3 handoff notes
   - Export bundle: `git bundle create shear-lab-agent-1-phase-2.bundle origin/main..HEAD`
3. Package `shear-phase-2.bundle`, `shear-lab-agent-1-phase-2.bundle`, and `agent-1-phase-2-handoff.md` into `shear-phase-2-handoff.zip` for the user to upload to the Orchestrator.
