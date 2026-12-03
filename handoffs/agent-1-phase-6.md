# Handoff — Agent 1 (Phase 6: Jupiter Exits, Solana Blinks, `Auto` Executor, Telegram & Live Feed UI)

- **Agent:** Agent 1 (Cloud)
- **Date:** 2026-12-03
- **Target Repo / Branch:** `deyoungjohn/shear` · `feat/phase-6-execution-blinks` (commit `9e59b5b`, branched off `main` `5cbb8dc`)
- **Bundle Handoff (`DEC-006`):** Packaged in `shear-phase-6-handoff.zip` containing `shear-phase-6.bundle`, `shear-lab-agent-1-phase-6.bundle`, and `agent-1-phase-6-handoff.md`.

---

## What Was Built

### 1. Solana Memo & Exit-Mint Allowlist (`packages/core/src/memo.ts`)
- Exported `SOLANA_MEMO_PROGRAM_ID` (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`), `USDC_MINT`, `SOL_MINT`, `ALLOWED_EXIT_MINTS`, `exitTargetToMint`, `isAllowedExitMint`, `formatShearMemo` (`shear:v1:<64-char-sha256>`), and `parseShearMemo`.

### 2. Jupiter Swap Builder + Fail-Safe Partial Tranche Fallback (`apps/web/src/lib/jupiter.ts`)
- `getJupiterExitQuote(...)`: quotes strictly into `USDC` or `SOL`, enforcing `slippageBps` cap and automatically falling back `100% → 50% → 25%` tranche if full size fails route or price-impact guard.
- `buildJupiterExitTransaction(...)` & `buildMemoOnlyFallbackTransaction(...)`: constructs Jupiter swap transaction and directly appends the Solana Memo Program instruction carrying `shear:v1:<sha256>` so every mainnet exit receipt is Solscan-verifiable with zero custom Anchor program required.

### 3. Solana Actions / Blinks (`Ask` Mode — 100% Non-Custodial)
- `GET/OPTIONS /actions.json` (`apps/web/src/app/actions.json/route.ts`): maps `/api/actions/exit/**` with full Solana Actions CORS headers (`X-Action-Version: 2.1.3`, `X-Blockchain-Ids: solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp`).
- `GET/POST/OPTIONS /api/actions/exit/[pool]` (`apps/web/src/app/api/actions/exit/[pool]/route.ts`):
  - `GET`: returns rich Action metadata and 3 1-tap actions (`Exit 100% → USDC`, `Exit 100% → SOL`, `Exit 50% Tranche → USDC`).
  - `POST`: validates base58 `account`, computes SHA-256 incident receipt, attaches Memo instruction to Jupiter exit tx (or clean unsigned Memo tx on `?simulate=1`), persists `pending` exit record via `apps/web/src/lib/exits-store.ts`, and returns base64 transaction + `memoHash` + `tranchePct`.

### 4. Policy-Bounded `Auto` Executor, Telegram Alerts, "USD Saved" Cron & `FL-011` Fix (`apps/worker` & `scripts/`)
- **`apps/worker/src/auto-executor.ts`:** `validateAutoExitPolicy` strictly enforces `mode === "auto"`, `status === "active"`, `exitTarget ∈ {"USDC", "SOL"}`, `destinationOwner === guard.walletAddress`, and `slippageBps ∈ [10, 5000]`. `AutoExitExecutor` runs 100%→50%→25% tranche quoting and safe `dry-run` mode whenever `AUTO_DELEGATE_PRIVATE_KEY` is unset.
- **`apps/worker/src/telegram.ts`:** `buildBlinkUrl` (`https://dial.to/?action=solana-action:...`), `formatTelegramAlert`, and `sendTelegramAlert` (no-op cleanly when `TELEGRAM_BOT_TOKEN`/`TELEGRAM_CHAT_ID` unset).
- **`apps/worker/src/usd-saved-cron.ts`:** `computeUsdSaved` and `UsdSavedUpdater` checking confirmed exits >15m old.
- **`apps/worker/src/risk-pipeline.ts`:** Wired Telegram alert dispatch on `WARN`/`EXIT` and `AutoExitExecutor` on `EXIT` for active `Auto` guards.
- **`FL-011` Resolved:** Both `apps/worker/src/ws-manager.ts` and `scripts/spike-latency.ts` now record `subscribedAtMs` on `set_pools` and filter out stale pre-subscription `OnchainTrade (G2)` snapshots (`tradeTsMs < subscribedAtMs - 15_000`).
- Updated `.env.example` with `JUPITER_API_BASE_URL`, `TELEGRAM_CHAT_ID`, and `AUTO_DELEGATE_PRIVATE_KEY` (empty placeholder).

### 5. Live Feed & Receipts UI (`apps/web/src/components/LiveFeedReceiptsView.tsx` + `GET /api/exits`)
- Added **Live Feed & Receipts** as the 4th tab in `ShearDashboard.tsx` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab` | `Live Feed & Receipts`).
- Split layout: Live Trigger Tape wired to `EventSource("/api/events/stream")` + Mainnet Exit Receipts Leaderboard backed by `GET /api/exits` (Total USD Saved banner, mode badge, DEX badge, route, copyable 64-char SHA-256 Memo hash, Solscan tx links, 1-Tap Blink URL copy + JSON inspect, exit vs 15m-later price, and visible `<CgAttribution />`).

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `feat/phase-6-execution-blinks`:

| Command | Result |
| :--- | :--- |
| `npm install` | Passed |
| `npm run build` | Passed (all 5 workspaces + Next.js 15 production build including `/actions.json`, `/api/actions/exit/[pool]`, `/api/exits`) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (14 test files, **57/57** tests green) |
| Secret / `.env` check | Clean (`git status` / `git diff` verified — zero real keys or `.env` files) |

---

## Phase 7 Readiness Notes (Mainnet QA, Security Audit, Docs & Submission)

1. **Live $2–$5 Mainnet Burner QA:** All Blink & Jupiter exit routes are live-ready. Test `GET /actions.json` and `GET/POST /api/actions/exit/<bonk-pool>?target=USDC&pct=100&mint=<BONK_MINT>&amount=<raw>` with a mainnet burner wallet holding $2–$5 of BONK/WIF, sign in Phantom/Solflare, and verify the `shear:v1:<sha256>` Memo instruction on Solscan.
2. **Security Audit:** Run `gitleaks detect` across full `deyoungjohn/shear` git history (confirm zero keys).
3. **Attribution Audit:** `<CgAttribution />` is rendered on all 4 dashboard tabs (`Wallet Scanner`, `Stonk Pools`, `Replay Lab`, `Live Feed & Receipts`) and footer.
4. **Final README & Demo Video (`AI Agents` track — `DEC-007`):** Highlight the autonomous `apps/worker` monitoring loop, deterministic `@shear/core` Drain Velocity Engine, grounded advisory rationales, 60-token Replay Lab proof (`96.5%` precision / `93.3%` recall / `115s` median lead time), live $2 mainnet Blink/Memo receipt on Solscan, and `MEME / TSLAx` Stonk Pools before Dec 15, 23:59 UTC.
