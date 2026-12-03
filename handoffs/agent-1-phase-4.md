# Handoff — Agent 1 (Phase 4: Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner)

- **Agent:** Agent 1 (Cloud)
- **Date:** 2026-12-03
- **Target Repo / Branch:** `deyoungjohn/shear` · `feat/phase-4-risk-engine-stonks` (commit `5e7bee0`, branched off `main` `73f991a`)
- **Bundle Handoff (`DEC-006`):** Packaged in `shear-phase-4-handoff.zip` containing `shear-phase-4.bundle`, `shear-lab-agent-1-phase-4.bundle`, and `agent-1-phase-4-handoff.md`.

---

## What Was Built

### 1. Pure Deterministic Drain Velocity Engine (`packages/core/src/engine.ts`)
- 100% pure, side-effect-free TypeScript (`DEC-004`, zero DB or browser dependencies) shared identically by `apps/worker` and Phase 5 Replay Lab.
- **3-minute half-life time decay:** `DECAY_HALF_LIFE_MS = 180_000`, `decayFactor(ageMs) = 0.5^(ageMs / 180_000)`.
- **All 5 blueprint signals:**
  - `LP_REMOVE` (weight `50`): rolling 5m cumulative LP removed USD / baseline reserve USD `>= config.lpRemoveThresholdPct` (default `15%`), with **instant `EXIT` override at `>= 30%`** regardless of decayed score.
  - `DEV_SELL` (weight `45`): rolling 2m sell by `developerAddress` or top-10 non-LP holder `> 1.5%` of supply.
  - `SELLER_SURGE` (weight `20`): `G5` 5m `svo / (bvo + svo) > 0.85` (zero-division safe) AND `G1` reserve drop `> 20%` across 3 consecutive reserve updates.
  - `WHALE_EXIT` (weight `15`): tracked high-PnL top-10 whale sells `> 25%` of position.
  - `SERIAL_RUGGER` (weight `10`): static prior when developer `/pnl` shows `>= 3` prior profitable dead/illiquid exits (does not time-decay).
- **Action Thresholds:** `score >= 70 || instantExitOverride` → `EXIT`; `score >= 40` → `WARN`; else `OK`.
- Exports both stateless `evaluatePoolRisk(snapshot, config?, nowMs?)` and chronological `DrainVelocityTracker` (`setPoolContext`, `ingestReserveUpdate`, `ingestTrade`, `ingestPoolStats`, `ingestLiquidityRemove`, `evaluate`, `getCurrentScore`).

### 2. Verifiable Incident Receipt & SHA-256 Hash (`packages/core/src/receipt.ts`)
- `buildIncidentReceipt(evaluation, opts?)` matching Blueprint Section 5 JSON payload.
- `canonicalizeReceipt(receipt)` (recursive sorted-key JSON) + `hashIncidentReceipt(receipt)` returning a deterministic 64-char lowercase SHA-256 hex digest ready for Phase 6 Solana Memo anchoring.

### 3. Advisory LLM Incident Rationale Writer (`packages/core/src/rationale.ts`)
- `generateIncidentRationale(evaluation, options?)` calls OpenAI (`OPENAI_API_KEY`) or Gemini (`GEMINI_API_KEY`) via native `fetch` with a 4s timeout, falling back seamlessly to `buildDeterministicRationale(evaluation)` when no key is configured or on any failure.
- Strictly read-only on `evaluation` (Rule 5: never computes scores or alters `OK` / `WARN` / `EXIT`).

### 4. Worker Risk Pipeline Integration (`apps/worker`)
- Added `RiskSignalEvent` (`type: "risk_signal"`) to `ShearLiveEvent` in `apps/worker/src/event-bus.ts`.
- Created `WorkerRiskPipeline` (`apps/worker/src/risk-pipeline.ts`) and wired it into `apps/worker/src/index.ts`:
  - Feeds `reserve_update`, `trade`, `pool_stats`, and `liquidity_remove` into `DrainVelocityTracker`.
  - Feeds `getPoolRiskScore` into `ReactiveLiquidityPoller` so reactive `liquidity_events` polling wakes automatically at `score >= 20`.
  - Emits `risk_signal` on `WARN`/`EXIT` (with per-pool cooldown and immediate `WARN → EXIT` escalation) and persists to `@shear/db`'s `signals` table when `DATABASE_URL` is configured.

### 5. `MEME / TSLAx` Stonk Pool Scanner (`apps/web`)
- Server-only `GET /api/stonks` (`apps/web/src/lib/stonks.ts`, `route.ts`) calling `@shear/cg`'s `client.getStonkPools()` (strictly omitting `checks=no_honeypot` per `FL-002`), with clearly labeled `source: "demo"` fixtures when `CG_PRO_API_KEY` is unset.
- Added **Wallet Scanner | Stonk Pools (`MEME / TSLAx`)** tab switcher to `ShearDashboard.tsx` and built `StonkPoolsView.tsx` with dual-risk callout banner, LP depth, 24h volume/change, **Configure Guard** button opening `GuardSettingsDrawer`, and visible `<CgAttribution />`.

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `feat/phase-4-risk-engine-stonks`:

| Command | Result |
| :--- | :--- |
| `npm install` | Passed |
| `npm run build` | Passed (all 5 workspaces + Next.js 15 production build including `/api/stonks`) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (9 test files, **40/40** tests green: `@shear/cg` 9, `@shear/core` 8, `@shear/db` 3, `@shear/worker` 6, `@shear/web` 9, `scripts` 5) |
| Secret / `.env` check | Clean (`git status` / `git diff` verified — zero real keys or `.env` files) |

---

## Notes & Contracts for Phase 5 (Replay Lab & 60-Token Empirical Calibration)

1. **Exact Same Engine for Replay Lab (`DEC-004`):** Import `DrainVelocityTracker` directly from `@shear/core` in the Phase 5 calibration runner and Replay Lab playback API/UI:
   - Call `tracker.setPoolContext(pool, { dex, developerAddress, totalSupply, isSerialRugger, serialRugCount })` from each `replay_fixtures` row.
   - Replay `replay_events` in ascending `timestampUnix` order into `ingestReserveUpdate`, `ingestTrade`, `ingestPoolStats`, and `ingestLiquidityRemove`, calling `tracker.evaluate(pool, event.timestampUnix * 1000)` at each tick to record the exact `WARN` and `EXIT` trigger blocks vs. collapse block.
2. **Database Tables Ready:** `replayFixtures` and `replayEvents` are already defined and migrated in `@shear/db` (`packages/db/drizzle/0000_slow_micromacro.sql`).
3. **CoinGecko Historical Endpoints Ready:** `@shear/cg` already exports `client.getPoolTradesRange(pool, fromUnix, toUnix)` (enforcing `≤30d` window and `include_anomalous=false`) and `client.getLiquidityEvents(pool, dex)` (hard-gated to `pumpswap` & `meteora-damm-v2`).
4. **Add Replay Lab Tab:** `ShearDashboard.tsx` now has a clean top-level `<nav>` tab switcher (`Wallet Scanner`, `Stonk Pools`) ready for adding the **Replay Lab** tab in Phase 5.
