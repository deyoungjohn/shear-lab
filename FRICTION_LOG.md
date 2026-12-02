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
