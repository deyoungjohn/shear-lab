# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — tracked in `DEC-006`*)
- **Selected Hackathon Track:** **`AI Agents`** (`DEC-007`)
- **Current Phase:** Phase 6 (`Agent 1`) implemented & verified on `feat/phase-6-execution-blinks` (`9e59b5b`) — packaged in `shear-phase-6-handoff.zip` for Orchestrator review & PR merge (`DEC-006`), ready for Phase 7 Mainnet QA & Submission.
- **Operational Rule (Bundle Hygiene):** Always **move (`mv`, never copy)** handoff zips from `/mnt/c/Users/DELL/Downloads` into `shear-lab/.bundles/` to keep Windows Downloads uncluttered (`ORCHESTRATOR.md` Rule 3 / `DEC-006`).

## Key Interfaces & Contracts
*(Populated as phases merge into `shear` `main`)*
- `packages/cg` (`@shear/cg` & `@shear/cg/attribution`):
  - Server-only client: `CoinGeckoClient`, `createCoinGeckoClient(config?)`, `assertServerEnvironment()`, `DEFAULT_CG_PRO_BASE_URL`, `MAX_TRADES_RANGE_WINDOW_SECONDS`
  - Endpoints: `getWalletBalances`, `getTokenInfo`, `getWalletPnl`, `getWalletTrades`, `getTopHolders`, `getLiquidityEvents` (DEX-gated to `pumpswap` | `meteora-damm-v2`, cacheless), `getStonkPools` (omits `checks=no_honeypot`), `getPoolTradesRange` (≤30d, `include_anomalous=false`, cacheless), `getApiKeyUsage`, `checkCreditBudget(warnThresholdPct?)`
  - Cache & rate limit: `CacheAdapter`, `MemoryCache`, `UpstashRedisCache`, `createCacheAdapterFromEnv`, `CG_CACHE_TTLS`, `TokenBucketRateLimiter`
  - Client-safe UI (`@shear/cg/attribution`): `<CgAttribution className? />`
- `packages/core` (`@shear/core`):
  - Deterministic Drain Velocity Engine (`src/engine.ts`): `evaluatePoolRisk`, `DrainVelocityTracker`, `DECAY_HALF_LIFE_MS = 180_000`, `SIGNAL_WEIGHTS`
  - Verifiable Receipts (`src/receipt.ts`): `buildIncidentReceipt`, `canonicalizeReceipt`, `hashIncidentReceipt` (64-char SHA-256 hex)
  - Advisory Rationale (`src/rationale.ts`): `buildDeterministicRationale`, `generateIncidentRationale` (Rule 5 read-only)
  - Solana Memo & Allowlist (`src/memo.ts`): `SOLANA_MEMO_PROGRAM_ID`, `USDC_MINT`, `SOL_MINT`, `ALLOWED_EXIT_MINTS`, `exitTargetToMint`, `isAllowedExitMint`, `formatShearMemo` (`shear:v1:<hash>`), `parseShearMemo`
- `packages/db` (`@shear/db`):
  - 6-table Drizzle ORM Postgres schema + SQL migration (`guards`, `pool_profiles`, `signals`, `exits`, `replay_fixtures`, `replay_events`) + `GuardRepository` (`PostgresGuardRepository` + `MemoryGuardRepository`)
- `apps/worker` (`@shear/worker`):
  - `CoinGeckoWsManager` (`G1`/`G2`/`G5` + `FL-011` pre-subscription stale trade filter), `ReactiveLiquidityPoller`, `UpstashRedisEventBus` + `MemoryEventBus`, `WorkerRiskPipeline`, `AutoExitExecutor` & `validateAutoExitPolicy` (strictly policy-bounded `Auto` exits + dry-run mode), `sendTelegramAlert` & `buildBlinkUrl`, `UsdSavedUpdater` & `computeUsdSaved`, `GuardSyncLoop`, `CreditBudgetMonitor`, `createHealthServer`, `Dockerfile`, `fly.toml`.
- `apps/web` (`@shear/web`):
  - API routes: `GET`/`POST /api/scan`, `GET`/`POST /api/guards`, `PATCH`/`DELETE /api/guards/[id]`, `GET /api/events/stream`, `GET /api/stonks`, `GET /api/replay/fixtures`, `GET /api/replay/[slug]`, `GET`/`OPTIONS /actions.json`, `GET`/`POST`/`OPTIONS /api/actions/exit/[pool]` (Solana Blink with Jupiter quote + tranche fallback + Memo SHA-256 receipt), `GET /api/exits`
  - UI: 4-tab `ShearDashboard` (`Wallet Scanner` | `Stonk Pools (MEME / TSLAx)` | `Replay Lab (60-Token Proof)` | `Live Feed & Receipts`) with `<CgAttribution />` on every data screen.
- `scripts/`:
  - `spike:latency` (updated with `FL-011` stale snapshot filter), `replay:ingest`, `replay:calibrate`

---

## Chronological Log

### 2026-12-02 — Phase 0: Workspace, Governance & Build Plan Initialized (Orchestrator)
- **Summary:** Established 7-phase build plan, `AGENTS.md`, `ORCHESTRATOR.md` (`DEC-001`–`DEC-005`), `MEMORY.md`, `FRICTION_LOG.md`.

### 2026-12-02 — Phase 1: Monorepo Scaffold, `@shear/cg` Client & Day 1 Latency Spike (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/1` · merged at `33996dc` (14/14 tests).

### 2026-12-02 — Phase 2: `@shear/db` Drizzle Schema, Wallet Risk Scanner API & Connect & Scan UI (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/2` · merged at `45e7982` (23/23 tests).

### 2026-12-03 — Phase 3: Long-Running CoinGecko WS Worker, Reactive LP Poller & SSE Stream (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/3` · merged at `73f991a` (29/29 tests).

### 2026-12-03 — Phase 4: Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner (Agent 1)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/4` · merged at `981ff12` (40/40 tests).

### 2026-12-03 — Phase 5: Replay Lab & 60-Token Empirical Calibration + Live Latency Benchmark (Agent 1 + Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/5` · merged at `5cbb8dc` (45/45 tests; 96.5% precision, 93.3% recall, 3.3% FPR, 115s/288 blocks median lead time). Track finalized as **`AI Agents`** (`DEC-007`).

### 2026-12-03 — Phase 6: Jupiter Exits, Solana Blinks (`Ask`), Policy-Bounded `Auto` Executor, Telegram & Live Feed UI (Agent 1)
- **PR / Commit:** Branch `feat/phase-6-execution-blinks` · commit `9e59b5b` (packaged in `shear-phase-6-handoff.zip` per `DEC-006`)
- **Summary:**
  - Added Solana Memo & exit-mint allowlist primitives (`packages/core/src/memo.ts`: `SOLANA_MEMO_PROGRAM_ID`, `USDC_MINT`, `SOL_MINT`, `formatShearMemo`, `parseShearMemo`).
  - Built Jupiter Swap API quote + swap transaction builder (`apps/web/src/lib/jupiter.ts`) with fail-safe partial tranche fallback (`100% → 50% → 25%`) and direct Solana Memo Program instruction attachment.
  - Built Solana Actions / Blinks endpoints (`GET/OPTIONS /actions.json` and `GET/POST/OPTIONS /api/actions/exit/[pool]`) with full Actions CORS & spec headers (`X-Action-Version: 2.1.3`, `X-Blockchain-Ids`), 1-tap USDC/SOL/50%-tranche actions, base58 pubkey validation, Memo-anchored tx serialization, and exit logging (`apps/web/src/lib/exits-store.ts` + `GET /api/exits`).
  - Built policy-bounded `AutoExitExecutor` (`apps/worker/src/auto-executor.ts`) enforcing `mode === "auto"`, `status === "active"`, USDC/SOL allowlist, and owner-only destination with safe dry-run mode when `AUTO_DELEGATE_PRIVATE_KEY` is unset.
  - Built Telegram alert formatter/sender (`apps/worker/src/telegram.ts`) with 1-tap `dial.to` Blink links, 15-minute `UsdSavedUpdater` (`apps/worker/src/usd-saved-cron.ts`), and wired both into `WorkerRiskPipeline`.
  - Built 4th dashboard tab **Live Feed & Receipts** (`apps/web/src/components/LiveFeedReceiptsView.tsx`) connecting `EventSource` to `/api/events/stream` alongside the Mainnet Exit Receipts Leaderboard (Total USD Saved, Solscan links, copyable SHA-256 Memo hash, 1-tap Blink URL, `<CgAttribution />`).
  - Fixed `FL-011` in both `apps/worker/src/ws-manager.ts` and `scripts/spike-latency.ts` by recording `subscribedAtMs` on `set_pools` and filtering out stale pre-subscription `OnchainTrade (G2)` snapshots (`tradeTsMs < subscribedAtMs - 15_000`).
  - Updated `.env.example` with `JUPITER_API_BASE_URL`, `TELEGRAM_CHAT_ID`, and `AUTO_DELEGATE_PRIVATE_KEY` (empty placeholder).
- **Verification:**
  - `npm install` — passed
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build including `/actions.json`, `/api/actions/exit/[pool]`, `/api/exits`)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (14 test files, **57/57** tests green)
- **Next:** Orchestrator to review/merge `feat/phase-6-execution-blinks` via worktree (`DEC-006`), apply `shear-lab-agent-1-phase-6.bundle`, and begin Phase 7 (live $2–$5 mainnet burner QA, `gitleaks` audit, attribution audit, final README + screenshots/GIFs, <=3-min demo video, and Superteam Earn `AI Agents` submission before Dec 15, 23:59 UTC).

### 2026-12-03 — Phase 6 PR #6 Merged, Mainnet-Only Confirmed (`DEC-008`) & Phase 7 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/6` · merged into `shear` `main` at `c76a687`
- **Summary:**
  - Moved `shear-phase-6-handoff.zip` out of Windows Downloads into `.bundles/phase-6/`, applied in `.worktrees/agent-1-phase-6`, reviewed Blinks & `AutoExitPolicyValidator` (USDC/SOL allowlist, owner-only destination, zero secret matches), and verified `npm run build`, `npm run typecheck`, `npm run lint`, and `npm test` (57/57 across 14 files).
  - Merged PR #6 into `deyoungjohn/shear` `main` (`c76a687`) and fast-forwarded `shear-lab` `main`.
  - Recorded `DEC-008`: Shear is 100% Solana Mainnet-only with zero custom Anchor program required (Jupiter + Solana Blinks + SPL Token Approve + Solana Memo Program for sub-cent Solscan-verifiable receipts).
  - Authored `prompts/agent-1-phase-7.md` for Phase 7 submission polish (judge-ready `README.md`, automated compliance/attribution/secret audit script, Vercel/Fly deployment configs, and mainnet burner QA helper).
- **Next:** Agent 1 implements Phase 7 on `chore/phase-7-qa-submission`; Orchestrator runs live $2 mainnet burner QA + `gitleaks` + deploys + records <=3-min demo video.

---

## Entry Template (Copy for New Entries)
```markdown
### YYYY-MM-DD — [Phase / Topic] ([Agent Name])
- **PR / Commit:** <link or hash>
- **Summary:**
  - What changed / was built
  - New exported interfaces, env vars, or schema changes
- **Verification:** Commands run and outcomes
- **Next:** What the next agent or Orchestrator should know
```
