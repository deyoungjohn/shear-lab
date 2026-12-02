# AGENTS.md — Hard Rules for All Shear Build Agents

This file defines **non-negotiable rules** for every agent working on **Shear** across `deyoungjohn/shear-lab` (private docs/ops repo) and `deyoungjohn/shear` (public code repo). Violations will result in PR rejection.

---

## Rule 1 — `shear` Main Branch Is Orchestrator-Only (HARD RULE)
- **ONLY the Orchestrator may push to `main` on `deyoungjohn/shear`.**
- All other agents MUST create a descriptive branch off `main` (e.g., `feat/phase-1-scaffold-cg-spike`, `fix/ws-reconnect`, `chore/docs-update`).
- **Cloud Agent Bundle Handoff (`DEC-006`):** Because cloud agents cannot push directly to GitHub, commit your work on your feature branch and export a git bundle (`git bundle create shear-<phase>.bundle main..HEAD`) inside a handoff zip along with your `shear-lab` bundle and `<agent>-handoff.md`. The Orchestrator will apply your bundle in a dedicated git worktree, review & verify it, push the branch, open the PR, and merge to `main`.
- **Never** push directly to `shear` `main`, **never** merge your own PR, and **never** force-push shared branches.

## Rule 2 — `shear-lab` Docs & Bundle Updates
- `deyoungjohn/shear-lab` is the coordination repo for blueprints, plans, prompts, handoffs, decisions, and memory.
- Local agents with push access may push directly to `main` on `shear-lab` (always `git pull --rebase origin main` first). Cloud agents without push access must commit their `MEMORY.md`, `FRICTION_LOG.md`, and `handoffs/<agent>.md` changes locally on `main` and export `shear-lab-<agent>.bundle` (`git bundle create shear-lab-<agent>.bundle origin/main..HEAD`) in the handoff zip.
- **Never** modify `AGENTS.md` or `ORCHESTRATOR.md` (Orchestrator-only governance files).
- **Never** commit application source code or secrets into `shear-lab`.

## Rule 3 — Zero Secrets & Server-Only API Keys
- **NEVER** commit API keys, RPC secrets, wallet private keys, seed phrases, or `.env` files to either repository.
- `CG_PRO_API_KEY` MUST stay **strictly server-side** (never in `NEXT_PUBLIC_*`, client components, or browser network calls).
- Every new environment variable must be documented in `shear/.env.example` with a placeholder value.
- All PRs must be clean under secret scanning (`gitleaks`).

## Rule 4 — Verified CoinGecko API Constraints
Every integration with the CoinGecko API MUST obey these verified constraints:
1. **`liquidity_events` DEX Gate:** `GET /onchain/networks/solana/pools/{pool}/liquidity_events` supports **ONLY `pumpswap` and `meteora-damm-v2`** on Solana. Calling it on any other DEX returns HTTP 400. Enforce this gate in code (`packages/cg`) and never bypass it.
2. **No `checks=no_honeypot` on Solana Megafilter:** `GET /onchain/pools/megafilter` does NOT support `checks=no_honeypot` for Solana. Always omit it and read `is_honeypot` from Token Info instead.
3. **Credit Budget Hygiene (500,000 calls/mo, 500 RPM, 10 WS, 100 subs/channel):**
   - Route ALL CoinGecko REST calls through `packages/cg` (with Redis caching and token-bucket rate limiting).
   - Poll `/key` every 10 minutes to track monthly credit consumption.
   - Poll `liquidity_events` **reactively only** (when `G1` reserve `r` drops >5% or Drain Velocity Score ≥20) — never on a blind tight interval.
4. **Mandatory Attribution:** Every UI screen displaying CoinGecko data MUST render visible **"Data by CoinGecko API"** attribution (`<CgAttribution />`).

## Rule 5 — Deterministic Risk Engine (No LLM Trade Decisions)
- All `WARN` (score ≥40) and `EXIT` (score ≥70 or Hard Tripwire A ≥30% LP removed) decisions MUST be **100% deterministic, reproducible, and auditable** in `packages/core`.
- The LLM is strictly limited to writing a 1–2 sentence plain-English incident rationale for the UI/Telegram alert card. It must **never** compute scores, override tripwires, or decide whether to execute a trade.

## Rule 6 — Mandatory Read-Before-Work & Update-After-Work
1. **Before writing code**, read from `shear-lab` (`main`):
   - `AGENTS.md`
   - `ORCHESTRATOR.md`
   - `BUILD_PLAN.md`
   - `MEMORY.md`
   - `FRICTION_LOG.md`
   - Your assigned prompt in `prompts/`
2. **Before finishing your task**, update `shear-lab` (`main`):
   - Append a concise entry to `MEMORY.md` summarizing changes, PR URL, exported interfaces, and any key decisions.
   - Log every bug, wrong assumption, API surprise, or workaround (and its fix) in `FRICTION_LOG.md`.
   - Write a handoff file at `handoffs/<your-agent-name>.md` covering: what was built, PR link, verification results, known gaps, and next-agent notes.

## Rule 7 — Verify Everything Before Opening a PR
- Run typecheck, lint, unit tests, and build before pushing your branch and opening a PR.
- Include exact commands run and their results in the PR description and handoff file.
- Never claim a check passed without actually running it.

## Rule 8 — Strict Scope Discipline
- Implement only what is specified in your phase prompt.
- If you hit an architectural ambiguity, missing credential, or out-of-scope bug, document it in `FRICTION_LOG.md` and your handoff for the Orchestrator instead of silently rewriting unrelated modules.
