# Agent 1 Prompt — Phase 4: Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner

**Assigned Agent:** Agent 1 (Cloud Agent — continuing from Phase 3)  
**Phase:** Phase 4 (Days 6–7)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-4-risk-engine-stonks` (branched off latest `main` `73f991a`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (especially **Rule 4**, **Rule 5 — Deterministic Risk Engine**, and `DEC-006`)
2. `ORCHESTRATOR.md` (`DEC-004` — shared pure engine in `packages/core`)
3. `BUILD_PLAN.md` (Phase 4 specification & Phase 5 Replay Lab boundaries)
4. `MEMORY.md` & `FRICTION_LOG.md` (especially `FL-002` — omit `checks=no_honeypot` on Solana `megafilter`, and `FL-007` — keep React 19 `overrides` in root `package.json`)

---

## 1. Your Mission
Build **Phase 4** on branch `feat/phase-4-risk-engine-stonks` off `deyoungjohn/shear` `main`:
1. **`packages/core` (`@shear/core`) — Deterministic Drain Velocity Score Engine & Verifiable Receipt Builder:**
   - Pure, 100% deterministic, side-effect-free TypeScript scoring engine consumed identically by both `apps/worker` (live) and Phase 5 Replay Lab (historical 60-token calibration).
   - Implements time-decayed scoring (**3-minute half-life**) across all 5 blueprint tripwires/signals, `WARN` (`>= 40`) / `EXIT` (`>= 70` or Hard Tripwire A `>= 30%` instant override), and canonical JSON + SHA-256 incident receipt hashing (Blueprint Section 5).
2. **Advisory LLM Incident Rationale Writer (`packages/core/src/rationale.ts`):**
   - Produces a concise 1–2 sentence plain-English incident rationale grounded strictly in the deterministic evidence payload.
   - Uses OpenAI (`OPENAI_API_KEY`) or Gemini (`GEMINI_API_KEY`) via native `fetch`, with an instant deterministic template fallback when no key is set or on error/timeout.
   - **Rule 5 Hard Rule:** Must NEVER compute scores, modify tripwires, or alter `OK` / `WARN` / `EXIT`.
3. **Wire Engine into `apps/worker`:**
   - Connect `DrainVelocityEngine` to `apps/worker/src/index.ts` via `onNormalizedEvent` and `getPoolRiskScore` (so `ReactiveLiquidityPoller` wakes up automatically whenever `score >= 20`).
   - Emit normalized `risk_signal` events onto `EventBus` (delivered live over `/api/events/stream`) and persist `WARN`/`EXIT` signals to the `signals` table in `@shear/db` when `DATABASE_URL` is configured.
4. **`MEME / TSLAx` Stonk Pool Scanner (`apps/web`):**
   - Server-only `GET /api/stonks` powered by `@shear/cg`'s `client.getStonkPools()` (`networks=solana&quote_token_preset=rwa_stock&dexes=meteora-damm-v2,pumpswap`, strictly omitting `checks=no_honeypot` per `FL-002`), with a clearly labeled `source: "demo"` fallback when `CG_PRO_API_KEY` is unset.
   - Clean tab navigation in `apps/web` between **Connect & Scan** and **Stonk Pools**, highlighting dual token-rug + quote-asset (`TSLAx`, `NVDAx`, `AAPLx`, etc.) volatility risks, LP depth, DEX badge, **Configure Guard** integration, and visible `<CgAttribution />`.

Stay strictly within Phase 4 scope. Do NOT implement Phase 5 Replay Lab ingestion/playback or Phase 6 Jupiter/Blink swap execution.

---

## 2. Detailed Deliverables

### Deliverable A — Deterministic Drain Velocity Engine (`packages/core/src/*`)
Keep `packages/core` pure TypeScript with zero browser-incompatible or database dependencies (`DEC-004`). Use `node:crypto` (or subtle/pure SHA-256 helper) cleanly for receipt hashing.

1. **Signal Weights & Rules (`packages/core/src/engine.ts`):**
   - Half-life constant: `DECAY_HALF_LIFE_MS = 180_000` (3 minutes): `decayFactor(ageMs) = Math.pow(0.5, Math.max(0, ageMs) / 180_000)`.
   - All 5 blueprint signals:
     - **Hard Tripwire A — `LP_REMOVE` (weight `50`):**
       - Cumulative `liquidity_remove` USD volume in rolling 5-minute window divided by baseline `reserveUsd`.
       - Fires when `lpRemovedPct5m >= config.lpRemoveThresholdPct` (default `15%`).
       - **Instant `EXIT` override (`instantExitOverride = true`) when `lpRemovedPct5m >= 30%`** regardless of total score.
     - **Hard Tripwire B — `DEV_SELL` (weight `45`):**
       - `G2` sell (`side === "sell"`) where `txFromAddress` matches `developerAddress` (or a configured top-10 non-LP holder address) and cumulative sell quantity within rolling 2-minute window exceeds `1.5%` of token supply (`> 0.015`).
     - **Composite Tripwire C — `SELLER_SURGE` (weight `20`):**
       - `G5` 5-minute sell ratio `svo / (bvo + svo) > 0.85` (safe against `0/0`) **AND** `G1` reserve `r` drops `> 20%` across 3 consecutive reserve updates.
     - **Whale Exit — `WHALE_EXIT` (weight `15`):**
       - Top-10 holder with high unrealized PnL sells `> 25%` of their tracked position.
     - **Serial-Rugger Prior — `SERIAL_RUGGER` (weight `10`):**
       - Developer wallet prior profitable exits across `>= 3` dead/illiquid tokens (static prior weight while pool is monitored; does not time-decay to zero if active).
   - **Thresholds:**
     - `score >= 70` OR `instantExitOverride === true` → `action = "EXIT"`
     - Else if `score >= 40` → `action = "WARN"`
     - Else → `action = "OK"`
   - **API Surface:**
     - Export both pure stateless evaluation (`evaluatePoolRisk(snapshot, config, nowMs)`) AND a lightweight rolling `DrainVelocityTracker` class (`ingestReserveUpdate`, `ingestTrade`, `ingestPoolStats`, `ingestLiquidityRemove`, `setPoolContext`, `evaluate(poolAddress, nowMs)`, `getCurrentScore(poolAddress, nowMs)`) so both `apps/worker` and Phase 5 Replay Lab can feed events chronologically and read deterministic evaluations at every tick.
2. **Verifiable Incident Receipt & SHA-256 Hash (`packages/core/src/receipt.ts`):**
   - Implement `buildIncidentReceipt(...)` matching Blueprint Section 5 JSON structure:
     ```ts
     {
       event_id, pool, dex, rule, score,
       evidence: { lp_removed_usd_5m, reserve_drop_pct, trigger_tx, block_number, ... },
       action, route, exit_sig
     }
     ```
   - Implement `canonicalizeReceipt(receipt)` (recursive sorted-key JSON stringify) and `hashIncidentReceipt(receipt)` returning a deterministic 64-char lowercase SHA-256 hex digest (ready for Phase 6 Solana Memo anchoring).

### Deliverable B — Advisory LLM Incident Rationale Writer (`packages/core/src/rationale.ts`)
- Export `generateIncidentRationale(evaluation, options?)`:
  - Always generates a grounded deterministic 1–2 sentence template fallback (citing exact score, primary rule, LP removed USD/%, dev sell %, reserve drop %, block number).
  - If `OPENAI_API_KEY` or `GEMINI_API_KEY` is configured (and `useLlm !== false`), calls the LLM API via native `fetch` with a strict timeout (e.g., `4_000ms`), requesting a concise 1–2 sentence plain-English explanation grounded ONLY in the supplied evidence JSON; falls back seamlessly to the deterministic template on any network/timeout/parse failure.
  - Returns `{ rationale: string; source: "openai" | "gemini" | "template" }` — strictly advisory, never mutates the evaluation.

### Deliverable C — Worker Integration (`apps/worker`)
- Add `RiskSignalEvent` (`type: "risk_signal"`) to `ShearLiveEvent` in `apps/worker/src/event-bus.ts`.
- Wire `DrainVelocityTracker` into `apps/worker/src/index.ts`:
  - Feed `reserve_update`, `trade`, `pool_stats`, and `liquidity_remove` events into the tracker.
  - Supply `getPoolRiskScore: (pool) => tracker.getCurrentScore(pool)` to `ReactiveLiquidityPoller` so reactive polling wakes automatically at `score >= 20`.
  - When a pool evaluates to `WARN` or `EXIT` (with deduplication/cooldown so identical ticks don't spam the DB), generate an advisory rationale, publish `risk_signal` on `EventBus`, and insert into `@shear/db`'s `signals` table when Postgres is configured.

### Deliverable D — `MEME / TSLAx` Stonk Pool Scanner (`apps/web`)
- **`apps/web/src/lib/stonks.ts` & `GET /api/stonks`:**
  - Server-only route calling `client.getStonkPools()` (strictly omitting `checks=no_honeypot` per `FL-002`, cached 5m).
  - Normalizes pools (`poolAddress`, `pairName`, `baseSymbol`, `quoteSymbol`, `dex`, `reserveUsd`, `volume24hUsd`, `priceChange24hPct`, `dualRiskSummary`, `isSupportedDex`).
  - Returns clearly labeled `source: "demo"` realistic stonk-pool fixtures (e.g. `MEME / TSLAx`, `DOGEAI / NVDAx`, `PEPE2 / AAPLx`) when `?demo=1` or when `CG_PRO_API_KEY` is unset.
- **UI Tab (`apps/web/src/components/StonkPoolsView.tsx` + tab bar in `ShearDashboard.tsx`):**
  - Clean top-level tab switcher: **Wallet Scanner** | **Stonk Pools (`MEME / TSLAx`)**.
  - Displays dual-risk callout banner explaining memecoin rug risk + tokenized-stock quote volatility.
  - Per-pool cards with DEX badge, LP depth, 24h volume/change, dual-risk badge, and **Configure Guard** button opening `GuardSettingsDrawer` for supported DEXes (`pumpswap`, `meteora-damm-v2`).
  - Visible `<CgAttribution />` on the Stonk Pools view.

### Deliverable E — Comprehensive Unit & Integration Tests
Add `packages/core/test/**/*.test.ts` to `vitest.config.ts` and write thorough tests covering:
- **`packages/core/test/engine.test.ts`:**
  - 3-minute half-life decay math (at `0s`, `180s` = 50%, `360s` = 25%)
  - Each of the 5 tripwires independently (`LP_REMOVE`, `DEV_SELL`, `SELLER_SURGE`, `WHALE_EXIT`, `SERIAL_RUGGER`)
  - Hard Tripwire A `>= 30%` instant `EXIT` override even when score alone would be `< 70`
  - Boundary checks (`39.9` → `OK`, `40` → `WARN`, `69.9` → `WARN`, `70` → `EXIT`)
  - Zero-division safety (`bvo + svo === 0`, `reserveUsd === 0`)
  - Deterministic canonicalization & SHA-256 receipt hash reproducibility
  - `generateIncidentRationale` template fallback and mocked LLM call (confirming action/score are never altered)
- **`apps/worker/test/worker.test.ts`:**
  - Live event ingestion through `DrainVelocityTracker` waking `ReactiveLiquidityPoller` at `score >= 20` and emitting `risk_signal` on `WARN`/`EXIT`.
- **`apps/web/test/phase4-stonks.test.ts`:**
  - `/api/stonks` mocked live response + demo fallback + zero secret leakage.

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
1. **In `deyoungjohn/shear`:**
   - Commit cleanly on `feat/phase-4-risk-engine-stonks` (branched off `main` `73f991a`).
   - Export bundle: `git bundle create shear-phase-4.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main`:
     - Append Phase 4 summary & exported `@shear/core` / `/api/stonks` contracts to `MEMORY.md`
     - Log any bugs, tooling quirks, or wrong assumptions in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-4.md` with verification outputs and Phase 5 Replay Lab handoff notes
   - Export bundle: `git bundle create shear-lab-agent-1-phase-4.bundle origin/main..HEAD`
3. Package `shear-phase-4.bundle`, `shear-lab-agent-1-phase-4.bundle`, and `agent-1-phase-4-handoff.md` into `shear-phase-4-handoff.zip`.
