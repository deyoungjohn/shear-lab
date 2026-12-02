# Handoff — Agent 1 (Phase 2: `@shear/db` Drizzle Schema & Wallet Risk Scanner)

- **Agent:** Agent 1 (Cloud)
- **Date:** 2026-12-02
- **Target Repo / Branch:** `deyoungjohn/shear` · `feat/phase-2-db-wallet-scanner` (commit `e65fbe6`, branched off `main` `33996dc`)
- **Bundle Handoff (`DEC-006`):** Packaged in `shear-phase-2-handoff.zip` containing `shear-phase-2.bundle`, `shear-lab-agent-1-phase-2.bundle`, and `agent-1-phase-2-handoff.md`.

---

## What Was Built

### 1. Drizzle ORM + Postgres Schema & Repositories (`packages/db` / `@shear/db`)
- **Schema (`packages/db/src/schema.ts`):** All 6 Shear tables with strict TypeScript types, indexes, and foreign keys:
  - `guards` (unique index on `(wallet_address, pool_address)`, indexed on `wallet_address` & `pool_address`, defaults: `mode="ask"`, `slippage_bps=150`, `exit_target="USDC"`, `lp_remove_threshold_pct=15`, `status="active"`)
  - `pool_profiles` (PK `pool_address`, indexed `token_mint`, dev address/holding %, serial-rugger flag/count, top-10 concentration, reserve USD, `gt_verified`, `is_honeypot`, `mint_authority`, `freeze_authority`, `is_stonk_pool`)
  - `signals` (FK -> `guards.id`, `score`, `action`, JSONB `triggered_rules` & `evidence`, `rationale`, `block_number`)
  - `exits` (FKs -> `guards.id`, `signals.id`, `mode`, `route`, `tx_sig`, `memo_hash`, JSONB `receipt_json`, `exit_price_usd`, `price_15m_later_usd`, `usd_saved`, `status`)
  - `replay_fixtures` (unique `slug`, `label`, `pool_address`, window timestamps, peak/min reserve, `is_featured`)
  - `replay_events` (FK -> `replay_fixtures.id` cascade delete, `event_type`, `timestamp_unix`, `block_number`, JSONB `payload`)
- **Initial Migration:** Generated via `drizzle-kit generate` at `packages/db/drizzle/0000_slow_micromacro.sql` (+ `drizzle.config.ts`).
- **Client & Guard Repository (`src/client.ts`, `src/guard-repository.ts`):**
  - `createDb(databaseUrl?)` using `postgres` + `drizzle-orm/postgres-js` (compatible with Neon & Supabase Postgres).
  - `GuardRepository` interface with `PostgresGuardRepository` (Drizzle `onConflictDoUpdate`) and `MemoryGuardRepository` fallback when `DATABASE_URL` is unset or placeholder.
  - Strict validators (`validateCreateGuardInput`, `validateUpdateGuardInput`, `GuardValidationError`): enforces `dex ∈ {"pumpswap", "meteora-damm-v2"}`, `mode ∈ {"watch", "ask", "auto"}`, `slippageBps ∈ [10, 5000]`, `exitTarget ∈ {"USDC", "SOL"}`, `lpRemoveThresholdPct ∈ [1, 90]`.

### 2. Wallet Risk Scanner & Guards API Routes (`apps/web`)
- **`apps/web/src/lib/validation.ts`:** Strict Solana base58 validator (`32–44` base58 chars).
- **`apps/web/src/lib/scanner.ts` + `GET/POST /api/scan`:**
  - Server-only `@shear/cg` pipeline: `getWalletBalances` → filters zero-liquidity dust → caps at top 15 holdings by USD value (concurrency 5) → enriches with `getTokenInfo`, `getWalletPnl` (serial-rugger detection across ≥3 prior dead/illiquid profitable exits), and `getTopHolders(mint, { includePnlDetails: true })` (top-10 concentration + high-PnL whale count) + Stonk Pool detection.
  - Returns clearly labeled `source: "demo"` fixture data when `?demo=1` is passed or `CG_PRO_API_KEY` is unset on the server (never fakes live data; never leaks `CG_PRO_API_KEY`).
- **`GET/POST /api/guards` & `PATCH/DELETE /api/guards/[id]`:** Backed by `@shear/db` (`createGuardRepositoryFromEnv()`).

### 3. Connect & Scan + Guard Settings UI (`apps/web/src/components/*`)
- **`SolanaWalletProvider.tsx`:** Client-side `@solana/wallet-adapter` provider supporting Phantom, Solflare, and Wallet Standard wallets (including Backpack), configured with `NEXT_PUBLIC_SOLANA_RPC_URL` (mainnet-beta default).
- **`ShearDashboard.tsx`:** Connect Wallet button (hydration-safe), Paste-Any-Wallet search bar, **"Try Demo Wallet"** quick button, summary metrics strip (Total Guarded Value, High-Risk Holdings, Active Guards, Supported Pools), and visible `<CgAttribution />` from `@shear/cg/attribution`.
- **`RiskCard.tsx`:** Per-holding card with token/balance/USD value, LP depth, DEX badge (`PumpSwap` / `Meteora DAMM v2` / unsupported indicator), `Dev Holding %`, `Serial Rugger` warning badge, `Top-10 Concentration %`, `Honeypot` / `Mint Auth` / `Freeze Auth` / `GT Verified` pills, `Stonk Pool` tag, and **Configure/Edit Guard** button (disabled with explanatory tooltip on unsupported DEXes).
- **`GuardSettingsDrawer.tsx`:** Mode selector (`Watch` / `Ask` default / `Auto`) with custody explanations from Blueprint Section 6, `USDC`/`SOL` exit target, `slippage_bps` presets + custom input, `lp_remove_threshold_pct` slider (noting ≥30% instant EXIT override), and Save / Pause / Resume / Remove wired to `/api/guards`.

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `feat/phase-2-db-wallet-scanner`:

| Command | Result |
| :--- | :--- |
| `npm install` | Passed (with root React 19 `overrides` resolving `FL-007`) |
| `npm run db:generate --workspace=@shear/db` | Passed (`drizzle/0000_slow_micromacro.sql` generated for all 6 tables) |
| `npm run build` | Passed (all 5 workspaces + Next.js 15 production build: `/`, `/api/scan`, `/api/guards`, `/api/guards/[id]`) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (4 test files, **23/23** tests green: `@shear/cg` 9, `@shear/db` 3, `@shear/web` 6, `scripts` 5) |
| Secret / `.env` check | Clean (`git status` / `git diff` verified — zero real keys or `.env` files) |

---

## Notes & Contracts for Phase 3 (`apps/worker` WS Manager & Reactive LP Poller)

1. **Reading Active Guards from Postgres:** Import `createDb`, `guards`, and `poolProfiles` directly from `@shear/db` in `apps/worker` (add `"@shear/db": "*"` to `apps/worker/package.json`) to dynamically sync active guarded pools (`status = "active"`).
2. **Writing Live Signals:** Insert deterministic trigger records into the `signals` table (`@shear/db`) using `guardId`, `poolAddress`, `dex`, `score`, `action`, `triggeredRules`, `evidence`, `rationale`, and `blockNumber`.
3. **WS Types Ready in `@shear/cg`:** `OnchainSimpleTokenPriceMessage` (`G1`), `OnchainTradeMessage` (`G2`), and `OnchainPoolStatsMessage` (`G5`) are already exported from `@shear/cg`, along with the cacheless, DEX-gated `client.getLiquidityEvents(pool, dex, opts)` and `client.checkCreditBudget()` for the 10-minute `/key` monitor.
4. **Keep Root `overrides`:** Do not remove `"overrides": { "react": "^19.0.0", "react-dom": "^19.0.0" }` from root `package.json` (`FL-007`).
