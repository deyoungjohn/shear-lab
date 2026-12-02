# MEMORY.md — Permanent Project Memory Log

> **Append-only operational memory for all Shear agents.**  
> Read this before starting any task. Append a structured entry after every completed phase, PR, bug fix, or architectural change.

---

## Project Snapshot
- **Product:** Shear — Real-time liquidity-drain circuit breaker & autonomous exit engine for Solana PumpSwap & Meteora DAMM v2.
- **Public Code Repo:** `https://github.com/deyoungjohn/shear` (default branch: `main`, Orchestrator-only merges)
- **Private Lab Repo:** `https://github.com/deyoungjohn/shear-lab` (default branch: `main`, agents push doc/memory/handoff updates directly)
- **Current Phase:** Phase 0 complete; Phase 1 (`Agent 1`) queued.

## Key Interfaces & Contracts
*(Populated as phases merge into `shear` `main`)*
- `packages/cg`: *Pending Phase 1*
- `packages/core`: *Pending Phase 1 / Phase 4*
- `packages/db`: *Pending Phase 2*
- `apps/worker`: *Pending Phase 3*
- `apps/web`: *Pending Phase 1–6*

---

## Chronological Log

### 2026-12-02 — Phase 0: Workspace, Governance & Build Plan Initialized (Orchestrator)
- **Repos:** `deyoungjohn/shear-lab` (private) & `deyoungjohn/shear` (public)
- **Summary:**
  - Read `shear_product_blueprint.md` and established the 7-phase build plan in `BUILD_PLAN.md`.
  - Created `AGENTS.md` with hard rules (Rule 1: only Orchestrator pushes to `shear` `main`; agents branch + PR; agents may push docs directly to `shear-lab` `main`).
  - Created `ORCHESTRATOR.md` with initial ADRs (`DEC-001` through `DEC-005`).
  - Created `MEMORY.md` and `FRICTION_LOG.md` (pre-seeded with verified CoinGecko/Solana API constraints).
  - Configured `shear-lab/.gitignore` to ignore the nested `shear/` repository.
  - Set default branch to `main` and removed `master` on both repositories.
  - Authored `prompts/agent-1.md` for Cloud Agent 1 (Phase 1: monorepo scaffold, `packages/cg`, Day 1 latency spike script).
- **Next:** Dispatch Cloud Agent 1 with `prompts/agent-1.md`.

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
