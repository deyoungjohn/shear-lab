# Agent 1 Prompt — Phase 6: Jupiter Exits, Solana Blinks (`Ask`), `Auto` Executor, Telegram & Memo Receipts

**Assigned Agent:** Agent 1 (Cloud Agent — continuing from Phase 5)  
**Phase:** Phase 6 (Days 10–11)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-6-execution-blinks` (branched off latest `main` `5cbb8dc`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (especially Rules 1–5 and `DEC-006`)
2. `ORCHESTRATOR.md` (including `DEC-007` — finalized track **`AI Agents`**)
3. `BUILD_PLAN.md` (Phase 6 specification & Phase 7 QA boundaries)
4. `MEMORY.md` & `FRICTION_LOG.md` (especially **`FL-011`** — CoinGecko WS stale last-trade snapshot filter!)

---

## 1. Your Mission
Build **Phase 6 — Execution, Solana Blinks, Verifiable Mainnet Memo Receipts & Live Feed UI** on branch `feat/phase-6-execution-blinks` off `deyoungjohn/shear` `main`:
1. **Jupiter Swap API + Solana Memo Program Receipt Anchoring (`apps/web/src/lib/jupiter.ts` & `packages/core/src/memo.ts`):**
   - Quote + swap transaction builder into `USDC` (`EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v`) or `SOL` (`So11111111111111111111111111111111111111112`), strictly enforcing user `slippage_bps` cap with **fail-safe partial tranche fallback** (e.g., 50% / 25% tranche quote if 100% fails price-impact/slippage cap).
   - Attaches a **Solana Memo Program** (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`) instruction containing `shear:v1:<64-char-sha256-receipt-hash>` (computed via `@shear/core`'s `buildIncidentReceipt` + `hashIncidentReceipt`) to the exit transaction so every exit is **Solscan-verifiable on Solana mainnet** with zero custom Anchor deployment!
2. **Solana Actions / Blinks (`Ask` Mode — 100% Non-Custodial):**
   - `GET/OPTIONS /actions.json` (`apps/web/src/app/actions.json/route.ts`) mapping `/api/actions/exit/*`.
   - `GET/POST/OPTIONS /api/actions/exit/[pool]` (`apps/web/src/app/api/actions/exit/[pool]/route.ts`) compliant with the **Solana Actions / Blinks specification** (proper CORS headers `Access-Control-Allow-Origin: *`, `X-Action-Version: 2.1.3`, `X-Blockchain-Ids: solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp`).
   - `GET` returns rich Action metadata (icon, title `"Shear Emergency Exit"`, description citing pool/score/slippage cap, 1-tap buttons for `"Exit 100% → USDC"`, `"Exit 100% → SOL"`, `"Exit 50% Tranche → USDC"`).
   - `POST` accepts `{ account: "<userPubkey>" }`, builds the exact Jupiter swap + Solana Memo receipt transaction (base64 serialized) ready for 1-tap Phantom/Solflare signing, and logs a `pending` exit record in `@shear/db` (`exits`).
3. **Policy-Bounded `Auto` Executor (`apps/worker/src/auto-executor.ts`):**
   - Implements a **strictly policy-bounded** `Auto` exit engine enforcing:
     - Guard must have `mode === "auto"` and `status === "active"`.
     - Destination mint MUST be strictly `USDC` or `SOL` (hard allowlist — never arbitrary mints).
     - Destination token account MUST belong to the guard's owner `walletAddress` (never transfers to any third party).
     - Enforces `slippageBps` cap (with partial tranche fallback) and attaches the SHA-256 Solana Memo receipt.
   - Supports **scoped SPL Token `Approve` delegation** (signing with a dedicated delegate keypair loaded ONLY from server env `AUTO_DELEGATE_PRIVATE_KEY` — NEVER committed) with clean **dry-run / simulation mode** when `AUTO_DELEGATE_PRIVATE_KEY` is unset so it is 100% testable and safe by default.
4. **Telegram Alerts + 15-Minute "USD Saved" Receipt Cron (`apps/worker/src/telegram.ts`, `apps/worker/src/usd-saved-cron.ts`):**
   - Telegram Bot API sender (`TELEGRAM_BOT_TOKEN` + `TELEGRAM_CHAT_ID`) delivering formatted `WARN` and `EXIT` incident cards with deterministic rationale, score, primary rule, and a 1-tap **Solana Blink** link (`https://dial.to/?action=solana-action:...` / `${NEXT_PUBLIC_APP_URL}/api/actions/exit/${pool}`). Gracefully no-ops in dry-run when unset.
   - 15-minute post-exit price-check job (`UsdSavedUpdater`): queries `@shear/cg` token price 15 minutes after confirmed exits, computes `usdSaved = (exitPriceUsd - price15mLaterUsd) * exitedQty`, and updates `exits` in `@shear/db`.
5. **Live Feed & Receipts UI Tab (`apps/web/src/components/LiveFeedReceiptsView.tsx` + `GET /api/exits`):**
   - Add **Live Feed & Receipts** tab to `ShearDashboard.tsx` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab` | `Live Feed & Receipts`).
   - Live trigger tape connected to `/api/events/stream` SSE (plus clean demo/idle state when worker isn't streaming live).
   - **Receipts Leaderboard** backed by `GET /api/exits` (reading from `@shear/db` `exits` with realistic clearly-labeled demo receipts fallback when Postgres has no exits yet): displays pool, DEX, mode (`Ask` Blink / `Auto`), route, 64-char SHA-256 Memo hash, clickable **Solscan** link (`https://solscan.io/tx/<txSig>`), **1-Tap Blink Preview / Copy URL**, and verifiable **"USD Saved"** delta + `<CgAttribution />`.
6. **Quick Fix (`FL-011` — Pre-Subscription WS Snapshot Filter):**
   - In `apps/worker/src/ws-manager.ts` and `scripts/spike-latency.ts`, record `subscribedAtMs` on `set_pools` and ignore `OnchainTrade (G2)` events whose trade timestamp predates `subscribedAtMs - 15_000` so CoinGecko's initial historical last-trade snapshot never triggers false `DEV_SELL` signals or skews latency benchmarks.

Stay strictly within Phase 6 scope. Do NOT record demo videos or rewrite the root hackathon README yet (that's Phase 7).

---

## 2. Detailed Deliverables

### Deliverable A — Solana Memo & Jupiter Swap Builder
- **`packages/core/src/memo.ts`** (exported from `@shear/core`):
  - `SOLANA_MEMO_PROGRAM_ID = "MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr"`
  - `USDC_MINT = "EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v"`
  - `SOL_MINT = "So11111111111111111111111111111111111111112"`
  - `ALLOWED_EXIT_MINTS = [USDC_MINT, SOL_MINT] as const`
  - `formatShearMemo(receiptHash: string): string` → `shear:v1:${receiptHash}`
  - `parseShearMemo(memo: string): string | null`
- **`apps/web/src/lib/jupiter.ts`:**
  - `getJupiterExitQuote({ inputMint, outputTarget, amountRaw, slippageBps, fetchFn? })`:
    - Calls Jupiter Quote API (`JUPITER_API_BASE_URL` default `https://lite-api.jup.ag/swap/v1/quote` or `https://quote-api.jup.ag/v6/quote` — configurable via env).
    - **Fail-safe partial tranche fallback:** if 100% quote fails or exceeds `slippageBps` / price-impact guard, retries 50% tranche, then 25% tranche, returning `{ quote, tranchePct: 100 | 50 | 25 }`.
  - `buildJupiterExitTransaction({ quote, userPublicKey, memoText, fetchFn? })`:
    - Calls Jupiter Swap Instructions / Swap API and appends the Solana Memo Program instruction (`SOLANA_MEMO_PROGRAM_ID`) carrying `formatShearMemo(receiptHash)` onto the transaction before returning base64 serialized transaction bytes.

### Deliverable B — Solana Actions / Blinks (`Ask` Mode)
- **`apps/web/src/app/actions.json/route.ts`:**
  - Returns standard Solana Actions `rules` mapping `/api/actions/exit/**` with `ACTIONS_CORS_HEADERS`.
- **`apps/web/src/app/api/actions/exit/[pool]/route.ts`:**
  - `OPTIONS`: returns 200 with `ACTIONS_CORS_HEADERS`.
  - `GET`: returns Solana Action JSON (`type: "action"`, `icon`, `title`, `description`, `label`, `links.actions` for `Exit 100% → USDC`, `Exit 100% → SOL`, `Exit 50% → USDC`).
  - `POST`: validates `account` (base58 Solana pubkey), optional `?target=USDC|SOL&pct=100|50&slippageBps=150&mint=<tokenMint>&amount=<raw>`, computes incident receipt + SHA-256 hash, builds Jupiter exit + Memo transaction (or returns a clean simulated/unsigned Memo-only fallback transaction when `?simulate=1` or when token balance/quote isn't live so Blink clients & unit tests can verify end-to-end structure), persists exit record, and returns `{ transaction: "<base64>", message: "Shear Exit ready — Memo SHA-256: ..." }` with `ACTIONS_CORS_HEADERS`.

### Deliverable C — Policy-Bounded `Auto` Executor, Telegram Alerts & "USD Saved" Cron (`apps/worker`)
- **`apps/worker/src/auto-executor.ts`:**
  - `AutoExitPolicyValidator` strictly enforcing: `mode === "auto"`, `status === "active"`, `exitTarget ∈ {"USDC", "SOL"}`, `destinationOwner === guard.walletAddress`, `slippageBps ∈ [10, 5000]`.
  - `AutoExitExecutor`: builds Jupiter quote (with 100% → 50% → 25% tranche fallback) + Memo receipt; executes via scoped SPL `Approve` delegate keypair when `AUTO_DELEGATE_PRIVATE_KEY` is configured, or runs in safe `dry-run` mode returning a signed-ready receipt summary when unset.
- **`apps/worker/src/telegram.ts`:**
  - `formatTelegramAlert(signal, blinkUrl)` & `sendTelegramAlert(...)` using native `fetch` to `https://api.telegram.org/bot${token}/sendMessage` (MarkdownV2/HTML safe, no-op with clear return status when `TELEGRAM_BOT_TOKEN` / `TELEGRAM_CHAT_ID` unset).
- **`apps/worker/src/usd-saved-cron.ts`:**
  - `computeUsdSaved(exitPriceUsd, price15mLaterUsd, exitedTokenAmount)` and `UsdSavedUpdater` job checking confirmed exits older than 15 minutes whose `price15mLaterUsd` is null.
- **Wire into `apps/worker/src/risk-pipeline.ts`:**
  - On `WARN` / `EXIT`: dispatch Telegram alert (with Blink URL for `Ask` / `Watch`) and trigger `AutoExitExecutor` when guard `mode === "auto"` and `action === "EXIT"`.
- **Fix `FL-011`:**
  - Filter pre-subscription `OnchainTrade (G2)` snapshot messages (`tradeTsMs < subscribedAtMs - 15_000`) in `apps/worker/src/ws-manager.ts` and `scripts/spike-latency.ts`.
- Update root `.env.example` with `JUPITER_API_BASE_URL`, `TELEGRAM_CHAT_ID`, `AUTO_DELEGATE_PRIVATE_KEY` (empty placeholder with strong security comment — never real keys).

### Deliverable D — Live Feed & Receipts UI (`apps/web`)
- **`GET /api/exits`** (`apps/web/src/app/api/exits/route.ts` + `apps/web/src/lib/exits-store.ts`):
  - Returns recorded exits from Postgres (`exits` table in `@shear/db`) or clearly-labeled `source: "demo"` verifiable sample receipts when Postgres is empty/unconfigured, plus aggregate `totalUsdSaved`.
- **`apps/web/src/components/LiveFeedReceiptsView.tsx`:**
  - Added as the 4th tab (**Live Feed & Receipts**) in `ShearDashboard.tsx`.
  - Split layout:
    1. **Live Trigger Tape:** connects to `GET /api/events/stream` (`EventSource`), displaying live `worker_status`, `reserve_update`, `trade`, `liquidity_remove`, and `risk_signal` events with color-coded badges.
    2. **Mainnet Exit Receipts Leaderboard:** Total USD Saved banner, per-receipt cards with mode (`Ask Blink` / `Auto`), DEX badge, route (`JUPITER_TO_USDC` / `JUPITER_TO_SOL`), 64-char SHA-256 Memo hash (copyable), Solscan tx link, **1-Tap Blink URL** copy/preview button, exit price vs. 15m-later price, and **"USD Saved"** delta.
  - Visible `<CgAttribution />`.

### Deliverable E — Unit & Integration Tests
Add comprehensive Vitest tests covering:
- `packages/core/test/memo.test.ts`: `formatShearMemo` / `parseShearMemo` round-trip and allowlist constants.
- `apps/web/test/phase6-blinks.test.ts`:
  - `GET /actions.json` returns valid rules + CORS headers
  - `GET /api/actions/exit/[pool]` returns Solana Action metadata + `X-Action-Version` & `X-Blockchain-Ids` headers
  - `POST /api/actions/exit/[pool]` rejects invalid pubkey (400), builds exit + Memo transaction on valid pubkey (mocked Jupiter fetch), enforces partial tranche fallback (100% fails → 50% succeeds)
  - `GET /api/exits` returns receipts + `totalUsdSaved`
- `apps/worker/test/phase6-execution.test.ts`:
  - `AutoExitPolicyValidator` rejects non-auto guards, non-USDC/SOL targets, and mismatched owner addresses
  - `Telegram` alert formatter includes Blink URL and handles missing token gracefully
  - `computeUsdSaved` positive/zero/negative delta math
  - `FL-011` test: `CoinGeckoWsManager` ignores stale pre-subscription `OnchainTrade` snapshot messages while processing live post-subscription trades.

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
   - Commit cleanly on `feat/phase-6-execution-blinks` (branched off `main` `5cbb8dc`).
   - Export bundle: `git bundle create shear-phase-6.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main`:
     - Append Phase 6 summary & exported Blink / Jupiter / Auto-Executor / Receipts contracts to `MEMORY.md`
     - Log any bugs, tooling quirks, or wrong assumptions in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-6.md` with verification outputs and Phase 7 QA/Submission readiness notes
   - Export bundle: `git bundle create shear-lab-agent-1-phase-6.bundle origin/main..HEAD`
3. Package `shear-phase-6.bundle`, `shear-lab-agent-1-phase-6.bundle`, and `agent-1-phase-6-handoff.md` into `shear-phase-6-handoff.zip`.
