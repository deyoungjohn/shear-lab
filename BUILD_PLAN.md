# BUILD_PLAN.md — Shear Phased Build Plan

**Product:** Shear — *"It exits before the pool drains."*  
**Source:** [shear_product_blueprint.md](./shear_product_blueprint.md)  
**Window:** December 2 – December 15, 2026 (13 build days; submission due Dec 15, 23:59 UTC)  
**Public Code Repo:** `deyoungjohn/shear` (`main` — Orchestrator-only merges via PR)  
**Private Lab Repo:** `deyoungjohn/shear-lab` (`main` — docs, plans, prompts, handoffs, memory)

---

## Phase Overview

| Phase | Target Window | Owner | Branch (`shear`) | Core Deliverable |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 0** | Dec 2 (Day 1) | Orchestrator | `main` (init) | Repo setup, `main` default branch, governance, plan, Agent 1 prompt |
| **Phase 1** | Dec 2–3 (Day 1–2) | **Agent 1 (Cloud)** | `feat/phase-1-scaffold-cg-spike` | Monorepo scaffold, `packages/cg` server-only client, `<CgAttribution />`, Day 1 latency spike script |
| **Phase 2** | Dec 3–4 (Day 2–3) | **Agent 1 (Cloud)** | `feat/phase-2-db-wallet-scanner` | `packages/db` Drizzle schema, Wallet Scan API (`/balances`, Token Info, `/pnl`, `/top_holders`), Connect & Scan + Guard Settings UI |
| **Phase 3** | Dec 5–6 (Day 4–5) | **Agent 1 (Cloud)** | `feat/phase-3-ws-worker` | `apps/worker` long-running CoinGecko WS (`G1`, `G2 txf`, `G5`) + reactive `liquidity_events` poller + Redis pub/sub |
| **Phase 4** | Dec 7–8 (Day 6–7) | **Agent 1 (Cloud)** | `feat/phase-4-risk-engine-stonks` | `packages/core` Drain Velocity Engine + unit tests, LLM incident rationale writer, `MEME / TSLAx` Stonk Pool scanner |
| **Phase 5** | Dec 9–10 (Day 8–9) | **Agent 1 (Cloud)** | `feat/phase-5-replay-lab` | Replay Lab ingestion (30 real rugs + 30 healthy pools via `/trades/range` + `liquidity_events`), trade-by-trade playback UI, precision/recall table |
| **Phase 6** | Dec 11–12 (Day 10–11) | **Agent 1 (Cloud)** | `feat/phase-6-execution-blinks` | Jupiter Swap API, Solana Actions/Blinks `/api/actions/exit/[pool]`, policy-bounded `Auto` executor, Telegram alerts, Solana Memo receipts + "USD Saved" cron |
| **Phase 7** | Dec 13–15 (Day 12–14) | **Agent 1 (Cloud) + Orchestrator** | `chore/phase-7-qa-submission` | Live $2 mainnet burner QA, `gitleaks` audit, attribution audit, README + screenshots/GIFs, <=3-min demo video, Superteam Earn submission |

---

## Detailed Phase Breakdown

### Phase 0 — Workspace & Governance Setup (Dec 2)
- **Owner:** Orchestrator
- **Deliverables:**
  - `shear-lab`: `.gitignore`, `AGENTS.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `prompts/agent-1.md`.
  - `shear`: Clean initial commit on `main` (`.gitignore`, `.env.example`, `README.md` stub).
  - Default branch set to `main` on both repos; `master` deleted.
- **Exit Gate:** Both repos live on `main` on GitHub; Agent 1 prompt committed to `shear-lab` `main`.

---

### Phase 1 — Monorepo Scaffold, `packages/cg` & Day 1 Latency Spike (Dec 2–3)
- **Owner:** Agent 1 (Cloud)
- **Branch:** `feat/phase-1-scaffold-cg-spike`
- **Deliverables:**
  1. **Monorepo Scaffold (`shear`):**
     - Root `package.json` with npm workspaces (`apps/web`, `apps/worker`, `packages/cg`, `packages/core`, `packages/db`), root TypeScript config, shared lint/typecheck/test scripts.
     - Minimal bootable `apps/web` (Next.js 15 App Router + Tailwind CSS) and `apps/worker` (Node/TS entry stub) and `packages/core` / `packages/db` workspace shells.
     - Updated `.env.example` covering all planned env vars (no real secrets).
  2. **Server-Only CoinGecko Client (`packages/cg`):**
     - Strictly server-side REST client using `CG_PRO_API_KEY` (`x-cg-pro-api-key` header, `https://pro-api.coingecko.com/api/v3`).
     - Pluggable cache adapter (Upstash Redis when configured + in-memory fallback for local dev/tests) with endpoint-specific TTLs (60s balances, 1h token info & dev PnL, 15m top holders, 5m megafilter, no-cache for `liquidity_events`).
     - Token-bucket rate limiter respecting 500 RPM.
     - `/key` credit budget monitor helper (designed to run every 10 minutes).
     - Typed methods for every blueprint endpoint:
       - `getWalletBalances(address)`
       - `getTokenInfo(tokenAddress)`
       - `getWalletPnl(walletAddress)` & `getWalletTrades(walletAddress)`
       - `getTopHolders(tokenAddress, { includePnlDetails: true })`
       - `getLiquidityEvents(poolAddress, dex, opts)` — **HARD-GATED** to `pumpswap` and `meteora-damm-v2` (throws typed `UnsupportedDexError` for any other DEX before making an HTTP request).
       - `getStonkPools(opts)` — `/onchain/pools/megafilter` with `networks=solana&quote_token_preset=rwa_stock&dexes=meteora-damm-v2,pumpswap` (**explicitly omitting `checks=no_honeypot`**).
       - `getPoolTradesRange(poolAddress, from, to, opts)` — enforces max 30d window and `include_anomalous=false`.
       - `getApiKeyUsage()` — `/key`.
     - Shared `<CgAttribution />` React component for mandatory `"Data by CoinGecko API"` attribution.
     - Unit tests verifying DEX gating, `megafilter` param omission, cache TTLs, rate limiter, and server-only guard.
  3. **Day 1 Latency Benchmark Spike (`scripts/spike-latency.ts`):**
     - Connects to CoinGecko Analyst WebSocket (`OnchainTrade (G2)`) and polls `liquidity_events` for active PumpSwap & Meteora DAMM v2 pools.
     - Compares Solana block confirmation timestamp vs. WS `OnchainTrade (G2)` arrival timestamp and `liquidity_events` visibility latency.
     - Prints a structured JSON + Markdown summary (p50/p95/max latency, WS arrival delta, and go/no-go signal against the blueprint's 10-second threshold).
     - Executable via `npm run spike:latency` when `CG_PRO_API_KEY` is set.
- **Exit Gate:** `npm run typecheck`, `npm test`, `npm run build` all pass; PR opened on `shear`; Orchestrator runs `npm run spike:latency` (or reviews Agent 1's live run if key was provided) and finalizes track positioning (`DEC-005`).

---

### Phase 2 — Database Schema & Wallet Risk Scanner (Dec 3–4)
- **Owner:** Agent 1 (Cloud)
- **Branch:** `feat/phase-2-db-wallet-scanner`
- **Deliverables:**
  1. **`packages/db` (Drizzle ORM + Postgres):**
     - Tables: `guards` (wallet, pool, dex, mint, mode `watch|ask|auto`, slippage_bps, exit_target `USDC|SOL`, lp_remove_threshold_pct, status), `pool_profiles` (cached dev address, serial-rugger flag, top10 pct, is_stonk_pool), `signals` (score, tripwires, rationale, evidence JSON), `exits` (mode, route, tx_sig, memo_hash, exit_price_usd, price_15m_later_usd, usd_saved), `replay_fixtures` & `replay_events`.
     - Migration scripts & DB client helper.
  2. **Wallet Scan API (`apps/web/src/app/api/scan/route.ts`):**
     - Accepts Solana wallet address → fetches `/balances`, filters/enriches PumpSwap & Meteora DAMM v2 pools with Token Info (`developer_address`, `developer_holding_percentage`, `gt_verified`, `is_honeypot`, `mint_authority`, `freeze_authority`), Serial-Rugger `/pnl`, and `/top_holders?include_pnl_details=true`.
     - Guard CRUD API (`/api/guards`).
  3. **Frontend Core Screens (`apps/web`):**
     - `@solana/wallet-adapter` provider (Phantom, Solflare, Backpack) + paste-any-wallet mode.
     - **Connect & Scan** screen with per-holding Risk Cards (dev holding %, serial-rugger badge, top-10 concentration, LP depth, stonk-pool tag) + `<CgAttribution />`.
     - **Guard Settings** drawer/page (`Watch` / `Ask` / `Auto`, `slippage_bps`, exit target `USDC`/`SOL`).
- **Exit Gate:** End-to-end wallet scan works against mocked & live endpoints; Drizzle migrations validate; PR reviewed & merged by Orchestrator.

---

### Phase 3 — Long-Running CoinGecko WS Worker & Reactive LP Poller (Dec 5–6)
- **Owner:** Agent 1 (Cloud)
- **Branch:** `feat/phase-3-ws-worker`
- **Deliverables:**
  1. **`apps/worker` CoinGecko WS Manager:**
     - Maintains persistent WS connections for guarded pools: `G1` (`OnchainSimpleTokenPrice`: `r`, `tr`), `G2` (`OnchainTrade`: `txf`, `bn`, `ty`, `vo`, `toq`), `G5` (`OnchainPoolStats`: `m5`/`h1` `sl`, `svo`, `bvo`).
     - Enforces Analyst plan caps (≤10 concurrent WS, ≤100 subscriptions/channel), heartbeat ping/pong, and jittered exponential backoff reconnect.
     - Dynamic subscription sync when guards are added/removed in Postgres/Redis.
  2. **Reactive Cacheless `liquidity_events` Poller:**
     - Strictly gated to `pumpswap` and `meteora-damm-v2`.
     - Triggered ONLY when `G1` reserve `r` drops >5% or current Drain Velocity Score ≥20.
     - Uses `kind=remove`, `volume_in_usd_greater_than`, and cursor pagination to avoid double-counting.
  3. **Live Event Bus & Health Endpoint:**
     - Publishes normalized live ticks/alerts to Upstash Redis pub/sub for SSE/WebSocket consumption by `apps/web`.
     - 10-minute `/key` credit monitor loop + Fly.io/Railway `Dockerfile` & healthcheck.
- **Exit Gate:** Worker stays connected, reconnects cleanly on simulated drop, enforces DEX gate & subscription limits, streams events to Redis; PR reviewed & merged.

---

### Phase 4 — Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner (Dec 7–8)
- **Owner:** Agent 1 (Cloud)
- **Branch:** `feat/phase-4-risk-engine-stonks`
- **Deliverables:**
  1. **`packages/core` Drain Velocity Score Engine:**
     - Pure, time-decayed (3-minute half-life) deterministic scoring:
       - Hard Tripwire A (`LP_REMOVE`, weight 50): cumulative `kind=remove` > user threshold (default 15% of `reserve_in_usd` in 5m); **instant `EXIT` override if ≥30%**.
       - Hard Tripwire B (`DEV_SELL`, weight 45): `G2` sell where `txf == developer_address` (or top-10 non-LP holder) dumps >1.5% of supply in 2m.
       - Composite Tripwire C (`SELLER_SURGE`, weight 20): `G5` 5m `svo / (bvo + svo) > 0.85` AND `G1` `r` drops >20% across 3 consecutive updates.
       - `WHALE_EXIT` (weight 15): top-10 holder with high unrealized PnL sells >25% of position.
       - `SERIAL_RUGGER` (weight 10): developer `/pnl` shows profitable exits across ≥3 prior dead/illiquid tokens.
     - Action thresholds: `score >= 40` → `WARN`; `score >= 70` (or Hard Tripwire A ≥30%) → `EXIT`.
     - Verifiable Incident Receipt builder + SHA-256 hash utility.
     - Comprehensive unit test suite (decay math, overrides, boundary conditions, zero-division safety).
  2. **LLM Incident Rationale Writer:**
     - Generates a concise 1–2 sentence grounded rationale from the deterministic evidence payload (with deterministic template fallback if LLM is unavailable/slow). Never alters score or action.
  3. **Stonk Pool (`MEME / TSLAx`) Scanner:**
     - API route + UI tab powered by `getStonkPools()` (`megafilter`, no `checks=no_honeypot`) highlighting dual token-rug + quote-asset volatility risks + `<CgAttribution />`.
- **Exit Gate:** 100% deterministic unit test pass rate; worker wired to `packages/core` engine; Stonk Pool tab live; PR reviewed & merged.

---

### Phase 5 — Replay Lab & 60-Token Empirical Calibration (Dec 9–10)
- **Owner:** Agent 1 (Cloud)
- **Branch:** `feat/phase-5-replay-lab`
- **Deliverables:**
  1. **Historical Ingestion Script (`scripts/ingest-replay.ts`):**
     - Fetches `/trades/range` (`include_anomalous=false`, ≤30d window) + `liquidity_events` for **30 real historical PumpSwap/Meteora DAMM v2 rugs** and **30 healthy tokens**, persisting permanently in Postgres (`replay_fixtures`, `replay_events`).
  2. **Batch Calibration Runner:**
     - Runs the exact `packages/core` Drain Velocity Engine across all 60 stored fixtures to compute empirical Precision, Recall, False Positive Rate, and median lead time before pool collapse.
  3. **Replay Lab UI (Demo Hero):**
     - Interactive trade-by-trade playback of 3 flagship historical rugs (play/pause/scrub, live reserve chart, `DEV_SELL` / `LP_REMOVE` tripwires lighting up red, exact `EXIT` trigger block vs. collapse block).
     - Published 60-token calibration table + `<CgAttribution />`.
- **Exit Gate:** Replay Lab loads from Postgres with zero live CoinGecko calls during demo playback; calibration table backed by real computed metrics; PR reviewed & merged.

---

### Phase 6 — Jupiter Exits, Solana Blinks (`Ask`), `Auto` Executor, Telegram & Memo Receipts (Dec 11–12)
- **Owner:** Agent 1 (Cloud)
- **Branch:** `feat/phase-6-execution-blinks`
- **Deliverables:**
  1. **Jupiter Swap API Integration:**
     - Quote + swap transaction builder into `USDC` or `SOL`, enforcing user `slippage_bps` cap with fail-safe partial tranche fallback.
     - Attaches Solana Memo instruction containing SHA-256 hash of the verifiable incident receipt JSON.
  2. **Solana Actions / Blinks (`Ask` Mode):**
     - `GET/POST /api/actions/exit/[pool]` + `actions.json` CORS/headers compliant with Solana Actions spec.
     - Pre-builds the exact Jupiter exit + Memo transaction for 1-tap Phantom/Solflare signing.
  3. **Policy-Bounded `Auto` Executor:**
     - Scoped SPL Token `Approve` delegation (or Privy/Turnkey policy wallet) restricted strictly to swapping guarded mints → USDC/SOL back to owner address.
  4. **Telegram Alerts & Live Feed / Receipts UI:**
     - Telegram bot notifications for `WARN` and `EXIT` (with 1-tap Blink URL).
     - 15-minute post-exit price-check cron computing verifiable **"USD Saved"** delta.
     - **Live Feed & Receipts** screen with real-time trigger tape + Solscan links for mainnet Memo receipts + `<CgAttribution />`.
- **Exit Gate:** Blink endpoint passes Solana Actions validation; Jupiter swap + Memo receipt builds cleanly; Telegram & Receipts UI verified; PR reviewed & merged.

---

### Phase 7 — Mainnet QA, Security Audit, Docs & Submission (Dec 13–15)
- **Owner:** Orchestrator + QA
- **Deliverables:**
  1. **Live $2–$5 Mainnet Burner Wallet QA:** Execute a real BONK/WIF exit via Blink (and Auto) with a low demo threshold; verify Solscan transaction + Memo SHA-256 receipt.
  2. **Security & Compliance Audit:**
     - Run `gitleaks` across full `shear` git history (zero leaks).
     - Verify `"Data by CoinGecko API"` attribution on every data screen.
     - Verify deployed live URLs (`apps/web` + `apps/worker`).
  3. **README & Media:**
     - Finalize `shear/README.md` with one-command setup, **"How CoinGecko API is used"**, **"How Solana is used"**, architecture diagram, and 2–4 screenshots/GIFs.
  4. **Demo Video & Submission:**
     - Record <=3-minute demo video following the 4-beat storyboard in the blueprint.
     - Submit to Superteam Earn (single chosen track) before **Dec 15, 2026, 23:59 UTC**.
