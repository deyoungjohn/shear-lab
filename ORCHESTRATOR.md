# ORCHESTRATOR.md — Orchestrator Decision Log

> **Orchestrator Rules (Mandatory):**
> 1. **Always Write the Next Prompt:** You must always write the next prompt for the next agent(s) without asking (immediately upon completing/merging a phase).
> 2. **Prompt Handoff Nudge:** After writing any agent prompt, always provide a short, copy-pasteable nudge in chat so the user can immediately dispatch the agent.
> 3. **Move (Never Copy) Handoff Bundles:** Always `mv` handoff zips from `/mnt/c/Users/DELL/Downloads` into `shear-lab/.bundles/` (never `cp`) so the user's Downloads folder stays uncluttered.

> **Maintained exclusively by the Orchestrator.**  
> Records architectural, product, process, and scope decisions made throughout the Shear build (Dec 2 – Dec 15, 2026). Agents must read this file before starting work and treat all `ACTIVE` decisions as binding.

---

## Current Build State
- **Active Phase:** **All 8 Phases Complete & Merged** (`PR #1`–`PR #8`, `shear` `main` at `4876bab`, **71/71** tests + 2,450+ fuzz assertions + 4/4 SVM sim + 6/6 audit gates) → Ready for **AWS Lightsail Deployment (`https://shear.incepture.dev`), Live Mainnet Demo & Superteam Earn Submission**
- **Selected Hackathon Track:** **`AI Agents`** *(confirmed after Dec 3 live benchmark — see `DEC-007`: ~4.9s p50 WS latency supports autonomous Drain Velocity monitoring + grounded rationales + Ask/Auto exits, while emphasizing Replay Lab calibration and pre-emptive risk cards rather than sub-second MEV frontrunning)*
- **Target Submission Deadline:** December 15, 2026, 23:59 UTC (Superteam Earn — Long Tail Hackathon)

---

## Decision Log

### DEC-001 — Dual-Repository Topology
- **Date:** 2026-12-02
- **Status:** ACTIVE
- **Decision:** Separate coordination/internal docs from public product code:
  - `deyoungjohn/shear-lab` (**private**): Blueprint, `AGENTS.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `prompts/`, `handoffs/`.
  - `deyoungjohn/shear` (**public**): All application code, scripts, tests, `.env.example`, and hackathon README.
  - Locally, `shear/` is cloned inside `shear-lab/` and explicitly ignored in `shear-lab/.gitignore`.
- **Rationale:** Keeps internal agent orchestration, prompts, and friction logs private while maintaining a clean, judge-ready public repository for Long Tail submission.

### DEC-002 — Branching & Merge Policy
- **Date:** 2026-12-02
- **Status:** ACTIVE
- **Decision:**
  - Default branch for both repos is `main`; `master` is deleted locally and remotely.
  - On `deyoungjohn/shear`, **only the Orchestrator pushes to `main`**. All build agents push to feature branches and open PRs for Orchestrator review/merge.
  - On `deyoungjohn/shear-lab`, agents may push directly to `main` (with `git pull --rebase`) for docs, memory, friction logs, and handoffs.
- **Rationale:** Enforces code quality, secret hygiene, and architectural coherence on the public repo while keeping doc handoffs low-friction.

### DEC-003 — Monorepo Structure & Package Manager (`shear`)
- **Date:** 2026-12-02
- **Status:** ACTIVE
- **Decision:** Structure `deyoungjohn/shear` as a TypeScript monorepo using **npm workspaces** (zero external package-manager bootstrap issues for cloud agents):
  - `apps/web` — Next.js 15 (App Router) + Tailwind CSS + shadcn/ui + `@solana/wallet-adapter` + Solana Actions/Blinks API routes
  - `apps/worker` — Long-running Node/TypeScript service (Fly.io / Railway) holding CoinGecko WS connections (`G1`, `G2`, `G5`) and reactive `liquidity_events` poller
  - `packages/cg` — Server-only CoinGecko Analyst API client (REST + WS types, Redis caching, token-bucket rate limiter, `/key` budget monitor, strict DEX gating) + `<CgAttribution />` component
  - `packages/core` — Pure TypeScript Deterministic Drain Velocity Score engine, receipt schema + SHA-256 hashing, shared domain types
  - `packages/db` — Drizzle ORM schema & Postgres client (Neon/Supabase)
  - `scripts/` — Standalone spikes, Replay Lab ingestion, and QA utilities (e.g., `spike-latency.ts`)
- **Rationale:** Single clean public repo as recommended in the blueprint, with strict separation between server-only CoinGecko code, pure deterministic risk math, and long-running worker logic.

### DEC-004 — Shared Deterministic Risk Engine (`packages/core`)
- **Date:** 2026-12-02
- **Status:** ACTIVE
- **Decision:** The Drain Velocity Score engine must be implemented as pure, deterministic, side-effect-free TypeScript functions in `packages/core`, consumed identically by both `apps/worker` (live protection) and `apps/web` / Replay Lab (historical 60-token calibration).
- **Rationale:** Guarantees that Replay Lab precision/recall metrics reflect the exact live engine running in production, and prevents any LLM drift in exit decisions.

### DEC-005 — Cloud Agent Handling of Missing Live API Keys
- **Date:** 2026-12-02
- **Status:** ACTIVE
- **Decision:** Cloud agents without `CG_PRO_API_KEY` in their environment must write full unit/integration tests with realistic mocked payloads and make live spike/ingestion scripts runnable via env vars. If `CG_PRO_API_KEY` IS present in their environment, they should execute the live benchmark and record results in `MEMORY.md` / handoff.
- **Rationale:** Prevents cloud agents from blocking on local secrets while keeping live verification one command away for the Orchestrator.

### DEC-006 — Cloud Agent Git Bundle & Per-Agent Worktree Workflow
- **Date:** 2026-12-02
- **Status:** ACTIVE
- **Decision:** Because cloud agents cannot push to GitHub (even with both repos public), every cloud agent MUST package its work as git bundles in a handoff zip (`shear-<phase>.bundle` for its feature branch on `deyoungjohn/shear`, `shear-lab-<agent>.bundle` for doc updates on `deyoungjohn/shear-lab`, plus `<agent>-handoff.md`). Upon user nudge (no chat upload needed), the Orchestrator:
  1. Moves (`mv`, never `cp`) the downloaded handoff zip from Windows Downloads (`/mnt/c/Users/DELL/Downloads`) into `shear-lab/.bundles/` (ignored by `.gitignore`) so Windows Downloads stays uncluttered.
  2. Creates a dedicated git worktree at `shear-lab/.worktrees/<agent>` off `deyoungjohn/shear` (ignored by `shear-lab/.gitignore`).
  3. Fetches and checks out the agent's feature branch from the bundle into that worktree.
  4. Reviews the code and runs full verification (`npm ci`, `build`, `typecheck`, `lint`, `test`, secret scan).
  5. Pushes the feature branch, opens a Pull Request against `deyoungjohn/shear` `main`, and merges it once verified.
  6. Applies the `shear-lab` doc bundle to `shear-lab` `main` and pushes.
- **Rationale:** Gives every cloud agent an isolated, clean review worktree while keeping `deyoungjohn/shear` `main` strictly Orchestrator-gated via real GitHub PRs.
- **Note on `DEC-001`:** `deyoungjohn/shear-lab` was made public on 2026-12-02 so cloud agents can attach it cleanly; Rule 3 (zero secrets in either repo) remains strictly enforced.

### DEC-007 — Live CoinGecko Latency Benchmark & Track Finalization (`AI Agents`)
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Live Benchmark Results (`npm run spike:latency -- --duration-sec 60`):**
  - **Pools tested:** PumpSwap (`8PiW2VViJ6pP3My6xWMi55cBf6Xu5oCr6EKLiW1ZKTKF`) & Meteora DAMM v2 (`2HdjwNbui8URfyiXqtFHpuRDgf7B779oU7g1dAdqnu31`)
  - **WS `OnchainTrade (G2)` (`n = 4` trades in 60s):** `min = 3,164 ms`, **`p50 = 4,929 ms`**, `p95/max = 106,229 ms` (1 outlier — likely initial subscribe backfill or delayed index), `mean = 31,138 ms`.
  - **REST `liquidity_events`:** PumpSwap `466 ms` (HTTP 200 OK), Meteora DAMM v2 `440 ms` (HTTP 200 OK).
- **Decision:**
  1. Finalize hackathon submission track as **`AI Agents`** (single track per Long Tail rules).
  2. Position Shear around **multi-minute liquidity drains (~4.9s median WS arrival + ~450ms reactive `liquidity_events` checks)**, leaning heavily on **Replay Lab empirical calibration**, **developer-history/serial-rugger risk cards**, **1-tap Ask-mode Solana Blinks**, and **policy-bounded Auto exits** — never claiming sub-second Jito MEV frontrunning (per Blueprint Section 8 & 9).
  3. Note for Phase 6 / QA: filter out stale initial WS backfill trades (`Date.now() - tradeTs > 60s`) or test on higher-volume pools for cleaner p95 telemetry.
  4. **Run 2 Confirmation (2026-12-03T10:54:49Z — Top 24h-Volume Pools):** PumpSwap `7MskNN9iH4aLjgGF1bNPcfDaCLKbbkfLbgLyj5AeorHV` returned **4 real LP-remove events** (`1,188 ms`) and Meteora DAMM v2 `EDJdCNijPJwEL28mHWQteNDoRC1RfZG1iqB5XezW9bp7` returned **2 real LP-remove events** (`536 ms`). Also confirmed `FL-011`: CoinGecko WS pushes the last historical trade snapshot on `set_pools` subscribe (explaining Run 1's single 106s outlier, meaning the 3 live trades in Run 1 actually arrived in **3.16s–4.93s**!). Phase 6 includes a pre-subscription snapshot filter in `apps/worker` & `scripts/spike-latency.ts`.

### DEC-008 — Mandatory Solana Mainnet Deployment (Zero Custom Anchor Program)
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Shear targets **Solana Mainnet exclusively** (per Long Tail hackathon guidance, since CoinGecko Onchain API operates on mainnet, not devnet) with **zero custom Anchor program deployment**:
  - Swaps use mainnet **Jupiter Swap API** (`USDC` / `SOL`).
  - `Ask` exits use mainnet **Solana Actions / Blinks** (`solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp`).
  - `Auto` exits use native mainnet **SPL Token `Approve` delegation** (zero custom program rent).
  - Verifiable incident receipts use the mainnet **Solana Memo Program** (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`) attaching `shear:v1:<64-char-sha256>` (~0.000005 SOL base tx fee, zero rent-exempt account storage, permanently verifiable on Solscan).
- **Rationale:** Avoids ~1.5–3+ SOL in mainnet Anchor program executable rent while remaining 100% mainnet-native, verifiable, and sub-cent per exit.

### DEC-009 — Production Hosting on AWS Lightsail + `https://shear.incepture.dev`
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Host Shear's production stack on the user's existing **AWS Lightsail server (4GB RAM / 80GB SSD)** under custom HTTPS domain **`https://shear.incepture.dev`**:
  - **`apps/web`** (Next.js 15) + **`apps/worker`** (always-on CoinGecko WS & reactive LP poller) + **PostgreSQL** co-located on Lightsail behind HTTPS reverse proxy (Caddy/Nginx with Let's Encrypt TLS).
  - **Upstash Redis** free tier (or Redis REST) for `@shear/cg` TTL caching and worker→web SSE event bus.
  - `NEXT_PUBLIC_APP_URL=https://shear.incepture.dev` for Solana Actions / Blinks (`/actions.json`, `/api/actions/exit/[pool]`).
- **Rationale:** Zero extra hosting cost, zero serverless SSE timeouts, sub-millisecond DB access between web and worker, and a clean custom HTTPS domain required for Phantom/Solflare/dial.to Blinks.

### DEC-010 — Phase 8: True Two-Wallet SPL `Approve` Delegation, Policy Hardening & Fuzz/SVM Battle-Testing
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Add Phase 8 (`feat/phase-8-agent-hardening-fuzz`, Agent 1) to strengthen Shear's `AI Agents` track UVP before final mainnet demo:
  1. True two-wallet SPL Token `Approve` / `Revoke` delegation (User Wallet A keeps tokens; Agent Wallet B holds ~0.01 SOL gas only; proceeds return strictly to Wallet A's `USDC`/`SOL` ATA).
  2. Defense-in-depth autonomous agent guardrails (`AgentSafetyGuard`: idempotency, per-guard cooldown, global hourly circuit breaker, price-impact circuit breaker with `Ask` Blink downgrade, emergency kill switch).
  3. Adversarial property/fuzz testing (`fast-check` + Vitest) and local SVM transaction simulation (`litesvm` or `@solana/web3.js` byte/instruction verification), with findings published in `README.md`.
- **Rationale:** Directly answers the `AI Agents` judging lens (*"does it act reliably on its own, and are its answers grounded in data?"*) with empirical adversarial hardening and non-custodial delegation proof.
