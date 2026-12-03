# Agent 1 Handoff — Phase 8: Two-Wallet SPL `Approve` Delegation, Agent Policy Hardening & Fuzz/SVM Battle-Testing

- **Agent:** Agent 1 (Cloud Agent)
- **Date:** 2026-12-03
- **Code Branch (`deyoungjohn/shear`):** `feat/phase-8-agent-hardening-fuzz` (commit `8ff2130`, branched off `main` `54f891d`)
- **Lab Docs (`deyoungjohn/shear-lab`):** `main` (updated `MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-1-phase-8.md`)
- **Bundle Archive:** `shear-phase-8-handoff.zip` (`shear-phase-8.bundle`, `shear-lab-agent-1-phase-8.bundle`, `agent-1-phase-8-handoff.md`)

---

## What Was Built

### 1. Defense-in-Depth Autonomous Agent Policy Engine (`packages/core/src/policy.ts`)
- Exported `AgentSafetyGuard`, `DEFAULT_AGENT_POLICY_CONFIG`, and typed `PolicyRejectionCode` / `AgentPolicyDecision` from `@shear/core`.
- Enforces all 6 autonomous guardrails:
  1. **Emergency Kill Switch** (`AUTO_EXECUTOR_PAUSED=true` / `setEmergencyPaused`) → `KILL_SWITCH_ACTIVE` (`recommendAskBlink: true`)
  2. **Mode & Status Gate** (`mode === "auto"` & `status === "active"`)
  3. **Hard Exit Mint Allowlist** (`USDC` / `SOL` only — including rejecting whitespace overrides caught by `fast-check`, `FL-016`)
  4. **Owner-Only Destination** (`destinationOwner === ownerWallet`, zero third-party transfers)
  5. **Slippage Bounds** (`[10, 5000]` bps) & **Price-Impact Circuit Breaker** (`AUTO_MAX_PRICE_IMPACT_PCT=15`, downgrading gracefully to urgent `Ask` Blink)
  6. **Stateful Protections:** `(guardId, receiptHash)` idempotency (`DUPLICATE_RECEIPT`), per-guard 5-minute cooldown (`GUARD_COOLDOWN_ACTIVE`), and rolling 1-hour global circuit breaker (`MAX_AUTO_EXITS_PER_HOUR=10`, `GLOBAL_CIRCUIT_BREAKER_TRIPPED`).

### 2. True Two-Wallet SPL Token `Approve` Delegation (UI + API + Worker)
- **`packages/core/src/spl-delegate.ts`** (also exported via browser-safe `@shear/core/spl-delegate`, see `FL-015`):
  - `deriveAssociatedTokenAddress(owner, mint)`
  - `buildSplApproveInstruction` (SPL Token opcode 4), `buildSplRevokeInstruction` (opcode 5), `buildSplTransferCheckedInstruction` (opcode 12), `buildSolanaMemoInstruction` (`shear:v1:<sha256>`)
  - Shared `parseSolanaPrivateKey` & `derivePublicKeyFromPrivateKey`
- **`apps/web/src/app/api/delegate/route.ts`**: `GET /api/delegate` returns `{ configured, delegatePubkey, mode: "two-wallet-spl-approve" }` derived from `NEXT_PUBLIC_SHEAR_DELEGATE_PUBKEY` or server-side `AUTO_DELEGATE_PRIVATE_KEY` (private key is NEVER returned or logged).
- **`apps/web/src/components/GuardSettingsDrawer.tsx`**: When `Auto` mode is selected, displays a **"Scoped SPL Delegate Approval"** card with Wallet B's public key, configurable raw allowance, 1-click **"Approve Scoped Allowance"** (`sendTransaction`), and **"Revoke"** button.
- **`apps/worker/src/auto-executor.ts` & `risk-pipeline.ts`**:
  - Integrates `AgentSafetyGuard` and `delegationMode: "two-wallet-spl-approve" | "guarded-bag"`.
  - In `two-wallet-spl-approve` mode: verifies Wallet A's ATA allowance (`delegate === agentPubkey && delegatedAmount >= trancheAmt`), pulls approved tokens via SPL `TransferChecked` + `Solana Memo`, and locks Jupiter `/swap` `destinationTokenAccount` strictly to **Wallet A's `USDC`/`SOL` ATA**.
  - On policy or allowance rejection with `recommendAskBlink: true`, `WorkerRiskPipeline` logs and dispatches an urgent `Ask` Blink downgrade alert via Telegram.
- **`.env.example`**: Added `NEXT_PUBLIC_SHEAR_DELEGATE_PUBKEY=`, `AUTO_EXECUTOR_PAUSED=false`, `MAX_AUTO_EXITS_PER_HOUR=10`, and `AUTO_MAX_PRICE_IMPACT_PCT=15`.

### 3. Adversarial Property/Fuzz Testing (`fast-check`) & SVM Simulation
- **`packages/core/test/fuzz.test.ts`** (2,250+ randomized assertions): fuzzed `evaluatePoolRisk`, Hard Tripwire A (`>= 30%` LP remove instant `EXIT`), `decayFactor(ageMs)`, `hashIncidentReceipt` key-order invariance, `AgentSafetyGuard`, and SPL Token wire builders.
- **`apps/worker/test/policy-fuzz.test.ts`** (200+ randomized assertions + deterministic delegation tests): fuzzed `AutoExitExecutor` `100% → 50% → 25%` tranche rescue & price-impact circuit breaker, verified two-wallet `TransferChecked + Memo` pull + owner-only `destinationTokenAccount`, and verified insufficient-allowance blocking.
- **`scripts/sim-mainnet-tx.ts` (`npm run sim:tx`) & `scripts/test/sim-tx.test.ts`**:
  - Verified all 4 SPL delegation & Memo scenarios with real `@solana/web3.js` transaction compilation, Ed25519 signature verification (`verifySignatures()`), wire opcode decoding, and atomic state rollback (`SIM-1` authorized pull + Memo, `SIM-2` over-allowance blocked with `InsufficientFunds 0x1`, `SIM-3` post-`Revoke` blocked with `OwnerMismatch 0x4`, `SIM-4` Wallet A vs Wallet B `USDC` ATA isolation).
  - Also unit-tested `GET /api/delegate` public-key derivation and zero private-key leakage.
- **`README.md`**: Added **"Autonomous Agent Guardrails & Battle-Testing"** section documenting the two-wallet sequence flow, guardrail table, fuzz properties proven, and SVM simulation findings.

---

## Verification Results
| Command | Result |
| :--- | :--- |
| `npm install` | PASS |
| `npm run build` | PASS (all 5 workspaces + Next.js 15 production build including `/api/delegate`) |
| `npm run typecheck` | PASS (all 5 workspaces + `scripts/`, 0 errors) |
| `npm run lint` | PASS (`✔ No ESLint warnings or errors`) |
| `npm test` | PASS (**18 test files, 71/71 tests green**) |
| `npm run sim:tx` | PASS (**4/4 SVM simulation scenarios green**) |
| `npm run audit:submission` | PASS (**ALL 6 GATES GREEN across 125 tracked files**) |

---

## Orchestrator Apply Instructions (`DEC-006`)
```bash
mv /mnt/c/Users/DELL/Downloads/shear-phase-8-handoff.zip .bundles/
mkdir -p .bundles/phase-8 && unzip -o .bundles/shear-phase-8-handoff.zip -d .bundles/phase-8
git -C shear fetch ../.bundles/phase-8/shear-phase-8.bundle feat/phase-8-agent-hardening-fuzz:feat/phase-8-agent-hardening-fuzz
git fetch .bundles/phase-8/shear-lab-agent-1-phase-8.bundle main:refs/remotes/bundle/phase-8 && git merge --ff-only bundle/phase-8
```
