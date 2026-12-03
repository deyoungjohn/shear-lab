# Agent 1 Prompt — Phase 7: Submission Polish, Compliance Audit, Mainnet QA Helper & Judge-Ready README

**Assigned Agent:** Agent 1 (Cloud Agent — final build phase!)  
**Phase:** Phase 7 (Days 12–14 — Submission Polish & QA Tooling)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `chore/phase-7-qa-submission` (branched off latest `main` `c76a687`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (Rules 1–8 & `DEC-006`)
2. `ORCHESTRATOR.md` (especially `DEC-007` — **`AI Agents`** track, and `DEC-008` — **Mandatory Solana Mainnet, Zero Custom Anchor Program**)
3. `BUILD_PLAN.md` (Phase 7 Submission Gate Checklist)
4. `MEMORY.md` & `FRICTION_LOG.md`
5. `shear_product_blueprint.md` (Sections 7 & 9 — Submission Gate Checklist & 3-Minute Demo Storyboard)

---

## 1. Your Mission
Make `deyoungjohn/shear` **100% judge-ready and deployment-ready** for **Long Tail: a CoinGecko API Hackathon on Solana** (`AI Agents` track, deadline Dec 15, 23:59 UTC) on branch `chore/phase-7-qa-submission`:
1. **Judge-Ready `README.md` (`deyoungjohn/shear/README.md`):**
   - Crisp, startup-grade hackathon README tailored to the **`AI Agents`** track (*"does it act reliably on its own, and are its answers grounded in data?"*) with every required Long Tail submission section:
     - Tagline (*"It exits before the pool drains."*), live app / demo video placeholders ready for Orchestrator URL insertion, and Mermaid architecture diagram.
     - **One-Command Local Setup** (`cp .env.example .env && npm install && npm run build && npm run dev:web`) + zero-config demo mode explanation (judges can explore Wallet Scanner, Stonk Pools, 60-token Replay Lab, and Live Feed & Receipts immediately!).
     - **"How CoinGecko API is used"** — complete endpoint & WebSocket table (`G1`, `G2 txf`, `G5`, cacheless `liquidity_events` DEX-gated to `pumpswap` & `meteora-damm-v2`, `/balances`, `/tokens/{addr}/info`, `/wallets/{dev}/pnl`, `/top_holders?include_pnl_details=true`, `/megafilter` omitting `checks=no_honeypot`, `/trades/range`, `/key` 10-min credit monitor, plus our real Dec 3 live benchmark findings!).
     - **"How Solana is used"** — 100% **Solana Mainnet** with **zero custom Anchor program rent** (`DEC-008`): Jupiter Swap API (slippage-capped + 100%→50%→25% tranche fail-safe), Solana Actions / Blinks (`Ask` mode), SPL Token `Approve` policy-bounded `Auto` exits, and **Solana Memo Program** (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`) SHA-256 verifiable receipts on Solscan.
     - **Deterministic Risk Engine & 60-Token Replay Lab Calibration** (`96.5%` precision, `93.3%` recall, `3.3%` FPR, `115s / 288 blocks` median lead time; Rule 5: LLM strictly advisory).
     - **Screenshots / Demo Storyboard section** with clean `docs/screenshots/` placeholders & 3-minute demo script ready for Orchestrator media drop-in.
     - Visible **"Data by CoinGecko API"** attribution badge/link.
2. **Automated Submission Compliance & Security Audit Script (`scripts/audit-submission.ts` + `npm run audit:submission`):**
   - Programmatically verifies every Long Tail submission gate:
     - Zero `.env` files tracked in git (`git ls-files`) and zero leaked secret patterns (`CG-...`, `ghp_...`, `sk-...`, base58 private keys) across the repo.
     - Zero `CG_PRO_API_KEY` or `AUTO_DELEGATE_PRIVATE_KEY` references in `NEXT_PUBLIC_*` or `"use client"` files.
     - `<CgAttribution` is rendered in every data view (`ShearDashboard.tsx`, `StonkPoolsView.tsx`, `ReplayLabView.tsx`, `LiveFeedReceiptsView.tsx`).
     - `README.md` contains all mandatory sections (`How CoinGecko API is used`, `How Solana is used`, `Data by CoinGecko API`, one-command setup).
     - `.env.example` exists and contains zero real secrets.
     - `apps/web/src/app/actions.json/route.ts` and `apps/web/src/app/api/actions/exit/[pool]/route.ts` exist and export `OPTIONS`, `GET`, `POST`.
   - Exits `0` with a clean Markdown pass/fail checklist (or `1` on any gate violation).
3. **Mainnet Burner-Wallet E2E QA Script (`scripts/qa-mainnet-blink.ts` + `npm run qa:mainnet-blink`):**
   - Standalone QA script the Orchestrator can run against `http://localhost:3000` or the deployed Vercel URL to verify:
     - `GET /actions.json` (status 200 + `Access-Control-Allow-Origin: *` + `X-Action-Version`)
     - `GET /api/actions/exit/<pool>` (valid Solana Action metadata + 3 buttons)
     - `POST /api/actions/exit/<pool>?simulate=1` (returns valid base64 tx + 64-char `memoHash` + `shear:v1:<hash>`)
     - `GET /api/replay/fixtures`, `GET /api/stonks?demo=1`, `GET /api/exits`, `GET /api/events/stream?once=1`
   - Prints a crisp PASS/FAIL QA report (exits gracefully with instructions if target server isn't running).
4. **Deployment Readiness (`vercel.json` + Next.js Workspace Root Polish):**
   - Add clean root `vercel.json` (or `apps/web/vercel.json`) configured for Next.js 15 monorepo deployment (`buildCommand`, `installCommand`).
   - Add `outputFileTracingRoot` in `apps/web/next.config.ts` so the multi-lockfile warning observed in builds is eliminated cleanly.
   - Add `apps/web/src/app/icon.svg` (clean dark emerald Shear icon) and update `GET /api/actions/exit/[pool]` `icon` to `${baseAppUrl}/icon.svg` so Phantom/Solflare/dial.to Blinks render a crisp branded icon instead of a missing `/favicon.ico`!
5. **Unit Tests:**
   - Add `scripts/test/audit-submission.test.ts` verifying the submission audit checks pass on the repo and catch intentionally bad inputs (e.g., leaked `NEXT_PUBLIC_CG_PRO_API_KEY`).

---

## 2. Verification Requirements
Run and verify all of the following in `deyoungjohn/shear`:
1. `npm install`
2. `npm run build`
3. `npm run typecheck`
4. `npm run lint`
5. `npm test`
6. `npm run audit:submission` (must exit 0 with all gates green!)
7. Confirm zero secrets or `.env` files in `git status` / `git diff`.

---

## 3. Cloud Agent Bundle Handoff Protocol (`DEC-006`)
1. **In `deyoungjohn/shear`:**
   - Commit cleanly on `chore/phase-7-qa-submission` (branched off `main` `c76a687`).
   - Export bundle: `git bundle create shear-phase-7.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main`:
     - Append Phase 7 summary & audit results to `MEMORY.md`
     - Log any final quirks in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-7.md` with final verification outputs and deployment/demo checklist for the Orchestrator
   - Export bundle: `git bundle create shear-lab-agent-1-phase-7.bundle origin/main..HEAD`
3. Package `shear-phase-7.bundle`, `shear-lab-agent-1-phase-7.bundle`, and `agent-1-phase-7-handoff.md` into `shear-phase-7-handoff.zip`.
