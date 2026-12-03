# FRICTION_LOG.md — Bugs, Wrong Assumptions & Fixes

> **Every agent MUST log bugs, wrong assumptions, API quirks, tooling failures, and their resolutions here.**  
> This prevents downstream agents from repeating the same mistakes.

---

## Pre-Seeded Known Constraints (Verified Dec 2, 2026)

### FL-001 — CoinGecko `liquidity_events` Returns HTTP 400 on Non-Supported Solana DEXes
- **Category:** External API Constraint
- **Wrong Assumption:** Assuming `/onchain/networks/solana/pools/{pool}/liquidity_events` works for all Solana DEXes (Raydium, Orca, Meteora DLMM, etc.).
- **Reality:** Only **`pumpswap`** and **`meteora-damm-v2`** are supported on Solana (history begins May 2026). All other DEXes return **HTTP 400**.
- **Fix / Guardrail:** Hard-gate `getLiquidityEvents()` in `packages/cg` to allow only `pumpswap` and `meteora-damm-v2`, throwing a typed `UnsupportedDexError` before any network call. Fall back to `G1`/`G2`/`G5` WS signals for other DEXes.

### FL-002 — CoinGecko `megafilter` `checks=no_honeypot` Unsupported on Solana
- **Category:** External API Constraint
- **Wrong Assumption:** Passing `checks=no_honeypot` to `/onchain/pools/megafilter` for Solana stonk-pool discovery.
- **Reality:** `checks=no_honeypot` is **not supported for Solana** on `/onchain/pools/megafilter`.
- **Fix / Guardrail:** Omit `checks=no_honeypot` from Solana megafilter requests and read `is_honeypot` from `GET /onchain/networks/solana/tokens/{addr}/info` instead.

### FL-003 — Nested `shear/` Directory Inside `shear-lab/`
- **Category:** Workspace / Git
- **Wrong Assumption:** Running `git add .` in `shear-lab` without ignoring `shear/` would stage `shear/` as an unintended gitlink/embedded repo.
- **Fix / Guardrail:** Added `shear/` to `shear-lab/.gitignore` during Phase 0 setup.

### FL-004 — `deyoungjohn/shear-lab` Changed from Private to Public for Cloud Agent Attachment
- **Date / Agent:** 2026-12-02 / Agent 1
- **Category:** Env
- **Symptom / Wrong Assumption:** `DEC-001` specified `deyoungjohn/shear-lab` as a private repo, but the user had to make `shear-lab` public in order to attach it to the cloud agent chat session.
- **Root Cause:** Cloud chat repository import required `shear-lab` to be public.
- **Fix / Guardrail:** Communicated explicitly to Orchestrator in `MEMORY.md` and `handoffs/agent-1.md`. Treat `shear-lab` with the same zero-secrets hygiene as `shear` (already required by Rule 3), and Orchestrator should decide whether to update `DEC-001` or flip `shear-lab` back to private after cloud agent phases finish.

### FL-005 — Cloud Sandbox Has No GitHub Push Credentials (`gh` / PAT / SSH) or `CG_PRO_API_KEY`
- **Date / Agent:** 2026-12-02 / Agent 1
- **Category:** Tooling
- **Symptom / Wrong Assumption:** `prompts/agent-1.md` assumed the cloud agent could run `git push`, open a GitHub PR, and push directly to `shear-lab` `main`.
- **Root Cause:** The Gemini GitHub Connector only attaches read-only repo ZIP snapshots to chat; it does not inject `gh` CLI, SSH keys, or GitHub OAuth write tokens into the sandbox shell. `CG_PRO_API_KEY` is also not injected.
- **Fix / Guardrail:** Cloned both public repos over HTTPS, committed all verified changes cleanly on `feat/phase-1-scaffold-cg-spike` (`shear`) and `main` (`shear-lab`), and exported git bundles (`shear-phase-1.bundle`, `shear-lab-agent-1.bundle`) so the user/Orchestrator can push and open the PR with two commands. Followed `DEC-005` for missing `CG_PRO_API_KEY`.

### FL-006 — Node 18.20.4 Engine Warnings & Next.js 15 `next lint` Deprecation Notice
- **Date / Agent:** 2026-12-02 / Agent 1
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Cloud sandbox runs Node `v18.20.4` / npm `9.2.0`; transitive deps (`minimatch@11`, `eslint-visitor-keys@5`) emit `EBADENGINE` warnings and Next 15.5.29 prints a `next lint` deprecation notice.
- **Root Cause:** Sandbox Node runtime is 18.20.4 while newer transitive packages target Node 20+.
- **Fix / Guardrail:** `npm install`, `npm run build`, `npm run typecheck`, `npm run lint`, and `npm test` all succeed cleanly on Node 18.20.4. Downstream agents on Node 20+ will not see `EBADENGINE` warnings; if upgrading to Next 16 later, migrate `next lint` to ESLint CLI.

### FL-007 — `@solana/wallet-adapter-wallets` Hoisted `react-dom@16.14.0` Under React 19
- **Date / Agent:** 2026-12-02 / Agent 1 (Phase 2)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Installing `@solana/wallet-adapter-wallets` alongside Next.js 15 + React 19 caused `next build` to fail with `Module not found: Can't resolve 'react-dom/client'`.
- **Root Cause:** Transitive wallet adapter dependencies (`@keystonehq/sdk` -> `react-modal`) declare older React peer ranges, causing npm workspaces to hoist `react-dom@16.14.0` into root `node_modules/`.
- **Fix / Guardrail:** Added `"overrides": { "react": "^19.0.0", "react-dom": "^19.0.0" }` to root `package.json` and regenerated `package-lock.json`. Keep this override in root `package.json` for all future phases.

### FL-008 — Upstash Redis REST Ring Buffer Chosen Over Raw Redis TCP Pub/Sub for Serverless SSE Bridge
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 3)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Serverless Next.js route handlers (`/api/events/stream`) cannot reliably hold raw Redis TCP `SUBSCRIBE` connections across cold starts and edge/serverless timeouts.
- **Root Cause:** Upstash Redis is accessed over stateless HTTP REST (`UPSTASH_REDIS_REST_URL` + `UPSTASH_REDIS_REST_TOKEN`).
- **Fix / Guardrail:** `UpstashRedisEventBus` pipelines `LPUSH` + `LTRIM` (200-event ring buffer per pool & global) alongside `PUBLISH`, and `/api/events/stream` polls `LRANGE` with deduplication + SSE keepalive comments. Zero extra Redis TCP client dependencies required, and both worker and Next.js share the exact same Upstash REST env vars.

### FL-009 — Configuring Guards from Stonk Pools Tab Without Prior Wallet Scan
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 4)
- **Category:** UX / State
- **Symptom / Wrong Assumption:** Users clicking **Configure Guard** on the new Stonk Pools tab before scanning a wallet would have `activeWallet === null`, blocking `GuardSettingsDrawer` from opening.
- **Root Cause:** `ShearDashboard` originally gated `GuardSettingsDrawer` on `activeWallet` being set by a prior `/api/scan`.
- **Fix / Guardrail:** Computed `effectiveWalletForDrawer = activeWallet ?? publicKey?.toBase58() ?? DEMO_WALLET` in `ShearDashboard.tsx` so users can immediately configure guards from Stonk Pools whether connected, scanned, or exploring in demo mode.

### FL-010 — Cross-Workspace Imports in `scripts/tsconfig.json` (`NodeNext` vs `bundler`)
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 5)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** `scripts/calibrate-replay.ts` imports `apps/web/src/lib/replay-calibration`, which uses Next.js extensionless relative imports (`bundler` resolution), while `scripts/tsconfig.json` originally enforced `rootDir: "."` and `NodeNext`.
- **Root Cause:** `apps/web` uses `moduleResolution: "bundler"` while `tsconfig.base.json` uses `NodeNext`.
- **Fix / Guardrail:** Updated `scripts/tsconfig.json` to `"module": "ESNext", "moduleResolution": "bundler"` (matching `tsx` runtime resolution) and removed `"rootDir": "."`. Both `npm run typecheck` and `tsx scripts/*.ts` work cleanly.

### FL-011 — CoinGecko `OnchainTrade (G2)` WS Emits Stale Last-Trade Snapshot Upon Subscribe *(RESOLVED in Phase 6)*
- **Date / Agent:** 2026-12-03 / Orchestrator (Live Benchmark Run 2) → Fixed by Agent 1 (Phase 6)
- **Category:** API Quirk
- **Symptom / Wrong Assumption:** Assumed every `OnchainTrade (G2)` message received after `set_pools` is a brand-new live trade. In Run 1, 1 of 4 trades had a `106,229 ms` age while the 3 live trades were `3,164–4,929 ms`. In Run 2 (top-24h-volume pools that had gone quiet), the 2 received trades had ages of `9h` and `15.7h`!
- **Root Cause:** CoinGecko Analyst WebSocket immediately pushes the most recent historical trade snapshot per pool upon `set_pools` subscription.
- **Fix / Guardrail:** Implemented in Phase 6: both `CoinGeckoWsManager` (`apps/worker/src/ws-manager.ts`) and `scripts/spike-latency.ts` record `subscribedAtMs` on `set_pools` and drop `OnchainTrade (G2)` snapshots where `tradeTsMs < subscribedAtMs - 15_000` (verified by unit test in `apps/worker/test/phase6-execution.test.ts`).

### FL-012 — `@solana/web3.js` CJS Entry Triggers `require(esm)` Error Under Vitest on Node 18
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 6)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Importing `@solana/web3.js` in Vitest (`phase6-blinks.test.ts`) threw `ERR_REQUIRE_ESM` because `rpc-websockets/dist/index.cjs` called `require('uuid')` on ESM-only `uuid@11` under Node 18.20.4.
- **Root Cause:** Vitest resolved `@solana/web3.js` to its CommonJS entry (`lib/index.cjs.js`) instead of its ESM build (`lib/index.esm.js`).
- **Fix / Guardrail:** Added `"@solana/web3.js": path.resolve(__dirname, "node_modules/@solana/web3.js/lib/index.esm.js")` to `resolve.alias` in root `vitest.config.ts`. Works cleanly across both Node 18 and Node 20+.

### FL-013 — Next.js 15 Monorepo Multi-Lockfile Tracing Warning
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 7)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Next.js 15 `next build` emits a workspace root warning when nested inside monorepos/worktrees unless `outputFileTracingRoot` is set explicitly.
- **Root Cause:** Next.js inferred tracing root heuristically across parent directories.
- **Fix / Guardrail:** Set `outputFileTracingRoot: path.join(__dirname, "../../")` in `apps/web/next.config.ts` and added root `vercel.json` for clean Vercel deployment.

### FL-014 — `litesvm` Native Binding Unresolved Under Cloud Sandbox (Node 18.20.4 / npm 9 / Debian 12 glibc 2.36)
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 8)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Probing `npm install litesvm` in the cloud sandbox threw `Error: Cannot find native binding` (`Cannot find module 'litesvm-linux-x64-gnu'` / `litesvm-wasm32-wasi`).
- **Root Cause:** `litesvm` optional native binary packages did not resolve under npm 9.2.0 / Node 18.20.4 / Debian 12 glibc 2.36.
- **Fix / Guardrail:** Followed `prompts/agent-1-phase-8.md` fallback: built `scripts/sim-mainnet-tx.ts` (`npm run sim:tx`) with full `@solana/web3.js` transaction compilation, real Ed25519 `verifySignatures()`, SPL Token v1 opcode (`4`/`5`/`12`) + Memo UTF-8 byte decoding, and an atomic SPL Token allowance state-machine simulator verifying all 4 security scenarios cleanly with zero native-binary fragility across Node 18 and Node 20+.

### FL-015 — Importing `@shear/core` Root in Client Components Pulls `node:crypto` into Next.js Webpack
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 8)
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Importing `buildSplApproveInstruction` from `@shear/core` root inside `"use client"` `GuardSettingsDrawer.tsx` caused `next build` to fail with `UnhandledSchemeError: Reading from "node:crypto"`.
- **Root Cause:** `@shear/core` root (`dist/index.js`) re-exports `receipt.js`, which imports `node:crypto`.
- **Fix / Guardrail:** Added a dedicated browser-safe subpath export `"./spl-delegate"` in `packages/core/package.json` (mirroring `@shear/cg/attribution`) and imported runtime SPL instruction builders from `@shear/core/spl-delegate` in `GuardSettingsDrawer.tsx`.

### FL-016 — `fast-check` Fuzzing Caught Whitespace-Only `outputMint` Fallback Bug in `AgentSafetyGuard`
- **Date / Agent:** 2026-12-03 / Agent 1 (Phase 8)
- **Category:** Bug
- **Symptom / Wrong Assumption:** Adversarial `fast-check` fuzzing shrunk a counterexample `outputMint: " "` that bypassed `DISALLOWED_EXIT_MINT` in `AgentSafetyGuard.validateStaticPolicy`.
- **Root Cause:** `input.outputMint?.trim() || exitTargetToMint(input.exitTarget)` treated whitespace-only `outputMint` as falsy and silently fell back to `USDC_MINT`.
- **Fix / Guardrail:** Changed resolution to `input.outputMint !== undefined ? input.outputMint.trim() : exitTargetToMint(input.exitTarget)` so any explicitly supplied blank/invalid `outputMint` is strictly rejected with `DISALLOWED_EXIT_MINT`. Verified across 500 randomized `fast-check` runs.

---

## Entry Template (Copy for New Entries)
```markdown
### FL-XXX — Short Descriptive Title
- **Date / Agent:** YYYY-MM-DD / <Agent Name>
- **Category:** Bug | Wrong Assumption | API Quirk | Tooling | Env
- **Symptom / Wrong Assumption:** What went wrong or what we assumed incorrectly
- **Root Cause:** Why it actually happened
- **Fix / Guardrail:** Exact fix applied and how to prevent recurrence
```
