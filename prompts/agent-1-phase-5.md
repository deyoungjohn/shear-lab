# Agent 1 Prompt — Phase 5: Replay Lab & 60-Token Empirical Calibration (Demo Hero)

**Assigned Agent:** Agent 1 (Cloud Agent — continuing from Phase 4)  
**Phase:** Phase 5 (Days 8–9)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-5-replay-lab` (branched off latest `main` `981ff12`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (especially Rules 1–5 and `DEC-006`)
2. `ORCHESTRATOR.md` (`DEC-004` — Replay Lab MUST run the exact `@shear/core` `DrainVelocityTracker`)
3. `BUILD_PLAN.md` (Phase 5 specification & Phase 6 boundaries)
4. `MEMORY.md` & `FRICTION_LOG.md` (note `FL-001` DEX gate, `FL-007` root React 19 `overrides`)

---

## 1. Your Mission
Build **Phase 5 — Replay Lab (the Hackathon Demo Hero)** on branch `feat/phase-5-replay-lab` off `deyoungjohn/shear` `main`:
1. **Historical Ingestion CLI (`scripts/ingest-replay.ts` + `npm run replay:ingest`):**
   - Fetches historical `/trades/range` (`include_anomalous=false`, ≤30d window) + `liquidity_events` (hard-gated to `pumpswap` & `meteora-damm-v2`) via `@shear/cg` for a manifest of 30 historical rugs + 30 healthy pools, persisting permanently in Postgres (`replay_fixtures` & `replay_events` in `@shear/db`) so live demo playback requires **zero live CoinGecko API calls**.
2. **60-Token Empirical Calibration Runner (`apps/web/src/lib/replay-calibration.ts` + `scripts/calibrate-replay.ts`):**
   - Runs the **exact** `@shear/core` `DrainVelocityTracker` chronologically across all 60 fixtures (30 rugs + 30 healthy tokens) to compute genuine empirical **Precision, Recall, F1, False Positive Rate (FPR), and Median Lead Time before collapse** (in seconds & blocks).
   - Includes a realistic, deterministic 60-fixture fallback dataset (30 PumpSwap/Meteora DAMM v2 rugs + 30 healthy tokens, with 3 flagship trade-by-trade rugs) used automatically when Postgres has no ingested rows yet (clearly labeled `source: "seeded-fixtures"` vs `"postgres"`), so Replay Lab works immediately in zero-config demos and switches seamlessly to Postgres once `replay:ingest` runs.
3. **Replay Lab API Routes (`apps/web/src/app/api/replay/*`):**
   - `GET /api/replay/fixtures`: returns the 3 flagship rugs, summary calibration KPIs, and per-token results across all 60 fixtures.
   - `GET /api/replay/[slug]`: returns the full chronological tick-by-tick playback timeline (with exact `@shear/core` score, active tripwires, reserve USD, `OK`/`WARN`/`EXIT` transitions, deterministic rationale, and SHA-256 incident receipt hash at the trigger block).
4. **Replay Lab Hero UI (`apps/web/src/components/ReplayLabView.tsx` + tab in `ShearDashboard.tsx`):**
   - Add **Replay Lab** tab to `ShearDashboard.tsx` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab`).
   - Interactive trade-by-trade playback of the 3 flagship PumpSwap / Meteora DAMM v2 rugs: Play / Pause / Reset / Speed (`1x`, `2x`, `5x`) / Timeline Scrubber, pure-SVG Reserve & Drain Velocity chart with `WARN` / `EXIT` / `Collapse` markers, live Tripwire Status Board (`LP_REMOVE`, `DEV_SELL`, `SELLER_SURGE`, `WHALE_EXIT`, `SERIAL_RUGGER`) lighting up red, chronological event tape, and triggered Incident Receipt card (SHA-256 hash + lead time saved).
   - Full 60-token Empirical Calibration table (filterable by `All` / `Rugs (30)` / `Healthy (30)` / `PumpSwap` / `Meteora DAMM v2`) + visible `<CgAttribution />`.

Stay strictly within Phase 5 scope. Do NOT implement Phase 6 Jupiter swap routing, Solana Actions/Blinks, Telegram bots, or mainnet Memo submission yet.

---

## 2. Detailed Deliverables

### Deliverable A — Historical Ingestion CLI (`scripts/ingest-replay.ts`)
- Add root scripts to `package.json`:
  - `"replay:ingest": "tsx scripts/ingest-replay.ts"`
  - `"replay:calibrate": "tsx scripts/calibrate-replay.ts"`
- `scripts/ingest-replay.ts`:
  - Reads a JSON manifest (`--manifest <path>`, defaulting to `scripts/replay-manifest.example.json` containing sample PumpSwap & Meteora DAMM v2 entries) with fields `{ slug, label: "rug" | "healthy", poolAddress, tokenMint, tokenSymbol, dex, developerAddress?, totalSupply?, windowFromUnix, windowToUnix, isFeatured? }`.
  - For each entry:
    - Calls `client.getPoolTradesRange(poolAddress, windowFromUnix, windowToUnix)` (enforcing `include_anomalous=false` and `<= 30d`).
    - Calls `client.getLiquidityEvents(poolAddress, dex)` (strictly gated to `pumpswap` & `meteora-damm-v2` per `FL-001`).
    - Normalizes events into `replay_fixtures` + `replay_events` rows and upserts them permanently into Postgres via `@shear/db`.
  - Supports `--dry-run` (fetches & prints stats without DB writes) and exits gracefully with code 0 + setup instructions when `CG_PRO_API_KEY` or `DATABASE_URL` is unset (`DEC-005`).

### Deliverable B — Deterministic Calibration Engine & 60-Fixture Dataset (`apps/web/src/lib/replay-calibration.ts`, `apps/web/src/lib/replay-fixtures.ts`)
- **Pure Calibration Runner (`evaluateFixtureWithCore(fixture, events)` & `runCalibrationSuite(fixturesWithEvents)`):**
  - Instantiates a fresh `DrainVelocityTracker` from `@shear/core` (`DEC-004`).
  - Calls `tracker.setPoolContext(...)` and replays all events in ascending `timestampUnix` order (`ingestReserveUpdate`, `ingestTrade`, `ingestPoolStats`, `ingestLiquidityRemove`).
  - Records for each tick: `timestampUnix`, `blockNumber`, `reserveUsd`, `score`, `action`, `triggeredRules`, `instantExitOverride`, `primaryRule`, and event metadata.
  - Computes per-fixture outcome:
    - `firstWarnTick`, `firstExitTick`, `collapseTick` (first tick where reserve drops `>= 80%` from peak), `leadTimeSec`, `leadBlocks`, `peakScore`, `predictedRug` (`action === "EXIT"`), `classification` (`"TP" | "FP" | "TN" | "FN"`), `triggerReceiptHash` (via `buildIncidentReceipt` + `hashIncidentReceipt` from `@shear/core`), and `triggerRationale` (`buildDeterministicRationale`).
  - Computes aggregate 60-token metrics:
    - `totalFixtures`, `rugCount`, `healthyCount`, `tp`, `fp`, `tn`, `fn`, `precision`, `recall`, `f1`, `falsePositiveRate`, `medianLeadTimeSec`, `medianLeadBlocks`.
- **60-Fixture Fallback Dataset (`apps/web/src/lib/replay-fixtures.ts`):**
  - Deterministic, realistic 60-token dataset (**30 PumpSwap/Meteora DAMM v2 rugs + 30 healthy tokens**) including **3 flagship rugs** (`isFeatured: true`) with rich 20–30 event timelines:
    1. Flagship 1 (Meteora DAMM v2): Looks "safe" initially, then `DEV_SELL` + `LP_REMOVE` (≥30% instant EXIT override) fires minutes before an 85% liquidity collapse.
    2. Flagship 2 (PumpSwap): Serial-rugger dev wallet + whale exit + `DEV_SELL` + `SELLER_SURGE` triggers `EXIT` well ahead of pool drain.
    3. Flagship 3 (Meteora DAMM v2 Stonk Pool `MEME / TSLAx`): Dual-risk pool where `LP_REMOVE` + `SELLER_SURGE` trips `EXIT` before collapse.
  - Includes a realistic handful of challenging healthy volatile tokens (e.g., 1–2 false positives or near-WARN spikes) so the empirical precision/recall table looks authentic and honest rather than a synthetic 100%/0% fake.
- **`scripts/calibrate-replay.ts`:**
  - CLI runner that loads fixtures from Postgres (when `DATABASE_URL` is configured and populated) or the 60-fixture dataset, runs `runCalibrationSuite()`, and prints a clean Markdown confusion matrix + metrics summary.

### Deliverable C — Zero-Live-Call Replay API Routes (`apps/web/src/app/api/replay/*`)
- `GET /api/replay/fixtures`:
  - Loads from Postgres (`replayFixtures` + `replayEvents`) when configured & populated, else falls back cleanly to the 60-fixture dataset.
  - Returns `{ source: "postgres" | "seeded-fixtures", metrics, featuredSlugs, results }`.
  - Makes **ZERO** CoinGecko API calls.
- `GET /api/replay/[slug]`:
  - Returns the full tick-by-tick playback payload (`fixture`, `summary`, `ticks[]`, `triggerReceipt`, `triggerReceiptHash`, `triggerRationale`). Returns HTTP 404 for unknown slug.

### Deliverable D — Replay Lab Hero UI (`apps/web/src/components/ReplayLabView.tsx` + `ShearDashboard.tsx`)
- Add **Replay Lab** tab to `ShearDashboard.tsx` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab`) — keep existing Wallet Scanner & Stonk Pools tabs intact.
- Inside `ReplayLabView.tsx`:
  - **Source Pill:** Clearly shows `"Postgres Historical Cache"` vs `"Seeded 60-Token Calibration Set"`.
  - **Flagship Rug Selector:** 3 clickable cards for the featured PumpSwap / Meteora DAMM v2 rugs.
  - **Trade-by-Trade Playback Deck:**
    - Controls: Play / Pause, Step Back / Step Forward, Reset, Speed (`1x`, `2x`, `5x`), and interactive range scrubber.
    - Pure-SVG dual-metric visualization: Pool Reserve USD curve + Drain Velocity Score (0–100) with dashed `WARN (40)` / `EXIT (70)` thresholds and vertical marker lines for `WARN`, `EXIT`, and `Collapse` blocks.
    - **Tripwire Indicator Grid:** 5 cards (`LP_REMOVE`, `DEV_SELL`, `SELLER_SURGE`, `WHALE_EXIT`, `SERIAL_RUGGER`) lighting up amber/red live as the scrubber advances.
    - **Triggered Incident Banner:** Appears the moment `EXIT` fires — displays lead time before collapse (e.g. `142s / 355 blocks before collapse`), deterministic rationale, and verifiable 64-char SHA-256 receipt hash.
    - **Live Event Tape:** Scrollable trade & LP-removal feed up to the current playback tick.
  - **60-Token Empirical Calibration Section:**
    - 4 KPI cards: **Precision**, **Recall**, **False Positive Rate**, **Median Lead Time Before Collapse**.
    - Filterable table (`All 60`, `Rugs (30)`, `Healthy (30)`, `PumpSwap`, `Meteora DAMM v2`) showing Symbol, DEX, Ground Truth, Peak Score, Triggered Action, Outcome (`TP`/`TN`/`FP`/`FN`), and Lead Time.
  - Visible `<CgAttribution />` from `@shear/cg/attribution`.

### Deliverable E — Unit & Integration Tests
Add tests covering:
- **`apps/web/test/phase5-replay.test.ts`:**
  - `runCalibrationSuite()` produces valid metrics across all 60 fixtures (30 rugs + 30 healthy), `recall >= 0.85`, `precision >= 0.85`, and all 3 featured rugs fire `EXIT` strictly before collapse with valid 64-char SHA-256 receipt hashes.
  - `GET /api/replay/fixtures` returns 200 with 60 results and makes zero `fetch` calls to CoinGecko.
  - `GET /api/replay/[slug]` returns 200 with chronological ticks for a featured slug and 404 for an unknown slug.
- **`scripts/test/replay-ingest.test.ts`:**
  - Manifest validation and normalization of CoinGecko `/trades/range` + `liquidity_events` payloads into `replay_events` rows (and DEX-gate verification).

---

## 3. Verification Requirements
Run and verify all of the following in `deyoungjohn/shear`:
1. `npm install`
2. `npm run build`
3. `npm run typecheck`
4. `npm run lint`
5. `npm test`
6. `npm run replay:calibrate` (confirm clean summary table output)
7. `npm run replay:ingest` (without keys — exits cleanly with setup instructions per `DEC-005`)
8. Confirm zero secrets or `.env` files in `git status` / `git diff`.

---

## 4. Cloud Agent Bundle Handoff Protocol (`DEC-006`)
1. **In `deyoungjohn/shear`:**
   - Commit cleanly on `feat/phase-5-replay-lab` (branched off `main` `981ff12`).
   - Export bundle: `git bundle create shear-phase-5.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main`:
     - Append Phase 5 summary, calibration metrics, & `/api/replay/*` contracts to `MEMORY.md`
     - Log any bugs, tooling quirks, or wrong assumptions in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-5.md` with verification outputs and Phase 6 execution/Blinks handoff notes
   - Export bundle: `git bundle create shear-lab-agent-1-phase-5.bundle origin/main..HEAD`
3. Package `shear-phase-5.bundle`, `shear-lab-agent-1-phase-5.bundle`, and `agent-1-phase-5-handoff.md` into `shear-phase-5-handoff.zip`.
