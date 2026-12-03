# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`; *note: made public on 2026-12-02 by user so it could be attached to cloud agent chat — tracked in `DEC-006`*)
- **Selected Hackathon Track:** **`AI Agents`** (`DEC-007`) · **Solana Mainnet Only, Zero Custom Anchor Program** (`DEC-008`) · **Production Hosting:** AWS Lightsail + `https://shear.incepture.dev` (`DEC-009`)
- **Current Phase:** **Phase 8 Complete (Agent 1)** — Implemented & verified on `feat/phase-8-agent-hardening-fuzz` (`8ff2130`) — packaged in `shear-phase-8-handoff.zip` for Orchestrator merge, live deployment on Lightsail, mainnet burner QA, and Superteam Earn submission (due Dec 15, 23:59 UTC).
- **Operational Rule (Bundle Hygiene):** Always **move (`mv`, never copy)** handoff zips from `/mnt/c/Users/DELL/Downloads` into `shear-lab/.bundles/` to keep Windows Downloads uncluttered (`ORCHESTRATOR.md` Rule 3 / `DEC-006`).

## Key Interfaces & Contracts
- `packages/cg` (`@shear/cg` & `@shear/cg/attribution`): Server-only CoinGecko Analyst API client, Upstash Redis + Memory cache, 450 RPM token-bucket limiter, `/key` budget monitor, strict DEX gate (`pumpswap` | `meteora-damm-v2`), Solana `megafilter` omitting `checks=no_honeypot`, `<CgAttribution />`.
- `packages/core` (`@shear/core` & `@shear/core/spl-delegate`): Pure deterministic Drain Velocity Score engine (`evaluatePoolRisk`, `DrainVelocityTracker`), canonical JSON + SHA-256 incident receipts, advisory LLM rationale writer (OpenRouter/OpenAI/Gemini + template fallback, Rule 5), Solana Memo (`shear:v1:<sha256>`) & `USDC`/`SOL` allowlist helpers, `AgentSafetyGuard` autonomous policy engine (`policy.ts`), and browser-safe SPL Token `Approve`/`Revoke`/`TransferChecked` + ATA PDA + Memo instruction builders (`spl-delegate.ts`).
- `packages/db` (`@shear/db`): 6-table Drizzle ORM Postgres schema + SQL migration (`guards`, `pool_profiles`, `signals`, `exits`, `replay_fixtures`, `replay_events`) + `GuardRepository`.
- `apps/worker` (`@shear/worker`): `CoinGeckoWsManager` (`G1`/`G2`/`G5` + `FL-011` stale trade filter), `ReactiveLiquidityPoller`, `UpstashRedisEventBus`, `WorkerRiskPipeline` (with urgent Ask Blink downgrade alerts), hardened two-wallet `AutoExitExecutor` (`AgentSafetyGuard` + SPL `TransferChecked` + owner-only `destinationTokenAccount` + Memo receipt), `sendTelegramAlert`, `UsdSavedUpdater`, `GuardSyncLoop`, `CreditBudgetMonitor`, `GET /health`, `Dockerfile`, `fly.toml`.
- `apps/web` (`@shear/web`): Next.js 15 App Router + Tailwind + `@solana/wallet-adapter`, 4-tab `ShearDashboard` (`Wallet Scanner` | `Stonk Pools` | `Replay Lab` | `Live Feed & Receipts`), `GuardSettingsDrawer` with 1-click Scoped SPL `Approve`/`Revoke` delegation UI, branded `icon.svg`, `vercel.json`, and 11 API routes (`/api/scan`, `/api/guards`, `/api/guards/[id]`, `/api/delegate`, `/api/events/stream`, `/api/stonks`, `/api/replay/fixtures`, `/api/replay/[slug]`, `/actions.json`, `/api/actions/exit/[pool]`, `/api/exits`).
- `scripts/`: `spike:latency`, `replay:ingest`, `replay:calibrate`, `audit:submission`, `qa:mainnet-blink`, `sim:tx`, `shear-ops.sh`.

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

### 2026-12-03 — Phase 6: Jupiter Exits, Solana Blinks (`Ask`), Policy-Bounded `Auto` Executor, Telegram & Live Feed UI (Agent 1 + Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/6` · merged at `c76a687` (57/57 tests; `DEC-008` confirmed 100% Solana Mainnet with zero custom Anchor program).

### 2026-12-03 — Phase 7: Submission Polish, Compliance Audit, Mainnet Blink QA Helper & Judge-Ready README (Agent 1 + Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/shear/pull/7` · merged into `shear` `main` at `86dd521` (59/59 tests, 6/6 audit gates green); followed by Lightsail ops (`2e9d836`), OpenRouter rationale support (`71b405f`), and keypair signing in `AutoExitExecutor` (`54f891d`).

### 2026-12-03 — Phase 8: Two-Wallet SPL `Approve` Delegation, Agent Policy Hardening & Fuzz/SVM Battle-Testing (Agent 1)
- **PR / Commit:** Branch `feat/phase-8-agent-hardening-fuzz` · commit `8ff2130` (packaged in `shear-phase-8-handoff.zip` per `DEC-006`)
- **Summary:**
  - Built pure `AgentSafetyGuard` autonomous policy engine (`packages/core/src/policy.ts`) enforcing emergency kill switch (`AUTO_EXECUTOR_PAUSED`), `mode === "auto"` & `status === "active"`, `USDC`/`SOL` mint allowlist, owner-only destination, slippage bounds `[10, 5000]`, price-impact circuit breaker (`AUTO_MAX_PRICE_IMPACT_PCT=15` with urgent `Ask` Blink downgrade), `(guardId, receiptHash)` idempotency, per-guard 5m cooldown, and rolling 1h global circuit breaker (`MAX_AUTO_EXITS_PER_HOUR=10`).
  - Built pure SPL Token v1 & Memo v2 instruction builders (`packages/core/src/spl-delegate.ts`, exported via browser-safe `@shear/core/spl-delegate`): `deriveAssociatedTokenAddress`, `buildSplApproveInstruction` (opcode 4), `buildSplRevokeInstruction` (opcode 5), `buildSplTransferCheckedInstruction` (opcode 12), `buildSolanaMemoInstruction`, and shared `parseSolanaPrivateKey` / `derivePublicKeyFromPrivateKey`.
  - Added server-only `GET /api/delegate` (`apps/web/src/app/api/delegate/route.ts`) returning ONLY Wallet B's public key, and upgraded `GuardSettingsDrawer.tsx` with a 1-click **"Approve Scoped Allowance"** / **"Revoke"** delegation card when `Auto` mode is selected.
  - Upgraded `AutoExitExecutor` (`apps/worker/src/auto-executor.ts`) & `WorkerRiskPipeline` (`apps/worker/src/risk-pipeline.ts`) with `AgentSafetyGuard` enforcement, `two-wallet-spl-approve` allowance verification, SPL `TransferChecked + Memo` pull tx, Jupiter `/swap` `destinationTokenAccount` locked strictly to User Wallet A's `USDC`/`SOL` ATA, and urgent `Ask` Blink downgrade alerts. Updated `.env.example`.
  - Added `fast-check` adversarial property/fuzz suites (`packages/core/test/fuzz.test.ts` & `apps/worker/test/policy-fuzz.test.ts`, 2,450+ randomized assertions — caught & fixed a real whitespace `outputMint` fallback bug, logged as `FL-016`).
  - Added deterministic local SPL Token & Memo SVM transaction simulator (`scripts/sim-mainnet-tx.ts`, `npm run sim:tx`, `scripts/test/sim-tx.test.ts`) verifying real `@solana/web3.js` compilation, Ed25519 signatures, wire opcodes, and all 4 delegation security invariants (`litesvm` cloud-sandbox incompatibility logged as `FL-014`).
  - Updated `README.md` with the **"Autonomous Agent Guardrails & Battle-Testing"** section.
- **Verification:**
  - `npm install` — passed
  - `npm run build` — passed (all 5 workspaces + Next.js 15 production build including `/api/delegate`)
  - `npm run typecheck` — passed (all 5 workspaces + `scripts/`, 0 errors)
  - `npm run lint` — passed (`✔ No ESLint warnings or errors`)
  - `npm test` — passed (**18 test files, 71/71 tests green**)
  - `npm run sim:tx` — **PASS (4/4 SVM simulation scenarios green)**
  - `npm run audit:submission` — **PASS (ALL 6 GATES GREEN across 125 tracked files)**
- **Next:** Orchestrator to merge PR #8 (`feat/phase-8-agent-hardening-fuzz`), deploy updated stack to Lightsail (`./scripts/shear-ops.sh --update`), run mainnet burner QA + 2-wallet SPL `Approve` smoke test, record ≤3-min demo video, and submit to Superteam Earn (`AI Agents` track) before Dec 15, 23:59 UTC.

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
