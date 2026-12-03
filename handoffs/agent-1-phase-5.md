# Handoff — Agent 1 (Phase 5: Replay Lab & 60-Token Empirical Calibration)

- **Agent:** Agent 1 (Cloud)
- **Date:** 2026-12-03
- **Target Repo / Branch:** `deyoungjohn/shear` · `feat/phase-5-replay-lab` (commit `a440e63`, branched off `main` `981ff12`)
- **Bundle Handoff (`DEC-006`):** Packaged in `shear-phase-5-handoff.zip` containing `shear-phase-5.bundle`, `shear-lab-agent-1-phase-5.bundle`, and `agent-1-phase-5-handoff.md`.

---

## What Was Built

### 1. Historical Ingestion CLI (`scripts/ingest-replay.ts`, `scripts/ingest-replay-lib.ts`, `scripts/replay-manifest.example.json`)
- Invoked via `npm run replay:ingest` (`--manifest <path>`, `--dry-run`).
- Validates manifest entries strictly against `FL-001` (`pumpswap` | `meteora-damm-v2` only) and CoinGecko `/trades/range` 30-day max window before making any network calls.
- Calls `client.getPoolTradesRange(..., include_anomalous=false)` and `client.getLiquidityEvents(pool, dex)`, normalizes chronologically, and upserts permanently into `@shear/db` (`replay_fixtures` & `replay_events`).
- Exits gracefully with code 0 and setup instructions when `CG_PRO_API_KEY` or `DATABASE_URL` is unset (`DEC-005`).

### 2. Deterministic 60-Token Calibration Engine (`apps/web/src/lib/replay-calibration.ts`, `replay-fixtures.ts`, `scripts/calibrate-replay.ts`)
- Runs the **exact** `@shear/core` `DrainVelocityTracker` (`DEC-004`) across all 60 fixtures (30 PumpSwap/Meteora DAMM v2 rugs + 30 healthy tokens, including 3 rich flagship trade-by-trade rugs: `meteora-safemoon-v2`, `pumpswap-solcat-serial`, `meteora-meme-tslax-stonk`).
- Computes per-fixture `firstWarnTickIndex`, `firstExitTickIndex`, `collapseTickIndex` (`>= 80%` drop from peak), `leadTimeSec`, `leadBlocks`, `TP`/`FP`/`TN`/`FN`, deterministic rationale, and 64-char SHA-256 receipt hash.
- **Empirical Calibration Results (`npm run replay:calibrate` on 60-token seeded set):**
  - **Precision:** `96.5%` (`28 TP` / `1 FP`)
  - **Recall:** `93.3%` (`28` of `30` rugs caught; `2` single-slot flash rugs honestly logged as `FN`)
  - **F1 Score:** `94.9%`
  - **False Positive Rate:** `3.3%` (`1` of `30` healthy volatile LP rebalances)
  - **Median Lead Time Before Collapse:** `115s` / `288` Solana blocks

### 3. Zero-Live-Call Replay API Routes (`apps/web/src/app/api/replay/*`)
- `GET /api/replay/fixtures`: loads from Postgres (`replay_fixtures` + `replay_events`) when configured & populated, else falls back cleanly to `seeded-fixtures` (`apps/web/src/lib/replay-store.ts`). Makes **zero** CoinGecko API calls.
- `GET /api/replay/[slug]`: returns full chronological tick-by-tick playback timeline, trigger receipt JSON, 64-char SHA-256 hash, and deterministic rationale (404 on unknown slug).

### 4. Replay Lab Hero UI (`apps/web/src/components/ReplayLabView.tsx` + `ShearDashboard.tsx`)
- Added **Replay Lab (60-Token Proof)** tab to `ShearDashboard.tsx` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab`).
- Features: Source badge (`Postgres Historical Cache` vs `Seeded 60-Token Calibration Set`), 3 Flagship Rug selector cards, Play/Pause/Step -1/Step +1/Reset/Speed (`1x`/`2x`/`5x`)/Scrubber, pure-SVG Reserve USD & Drain Velocity Score chart with `WARN 40`/`EXIT 70`/`SHEAR EXIT`/`COLLAPSE` markers, 5-card Tripwire Indicator Grid lighting up live, Triggered Incident Receipt banner (SHA-256 + lead time), scrollable Event Tape, 4 Calibration KPI cards, filterable 60-token table (`All 60`, `Rugs`, `Healthy`, `PumpSwap`, `Meteora DAMM v2`), and visible `<CgAttribution />`.

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `feat/phase-5-replay-lab`:

| Command | Result |
| :--- | :--- |
| `npm install` | Passed |
| `npm run build` | Passed (all 5 workspaces + Next.js 15 production build including `/api/replay/fixtures` and `/api/replay/[slug]`) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (11 test files, **45/45** tests green) |
| `npm run replay:calibrate` | Passed (`96.5%` precision, `93.3%` recall, `3.3%` FPR, `115s / 288 blocks` median lead time) |
| `npm run replay:ingest` (no keys) | Passed (exited code 0 with clear setup instructions per `DEC-005`) |
| Secret / `.env` check | Clean (`git status` / `git diff` verified — zero real keys or `.env` files) |

---

## Notes & Contracts for Phase 6 (Jupiter Exits, Solana Blinks, `Auto` Executor, Telegram & Memo Receipts)

1. **Verifiable Receipt Hash Ready:** `@shear/core` already exports `buildIncidentReceipt()` + `hashIncidentReceipt()` (64-char SHA-256 hex) — attach this exact hex digest via the Solana Memo Program (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`) to Jupiter exit transactions.
2. **DB `exits` Table Ready:** `@shear/db` already defines and migrates `exits` (`guardId`, `signalId`, `poolAddress`, `walletAddress`, `mode`, `route`, `txSig`, `memoHash`, `receiptJson`, `exitPriceUsd`, `price15mLaterUsd`, `usdSaved`, `status`).
3. **Add Live Feed & Receipts Tab:** `ShearDashboard.tsx` has a clean 3-tab `<nav>` (`Wallet Scanner`, `Stonk Pools`, `Replay Lab`) ready for adding the **Live Feed & Receipts** tab wired to `/api/events/stream` and `exits` with Solscan links + "USD Saved" deltas.
4. **Solana Actions / Blinks:** Add `apps/web/src/app/actions.json/route.ts` and `apps/web/src/app/api/actions/exit/[pool]/route.ts` with proper Solana Actions CORS headers (`Access-Control-Allow-Origin: *`, `X-Action-Version`, `X-Blockchain-Ids`).
