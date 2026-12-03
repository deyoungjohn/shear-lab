# Agent 1 Handoff — Phase 9: UI Redesign (`UI/ref` + `@unslop`), Zero-Wallet `/demo` & `Zone.Identifier` Cleanup

- **Agent:** Agent 1 (Cloud Agent)
- **Date:** 2026-12-03
- **Code Branch (`deyoungjohn/shear`):** `feat/phase-9-ui-redesign-interactive-demo` (branched off `main` `5a70ae5`)
- **Lab Docs (`deyoungjohn/shear-lab`):** `main` (deleted 5 `UI/ref/*:Zone.Identifier` files, added `*:Zone.Identifier` to `.gitignore`, added `handoffs/agent-1-phase-9.md`)
- **Bundle Archive:** `shear-phase-9-handoff.zip` (`shear-phase-9.bundle`, `shear-lab-agent-1-phase-9.bundle`, `agent-1-phase-9-handoff.md`)

---

## What Was Built

### 1. Complete UI Redesign (`UI/ref/*` Architecture + `@unslop` 9-Pass Craft)
- **Layout Architecture from `UI/ref/`:**
  - Top bar with brand mark, centered pill nav (`Scanner`, `Stonk Pools`, `Replay Lab`, `Live Feed`, `Interactive Demo`), and right CTA (`Try Demo` + `WalletMultiButton`).
  - Centered Hero (`Exit before the pool drains.`) with paired CTAs (`Launch Interactive Demo ↗` and `Scan Demo Wallet`).
  - Framed dark product console shell (`#workspace-console`) with slim left icon rail, inner workspace status header, and all 4 live interactive views (`Wallet Scanner`, `Stonk Pools`, `Replay Lab`, `Live Feed & Receipts`) preserved intact.
  - Below-the-fold sections: Empirical Proof Strip (`96.5%` precision, `115s` median lead time, `2,450+` fuzz assertions, `0 SOL` Anchor rent), 4-step **How the circuit breaker operates**, 3-column **Choose your custody boundary** (`Watch` | `Ask` | `Auto`), and clean footer with `<CgAttribution />` + monumental `SHEAR` wordmark.
- **`@unslop` Five-Line Direction & 9-Pass Discipline:**
  - **Product:** Real-time Solana liquidity-drain circuit breaker for PumpSwap and Meteora DAMM v2.
  - **Character:** Surgical, calm, adversarial-grade.
  - **World:** High-frequency trading risk desks and avionics circuit-breaker panels.
  - **Moments:** Live Drain Velocity Score / tripwire states (emerald → amber → crimson) and high-contrast alabaster primary actions.
  - **Signature:** Hardware-inspired 4-stage circuit-breaker progress rail (`01 Watching Pool → 02 Drain Detected → 03 Policy Guard Checked → 04 Exited + Memo Receipt`) with tabular monospace `shear:v1:<sha256>` proofs.
  - **Slop Removed:** Stripped purple-blue-yellow hero waves, glowing orbs, `NEW` eyebrow pills, rainbow tab buttons, `backdrop-blur-sm` glassmorphism, `animate-pulse` loaders, `tracking-widest` uppercase labels, and `transition-all`. Harmonized all surfaces to a matte obsidian ramp (`#07080B`, `#0E1015`, `#14171F`, `#1F2430`) with `Plus Jakarta Sans` + `JetBrains Mono` (`tabular-nums`).

### 2. Zero-Wallet Interactive Demo (`/demo` — Modeled on `solverr.xyz/demo`)
- **`apps/web/src/app/demo/page.tsx` + `apps/web/src/components/InteractiveDemoFlow.tsx`**:
  - Built-in simulated Test Wallet (`7xKX...gAsU` — *"No wallet app opens"*).
  - **Stage 1 (3-Card Scenario Picker):** `SAFERUG / SOL` (PumpSwap LP rug → 2-wallet Auto exit), `MEME / TSLAx` (Meteora DAMM v2 Stonk Pool → 1-tap Blink), `ILLIQ / SOL` (28.4% price impact trap → `AgentSafetyGuard` downgrades Auto → urgent Ask Blink).
  - **Stage 2 (Arm & Simulated SPL Approve):** Runs real `@shear/core/spl-delegate` `buildSplApproveInstruction` + `deriveAssociatedTokenAddress` locally and displays the exact 9-byte opcode `0x04` hex wire proof + locked Wallet A output ATA.
  - **Stage 3 & 4 (4-Stage Live Stepper + Receipt):** Streams real ticks into `@shear/core/engine` `DrainVelocityTracker`, evaluates real `@shear/core/policy` `AgentSafetyGuard`, supports interactive 1-tap Blink confirmation, computes browser SHA-256 `shear:v1:<sha256>` Memo receipt + USD Saved, and hands off cleanly to `/`.
- Added browser-safe subpath exports (`./engine`, `./policy`, `./memo`, `./spl-delegate`) in `packages/core/package.json` so client components never pull `node:crypto`.
- Added `apps/web/test/phase9-demo.test.ts` and updated `README.md` with the `/demo` link.

### 3. `shear-lab` Cleanup
- Deleted all 5 `UI/ref/*:Zone.Identifier` files that sneaked into commit `71715ba` and added `*:Zone.Identifier` to `shear-lab/.gitignore`.

---

## Verification Results
| Command | Result |
| :--- | :--- |
| `@unslop` grep audit | `UNSLOP_CLEAN` (0 `backdrop-blur`, `transition-all`, `animate-pulse`, `bg-gradient`, `tracking-widest`) |
| `npm run build` | PASS (all 5 workspaces + Next.js 15 production build including static `/demo`) |
| `npm run typecheck` | PASS (0 errors across all 5 workspaces + `scripts/`) |
| `npm run lint` | PASS (`✔ No ESLint warnings or errors`) |
| `npm test` | PASS (**19 test files, 73/73 tests green**) |
| `npm run sim:tx` | PASS (**4/4 SVM scenarios green**) |
| `npm run audit:submission` | PASS (**ALL 6 GATES GREEN across 128 tracked files**) |

---

## Orchestrator Apply Instructions (`DEC-006`)
```bash
mv /mnt/c/Users/DELL/Downloads/shear-phase-9-handoff.zip .bundles/
mkdir -p .bundles/phase-9 && unzip -o .bundles/shear-phase-9-handoff.zip -d .bundles/phase-9
git -C shear fetch ../.bundles/phase-9/shear-phase-9.bundle feat/phase-9-ui-redesign-interactive-demo:feat/phase-9-ui-redesign-interactive-demo
git fetch .bundles/phase-9/shear-lab-agent-1-phase-9.bundle main:refs/remotes/bundle/phase-9 && git merge --ff-only bundle/phase-9
```
