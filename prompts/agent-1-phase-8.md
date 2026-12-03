# Agent 1 Prompt — Phase 8: Two-Wallet SPL `Approve` Delegation, Agent Policy Hardening & Fuzz/SVM Battle-Testing

**Assigned Agent:** Agent 1 (Cloud Agent)  
**Phase:** Phase 8 (Security Hardening, True 2-Wallet Delegation & Battle-Testing)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-8-agent-hardening-fuzz` (branched off latest `main` `54f891d`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (Rules 1–8 & `DEC-006`)
2. `ORCHESTRATOR.md` (`DEC-007` `AI Agents` track, `DEC-008` Mainnet-only / no custom Anchor, `DEC-009` Lightsail + `https://shear.incepture.dev`, `DEC-010` Phase 8 Hardening)
3. `MEMORY.md` & `FRICTION_LOG.md` (remember `FL-007`: keep React 19 `overrides` in root `package.json`)

> **Context:** Since PR #7, the Orchestrator also added `deploy/` + `scripts/shear-ops.sh`, OpenRouter support in `packages/core/src/rationale.ts`, and Base58/JSON/Base64 keypair parsing + Jupiter `/swap` signing in `apps/worker/src/auto-executor.ts`. Pull latest `shear` `main` (`54f891d`) before branching!

---

## 1. Your Mission
Harden Shear's autonomous `Auto` execution engine for the **`AI Agents`** track and battle-test it with property/fuzz testing and SVM transaction simulation on branch `feat/phase-8-agent-hardening-fuzz`:
1. **True Two-Wallet SPL Token `Approve` Delegation (User Keeps Custody Until Exit):**
   - **Wallet A (User)** holds the tokens and signs a scoped SPL Token `Approve` transaction granting allowance to **Wallet B (Shear Agent Delegate)** (which holds ONLY ~0.01–0.02 SOL for gas, zero user funds).
   - Add a **1-click "Grant Scoped SPL Approve" / "Revoke Delegation"** flow in `GuardSettingsDrawer.tsx` + server endpoint `GET /api/delegate` (returns ONLY the delegate's public key derived from `AUTO_DELEGATE_PRIVATE_KEY` or `NEXT_PUBLIC_SHEAR_DELEGATE_PUBKEY` — NEVER the private key!).
   - Upgrade `AutoExitExecutor` (`apps/worker/src/auto-executor.ts`) to support two-wallet delegated execution: verify on-chain delegate allowance (`delegate === agentPubkey` & `delegatedAmount >= amount`), pull approved tokens via SPL `TransferChecked` (signed by Delegate Wallet B), route Jupiter swap with **`destinationTokenAccount` strictly set to Wallet A's `USDC`/`SOL` ATA**, and attach the Solana Memo receipt (`shear:v1:<sha256>`).
2. **Defense-in-Depth Autonomous Agent Policy & Guardrails (`packages/core/src/policy.ts` + `apps/worker/src/auto-executor.ts`):**
   - Add explicit, auditable autonomous-agent safety guardrails:
     - **Idempotency & Replay Protection:** Track executed `(guardId, receiptHash)` keys so the same incident can NEVER trigger duplicate sells.
     - **Per-Guard Cooldown & Global Circuit Breaker:** Max 1 `Auto` exit per guard per cooldown window (default 5m) + global cap (`MAX_AUTO_EXITS_PER_HOUR`, default `10`) to stop runaway loops.
     - **Price-Impact Circuit Breaker:** Reject auto-execution if Jupiter `priceImpactPct` exceeds `maxPriceImpactPct` (default `15%`, even after 25% tranche fallback) and downgrade gracefully to an urgent **`Ask` Blink** Telegram alert rather than panic-dumping into zero liquidity.
     - **Emergency Kill Switch:** `AUTO_EXECUTOR_PAUSED=true` (or runtime toggle) instantly halts all `Auto` swaps while keeping `Watch`/`Ask` monitoring + Blinks live.
     - **Strict Owner-Only Destination & Allowlist:** Enforce `USDC_MINT` / `SOL_MINT` only and `destinationOwner === guard.walletAddress`.
3. **Property-Based Fuzz Testing (`fast-check` + Vitest) & SVM Transaction Simulation:**
   - Install `fast-check` (devDependency) and write adversarial fuzz suites (1,000+ randomized runs) across `@shear/core` Drain Velocity Engine, `AutoExitPolicyGuard` / `AutoExitExecutor`, tranche fallback, and Solana Blink validation.
   - Attempt installing `litesvm` (or if native bindings fail in the cloud sandbox, fall back cleanly to `@solana/web3.js` offline transaction/instruction simulation + serialization verification, documenting any cloud-sandbox findings in `FRICTION_LOG.md`) to battle-test real serialized `SPL Approve` → `Delegate TransferChecked` → `Solana Memo` transactions!
4. **Update `README.md` with Hardening & Battle-Testing Findings:**
   - Add an **"Autonomous Agent Guardrails & Battle-Testing"** section to `deyoungjohn/shear/README.md` documenting the 2-wallet SPL `Approve` custody model, all 5 policy guardrails, exact `fast-check` fuzz test counts/properties proven, and SVM simulation findings.

---

## 2. Detailed Deliverables

### Deliverable A — Autonomous Agent Policy Engine (`packages/core/src/policy.ts`)
Export pure, testable guardrail primitives from `@shear/core`:
- `AgentPolicyConfig`: `{ maxSlippageBps: 5000, minSlippageBps: 10, maxPriceImpactPct: 15, perGuardCooldownMs: 300_000, maxGlobalExitsPerHour: 10, emergencyPaused: false }`.
- `AgentSafetyGuard` class (or pure state machine):
  - `checkAndReserveExecution({ guardId, receiptHash, poolAddress, mode, status, exitTarget, outputMint, ownerWallet, destinationOwner, slippageBps, priceImpactPct, nowMs })`:
    - Enforces `emergencyPaused === false` (`KILL_SWITCH_ACTIVE`)
    - Enforces `mode === "auto"` & `status === "active"`
    - Enforces `isAllowedExitMint(outputMint)` (`USDC` / `SOL` only)
    - Enforces `destinationOwner === ownerWallet` (zero third-party transfers)
    - Enforces `slippageBps ∈ [10, 5000]`
    - Enforces `priceImpactPct <= maxPriceImpactPct` (`PRICE_IMPACT_EXCEEDED` → recommends `FALLBACK_TO_ASK_BLINK`)
    - Enforces idempotency on `(guardId, receiptHash)` (`DUPLICATE_RECEIPT`)
    - Enforces per-guard cooldown (`GUARD_COOLDOWN_ACTIVE`)
    - Enforces rolling 1-hour global circuit breaker (`GLOBAL_CIRCUIT_BREAKER_TRIPPED`)
  - Returns `{ allowed: true }` or `{ allowed: false, code: PolicyRejectionCode, reason: string, recommendAskBlink: boolean }`.

### Deliverable B — Two-Wallet SPL Token `Approve` Delegation (UI + API + Worker)
1. **Minimal SPL Token Instruction Builders (no bloated deps needed, or use `@solana/spl-token` cleanly if compatible with React 19 `overrides` — pure `@solana/web3.js` `TransactionInstruction` builders for `Approve` (opcode 4), `Revoke` (opcode 5), `TransferChecked` (opcode 12), and `getAssociatedTokenAddress` are ~60 lines with zero dependency risk!):**
   - Export pure instruction helpers in `packages/core/src/spl-delegate.ts` (or `apps/web/src/lib/spl-approve.ts` + `apps/worker`):
     - `TOKEN_PROGRAM_ID = "TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA"`
     - `ASSOCIATED_TOKEN_PROGRAM_ID = "ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL"`
     - `deriveAssociatedTokenAddress(owner, mint)`
     - `buildSplApproveInstruction({ sourceAta, delegate, owner, amountRaw })`
     - `buildSplRevokeInstruction({ sourceAta, owner })`
     - `buildSplTransferCheckedInstruction({ sourceAta, mint, destinationAta, delegate, amountRaw, decimals })`
2. **Delegate Public Key Endpoint (`apps/web/src/app/api/delegate/route.ts`):**
   - `GET /api/delegate`: returns `{ configured: boolean, delegatePubkey: string | null }` (derived from `NEXT_PUBLIC_SHEAR_DELEGATE_PUBKEY` or server-side `AUTO_DELEGATE_PRIVATE_KEY` via `Keypair.fromSecretKey` — NEVER leaks the private key!).
3. **UI Delegation Flow (`apps/web/src/components/GuardSettingsDrawer.tsx`):**
   - When `mode === "auto"` is selected, show a clean **"Scoped SPL Delegate Approval"** card displaying the Shear Agent Delegate address (fetched from `/api/delegate`), a **1-Click "Approve Scoped Allowance"** button (builds the SPL `Approve` tx for the guarded token ATA and prompts Phantom/Solflare via `sendTransaction`), and a **"Revoke"** button (builds SPL `Revoke` tx). Gracefully explains when delegate is not configured or wallet isn't connected.
4. **Worker Delegated Execution (`apps/worker/src/auto-executor.ts`):**
   - Integrate `AgentSafetyGuard` into `AutoExitExecutor.execute()` (checking kill switch, idempotency, cooldown, global hourly circuit breaker, and Jupiter `priceImpactPct`).
   - Support `delegationMode: "two-wallet-spl-approve" | "guarded-bag"`:
     - In `two-wallet-spl-approve` mode: verifies Wallet A's ATA has `delegate === agentPubkey` and `delegatedAmount >= amount` (via injectable RPC checker), includes `TransferChecked` from Wallet A's ATA → Agent Wallet B's ATA (signed by Delegate Wallet B), requests Jupiter swap with `destinationTokenAccount = deriveAssociatedTokenAddress(guard.walletAddress, outputMint)` so proceeds land directly in **Wallet A**, and appends the Solana Memo instruction (`shear:v1:<sha256>`).
   - Update `.env.example` with `AUTO_EXECUTOR_PAUSED=false`, `MAX_AUTO_EXITS_PER_HOUR=10`, `AUTO_MAX_PRICE_IMPACT_PCT=15`, `NEXT_PUBLIC_SHEAR_DELEGATE_PUBKEY=`.

### Deliverable C — Property/Fuzz Testing (`fast-check`) & SVM Simulation
1. **Property/Fuzz Tests (`packages/core/test/fuzz.test.ts` & `apps/worker/test/policy-fuzz.test.ts`):**
   - Install `fast-check` as a root `devDependency`.
   - Write `fast-check` properties (minimum `200–500` runs each, totaling `1,500+` adversarial assertions) proving:
     - `evaluatePoolRisk` never returns `NaN`/`Infinity` or negative scores for any finite/extreme inputs (`0`, `1e18`, negative timestamps, zero reserves).
     - `lpRemovedPct5m >= 30` ALWAYS triggers `action === "EXIT"` and `instantExitOverride === true`.
     - `decayFactor(ageMs)` is strictly in `(0, 1]` and monotonically non-increasing for all `ageMs >= 0`.
     - `hashIncidentReceipt` is invariant to input object key ordering and always produces a 64-char lowercase hex string.
     - `AgentSafetyGuard` NEVER permits non-`USDC`/non-`SOL` mints, mismatched destination owners, out-of-range slippage, paused kill switch, or duplicate `(guardId, receiptHash)` across arbitrary fuzzed requests.
     - `AutoExitExecutor` tranche fallback always selects a valid tranche (`100 | 50 | 25`) or rejects cleanly when price impact exceeds cap.
2. **SVM Transaction Simulation (`scripts/sim-mainnet-tx.ts` + `npm run sim:tx` + `scripts/test/sim-tx.test.ts`):**
   - Try installing `litesvm` as a devDependency; if `litesvm` runs cleanly in Linux x64, execute a real local SVM simulation of `Mint → User ATA → SPL Approve → Delegate TransferChecked → Solana Memo (shear:v1:<sha256>)` proving that:
     - Delegate CAN pull `<= approvedAmount` from User ATA and write the verifiable Memo receipt,
     - Delegate CANNOT pull `> approvedAmount` (fails with SPL Token insufficient-funds/allowance error),
     - Delegate CANNOT pull after `SPL Revoke` (fails cleanly).
   - If `litesvm` cannot install or run in the cloud sandbox, log why in `FRICTION_LOG.md` and implement full `@solana/web3.js` transaction compilation, instruction-layout byte verification, and signature verification in `scripts/sim-mainnet-tx.ts` so every instruction (Approve, Revoke, TransferChecked, Memo) is battle-tested!

### Deliverable D — Update `README.md`
- Add an **"Autonomous Agent Guardrails & Battle-Testing"** section to `deyoungjohn/shear/README.md` with:
  - The 2-wallet SPL `Approve` custody flow diagram/summary (User Wallet A holds funds → Agent Wallet B holds gas only → USDC/SOL returns directly to Wallet A).
  - Table of all autonomous policy guardrails (idempotency, cooldown, global circuit breaker, price-impact circuit breaker → Ask Blink fallback, kill switch).
  - Exact `fast-check` fuzz testing properties verified + SVM transaction simulation findings.

---

## 3. Verification Requirements
Run and verify all of the following in `deyoungjohn/shear`:
1. `npm install`
2. `npm run build`
3. `npm run typecheck`
4. `npm run lint`
5. `npm test` (including all new `fast-check` fuzz suites & SVM simulation tests)
6. `npm run sim:tx`
7. `npm run audit:submission` (all 6 gates must remain green!)
8. Confirm zero secrets or `.env` files in `git status` / `git diff`.

---

## 4. Cloud Agent Bundle Handoff Protocol (`DEC-006`)
1. **In `deyoungjohn/shear`:**
   - Commit cleanly on `feat/phase-8-agent-hardening-fuzz` (branched off `main` `54f891d`).
   - Export bundle: `git bundle create shear-phase-8.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main`:
     - Append Phase 8 summary, guardrail contracts, fuzz & SVM battle-test findings to `MEMORY.md`
     - Log any `litesvm` / SPL / fuzz findings in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-8.md`
   - Export bundle: `git bundle create shear-lab-agent-1-phase-8.bundle origin/main..HEAD`
3. Package `shear-phase-8.bundle`, `shear-lab-agent-1-phase-8.bundle`, and `agent-1-phase-8-handoff.md` into `shear-phase-8-handoff.zip`.
