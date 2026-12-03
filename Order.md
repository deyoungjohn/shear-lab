# Order.md — Multi-Agent Orchestration Playbook

> **Reusable operating manual for Orchestrator-led multi-agent builds.**  
> Battle-tested on **Shear** (8 phases, 8 PRs, 71 tests + 2,450+ fuzz assertions, 0 merge conflicts, 0 leaked secrets). Hand this file directly to the Orchestrator of any new project to replicate the exact workflow.

---

## 1. Core Architecture: Dual-Repo Topology

Separate **internal coordination** from **production code** into two git repositories:

| Repo | Visibility | Purpose | Who Pushes to `main`? |
| :--- | :--- | :--- | :--- |
| **`<project>-lab`** | Private *(or public without secrets if cloud agents must attach it)* | Blueprint, `AGENTS.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `prompts/`, `handoffs/` | Orchestrator (and local agents via `pull --rebase`; cloud agents via bundle) |
| **`<project>`** | Public or Private | Application source code, tests, scripts, `.env.example`, `README.md`, deployment configs | **Orchestrator ONLY (via reviewed PRs)** |

### Local Workspace Layout
```text
<project>-lab/
├── .gitignore                 # MUST ignore <project>/, .worktrees/, .bundles/, .env*
├── AGENTS.md                  # Hard, non-negotiable rules for all build agents
├── ORCHESTRATOR.md            # Orchestrator standing rules + Decision Log (DEC-XXX)
├── BUILD_PLAN.md              # Phased roadmap with branches, deliverables & exit gates
├── MEMORY.md                  # Permanent append-only project memory & exported contracts
├── FRICTION_LOG.md            # Bugs, wrong assumptions, API quirks & fixes (FL-XXX)
├── Order.md                   # This orchestration playbook
├── <blueprint>.md             # Source product/technical blueprint
├── prompts/                   # Per-phase agent prompts (e.g., agent-1-phase-1.md)
├── handoffs/                  # Per-phase handoff reports (e.g., agent-1-phase-1.md)
├── .bundles/                  # Gitignored; moved handoff zips per phase (phase-1/, phase-2/...)
├── .worktrees/                # Gitignored; dedicated git worktree per agent/phase review
└── <project>/                 # Nested code repo (tracked separately, ignored by lab .gitignore)
```

**Branch Standard:** Both repositories use **`main`** as the default branch; delete `master` locally and remotely on Day 0.

---

## 2. Hard Governance Rules (`AGENTS.md`)

Every build agent MUST obey these rules (violations = PR rejection):

1. **`<project>` `main` Is Orchestrator-Only:** Build agents NEVER push to or merge into `<project>` `main`. Every phase is built on a descriptive feature branch (`feat/phase-N-...`, `fix/...`, `chore/...`).
2. **Governance Files Are Orchestrator-Only:** Build agents NEVER edit `AGENTS.md` or `ORCHESTRATOR.md`.
3. **Zero Secrets:** NEVER commit `.env`, API keys, private keys, or seed phrases to either repo. Every new env var must be added to `.env.example` with a placeholder value. Server-only secrets must never appear in `NEXT_PUBLIC_*` or client components.
4. **Mandatory Read-Before-Work:** Before writing code, every agent reads `AGENTS.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, and its assigned file in `prompts/`.
5. **Mandatory Update-After-Work:** Before finishing, every agent updates `MEMORY.md`, logs every bug/quirk/wrong assumption in `FRICTION_LOG.md`, and writes `handoffs/<agent>-phase-<N>.md`.
6. **Verify Before Handoff:** Run install, build, typecheck, lint, and tests locally before packaging a bundle or opening a PR. Report exact commands and outputs.
7. **Strict Scope Discipline:** Implement ONLY what is specified in the assigned phase prompt. Log out-of-scope discoveries in `FRICTION_LOG.md` instead of silently rewriting unrelated modules.

---

## 3. Mandatory Orchestrator Standing Rules (`ORCHESTRATOR.md`)

Pin these 4 operational rules at the very top of `ORCHESTRATOR.md`:

1. **Always Write the Next Prompt Automatically:** Immediately upon merging a phase PR, author the next phase prompt in `prompts/` and push to `<project>-lab` `main` without waiting to be asked.
2. **Always Provide a Copy-Paste Nudge:** Right after writing any agent prompt, output a short, copy-pasteable nudge block in chat so the user can dispatch the agent in one paste.
3. **Move (Never Copy) Handoff Bundles:** When cloud agents cannot push to GitHub, the user downloads the handoff zip to Windows Downloads (`/mnt/c/Users/<USER>/Downloads`) and nudges the Orchestrator. Always **`mv`** (never `cp`) the zip into `<project>-lab/.bundles/phase-<N>/` so the Downloads folder never gets cluttered.
4. **Dedicated Git Worktree Per Agent/Phase:** Never apply an agent's bundle directly onto your main working tree. Fetch the bundle into a feature branch and check it out in a dedicated worktree (`<project>-lab/.worktrees/<agent>-phase-<N>`), review and verify everything there, then push, open a real GitHub PR, and merge to `main`.

---

## 4. The Phase Execution Loop (Cloud Agent + Bundle Handoff)

```mermaid
flowchart LR
  O1["Orchestrator writes\nprompts/agent-X-phase-N.md\n+ chat nudge"] --> A1["Cloud Agent reads lab docs\n& builds on feat/phase-N"]
  A1 --> A2["Agent runs build/lint/test\n& exports handoff .zip\n(2 git bundles + handoff.md)"]
  A2 --> U["User downloads .zip\n& nudges Orchestrator"]
  U --> O2["Orchestrator mv's .zip -> .bundles/\n& checks out .worktrees/phase-N"]
  O2 --> O3["Orchestrator reviews code,\nruns full verification & secret scan"]
  O3 --> O4["Orchestrator pushes branch,\nopens PR, merges to main\n& fast-forwards lab docs"]
  O4 --> O1
```

### Step-by-Step Orchestrator Checklist Per Phase

1. **Ingest Bundle (Move, Don't Copy):**
   ```bash
   mkdir -p .bundles/phase-N
   mv /mnt/c/Users/<USER>/Downloads/<project>-phase-N-handoff.zip .bundles/phase-N/
   unzip -o .bundles/phase-N/<project>-phase-N-handoff.zip -d .bundles/phase-N/
   git -C <project> bundle verify .bundles/phase-N/<project>-phase-N.bundle
   git bundle verify .bundles/phase-N/<project>-lab-agent-X-phase-N.bundle
   ```
2. **Create Dedicated Review Worktree:**
   ```bash
   cd <project>
   git fetch ../.bundles/phase-N/<project>-phase-N.bundle HEAD:refs/heads/feat/phase-N-<slug>
   git worktree add ../.worktrees/agent-X-phase-N feat/phase-N-<slug>
   ```
3. **Fast Verification in Worktree:**
   - **Speed Tip:** If `package-lock.json` is unchanged from the prior worktree, hardlink `node_modules` (`cp -al ../.worktrees/prev/node_modules ./node_modules`) to skip multi-minute `npm ci` runs; otherwise run `npm install --prefer-offline` (or `npm ci`).
   - Run secret scan (`git grep` for key patterns), `build`, `typecheck`, `lint`, `test`, and any phase-specific CLI checks.
   - Review critical files against `AGENTS.md` and `ORCHESTRATOR.md` decisions.
4. **Push, Open PR & Merge:**
   ```bash
   cd ../.worktrees/agent-X-phase-N
   git push -u origin feat/phase-N-<slug>
   PR_URL=$(gh pr create --repo <owner>/<project> --base main --head feat/phase-N-<slug> --title "..." --body "...")
   gh pr merge "$PR_URL" --repo <owner>/<project> --merge
   git -C ../../<project> fetch origin && git -C ../../<project> merge --ff-only origin/main
   ```
5. **Merge Lab Docs Bundle & Dispatch Next Phase:**
   ```bash
   cd <project>-lab
   git fetch .bundles/phase-N/<project>-lab-agent-X-phase-N.bundle HEAD:refs/remotes/bundle/phase-N
   git merge --no-edit refs/remotes/bundle/phase-N
   git update-ref -d refs/remotes/bundle/phase-N
   ```
   - Append Orchestrator merge confirmation (PR URL + merge SHA) to `MEMORY.md` and update `ORCHESTRATOR.md` (`Current Build State`).
   - Write `prompts/agent-X-phase-(N+1).md`, commit & push to `<project>-lab` `main`, and post the copy-pasteable nudge in chat.

---

## 5. Cloud Agent Bundle Export Contract

Include this exact block at the bottom of every cloud agent prompt:

```markdown
## Cloud Agent Bundle Handoff Protocol
1. **In `<owner>/<project>`:**
   - Commit cleanly on `<branch-name>` (branched off latest `main` `<base-sha>`).
   - Export bundle: `git bundle create <project>-phase-N.bundle main..HEAD`
2. **In `<owner>/<project>-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/<agent>-phase-N.md`).
   - Export bundle: `git bundle create <project>-lab-<agent>-phase-N.bundle origin/main..HEAD`
3. Package `<project>-phase-N.bundle`, `<project>-lab-<agent>-phase-N.bundle`, and `<agent>-phase-N-handoff.md` into `<project>-phase-N-handoff.zip`.
```

---

## 6. Standard File Templates

### Decision Record (`ORCHESTRATOR.md`)
```markdown
### DEC-XXX — Short Decision Title
- **Date:** YYYY-MM-DD
- **Status:** ACTIVE | SUPERSEDED
- **Decision:** Clear, binding statement of what was decided.
- **Rationale:** Why this choice was made and what tradeoffs were accepted.
```

### Memory Log Entry (`MEMORY.md`)
```markdown
### YYYY-MM-DD — Phase N: Title (Agent / Orchestrator)
- **PR / Commit:** <PR URL or commit hash>
- **Summary:** What was built, new exported interfaces, schema/env changes.
- **Verification:** Exact commands run and test/build counts.
- **Next:** What the next phase or agent needs to know.
```

### Friction Log Entry (`FRICTION_LOG.md`)
```markdown
### FL-XXX — Short Descriptive Title
- **Date / Agent:** YYYY-MM-DD / <Agent>
- **Category:** Bug | Wrong Assumption | API Quirk | Tooling | Env
- **Symptom / Wrong Assumption:** What failed or what we assumed incorrectly.
- **Root Cause:** Why it happened.
- **Fix / Guardrail:** Exact fix applied and how to prevent recurrence.
```

### Copy-Paste Nudge Template (Chat)
```text
Phase <N-1> PR #<N-1> is merged into `<owner>/<project>` `main` (`<sha>`). Pull latest `<owner>/<project>-lab` (`main`) and `<owner>/<project>` (`main`), read `prompts/<agent>-phase-<N>.md`, and implement Phase <N> (<1-line summary>) on branch `<branch>`. Verify build/typecheck/lint/tests, update `MEMORY.md`, `FRICTION_LOG.md`, and `handoffs/<agent>-phase-<N>.md` on `<project>-lab` `main`, and export `<project>-phase-<N>-handoff.zip` containing `<project>-phase-<N>.bundle`, `<project>-lab-<agent>-phase-<N>.bundle`, and `<agent>-phase-<N>-handoff.md`.
```

---

## 7. Quick-Start Bootstrap Prompt for a New Project's Orchestrator

Paste this to the Orchestrator of any new project along with `Order.md` and your project blueprint:

```text
Read `Order.md` and our product blueprint. Bootstrap this project using the exact multi-agent orchestration format in `Order.md`:
1. Set default branch to `main` and delete `master` on both `<project>-lab` and `<project>`.
2. Ignore `<project>/`, `.worktrees/`, `.bundles/`, and `.env*` in `<project>-lab/.gitignore`.
3. Create `AGENTS.md`, `ORCHESTRATOR.md` (with all 4 standing rules + initial ADRs), `BUILD_PLAN.md` (phased from the blueprint), `MEMORY.md`, and `FRICTION_LOG.md`.
4. Write `prompts/agent-1-phase-1.md`, push both repos on `main`, and give me the copy-pasteable nudge for Agent 1.
```
