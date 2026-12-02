# Shear — Merged Startup-Grade Product Blueprint

**Tagline:** *"It exits before the pool drains."*  
**Event:** [Long Tail: a CoinGecko API Hackathon on Solana](https://superteam.fun/earn/hackathon/long-tail/) (Superteam Earn × CoinGecko API)  
**Build Window:** December 1 – December 15, 2026 (Submissions close Dec 15, 23:59 UTC · Results Dec 22, 2026)  
**Track Fit:** **AI Agents** (best differentiation) or **Trading & Financial Markets** (official FAQ includes trading bots & position-management tools; choose one track per Long Tail rules)  
**API Tier Included:** Complimentary CoinGecko **Analyst Plan** (500,000 monthly calls, 500 RPM, 10 concurrent WebSockets, 100 subscriptions/channel, REST + WS) free through Dec 31, 2026  
**Solana Deployment:** 100% **mainnet-ready with zero custom Anchor program required** (uses Jupiter Swap API, Solana Actions/Blinks, SPL delegation or policy wallet, and Solana Memo Program for verifiable receipts; optional devnet Anchor `shear_receipts` stretch goal)

---

## 1. Product Vision & Market Evidence

On Solana's long-tail DEXes, static pre-swap safety badges ("locked liquidity", green checkmarks) create dangerous false confidence:
- Meteora positions can mix permanently locked and unlocked liquidity in the same position, and launchpad migration rules can leave up to 90% withdrawable after day one.
- Even when pool liquidity is locked, token creators (`developer_address`) and concentrated early wallets can dump directly into the pool and drain most of its SOL/USDC within minutes while holders are asleep or away from their screens.
- A newer wave of "stonk" pools—memecoins paired against tokenized stocks (`MEME / TSLAx`)—exposes holders and LPs to simultaneous token-side rugs and quote-asset volatility.

Existing tools are either **static pre-buy checks** or **lagging price alerts** that fire *after* the pool has already collapsed. **Shear** is a real-time liquidity-drain circuit breaker and autonomous exit engine for Solana **PumpSwap** and **Meteora DAMM v2** holders and LPs. It fuses CoinGecko's live sender-attributed trade stream, rolling pool-stats surges, developer PnL history, and cacheless liquidity-removal events to trigger a 1-tap Solana Blink exit (`Ask` mode) or a policy-bounded automatic Jupiter exit (`Auto` mode) *before* pool liquidity evaporates—anchoring every exit receipt on Solana mainnet.

---

## 2. Track Positioning Guide (Choose One Track)

Per Long Tail's official FAQ (*"If the main thing you built is the agent, enter AI Agents. If it's a tool for trading or managing money, trading bots included, enter Trading"*):
- **If submitting to `AI Agents`:** Lead with Shear's autonomous monitoring loop, deterministic Drain Velocity policy engine, LLM forensic rationales, and policy-bounded `Auto` exit execution—answering the track lens *"does it act reliably on its own, and are its answers grounded in data?"*
- **If submitting to `Trading & Financial Markets`:** Lead with Shear's quantitative risk math, Replay Lab precision/recall calibration across 60 real tokens, slippage-capped Jupiter routing, and stonk-pool (`MEME / TSLAx`) LP protection—answering the track lens *"are the numbers right, and is the risk handled?"*

---

## 3. System Architecture

```mermaid
flowchart LR
  U["User Wallet (Phantom / Solflare / Backpack)"] -->|Connect & Configure| FE["Shear Web App (Next.js 15)"]
  FE --> API["Next.js API Routes (Server-Only CG Key)"]
  API --> CG1["CoinGecko REST: Wallet Balances, Token Info, Top Holders, Dev PnL"]
  API --> DB[("Postgres + Upstash Redis")]

  subgraph WORKER["Long-Running Shear Worker (Fly.io / Railway)"]
    WS["CoinGecko WS Manager: G1 Price/Reserve, G2 Trade (txf), G5 PoolStats"]
    POLL["Reactive Poller: Cacheless liquidity_events (PumpSwap & Meteora DAMM v2)"]
    ENG["Deterministic Drain Velocity Engine + LLM Rationale Writer"]
  end

  WS --> ENG
  POLL --> ENG
  DB <--> WORKER

  ENG -->|"Score 40-69 (WARN) or Ask Mode"| BLINK["Telegram / Push + 1-Tap Solana Blink (Jupiter Exit)"]
  ENG -->|"Score >= 70 + Auto Mode"| EXEC["Auto Executor (Scoped SPL Approve / Policy Wallet -> Jupiter)"]
  BLINK --> SOL["Solana Mainnet + Verifiable Memo Exit Receipt"]
  EXEC --> SOL
  SOL --> FE
```

### Recommended Tech Stack
| Layer | Choice | Why |
| :--- | :--- | :--- |
| **Frontend + API** | Next.js 15 (App Router) + Tailwind + shadcn/ui | Single repo for dashboard, Replay Lab, and Blink endpoints |
| **Wallet** | `@solana/wallet-adapter` | Standard Phantom / Solflare / Backpack UX |
| **Worker** | Long-running Node/TypeScript service (Fly.io or Railway) | Holds persistent CoinGecko WebSockets open (serverless cannot) |
| **Cache & Queue** | Upstash Redis | Protects 500k credit budget, pub/sub to live UI feed, rate limiting |
| **Database** | Neon or Supabase Postgres + Drizzle ORM | Guards, signals, alerts, exits, Replay Lab fixtures |
| **Swaps** | Jupiter Swap API | Best-price routing into USDC or SOL with slippage caps |
| **Receipts** | Solana Memo Program (Mainnet) | Sub-cent immutable exit receipts with zero custom Anchor deployment |
| **AI Rationale** | LLM + CoinGecko MCP / Agent Skill (dev-time) | Writes plain-English incident rationales; never makes raw trade decisions |

---

## 4. Live-Doc Verified CoinGecko API Integration Map

> **Critical Verified Constraints (checked Dec 2, 2026):**
> 1. `/onchain/networks/solana/pools/{pool}/liquidity_events` supports **ONLY `PumpSwap` and `Meteora DAMM v2`** on Solana (other DEXes return **HTTP 400**; history begins May 2026). Shear explicitly gates `liquidity_events` calls to those two DEXes.
> 2. `/onchain/pools/megafilter` parameter `checks=no_honeypot` is **not supported for Solana**—omit it and read `is_honeypot` from Token Info instead.
> 3. Keep `CG_PRO_API_KEY` strictly server-side; poll `/key` every 10 minutes to monitor monthly credit consumption.

| Feature | CoinGecko Endpoint / Channel | Key Fields & Parameters | Caching / Credit Strategy |
| :--- | :--- | :--- | :--- |
| **Wallet Holdings + Liquidity** | `GET /onchain/wallets/{address}/balances` *(Solana added Dec 1, 2026)* | Per-SPL balance, USD value, pool liquidity (skips zero-liquidity dust) | 60s Redis cache |
| **Developer & Security Profile** | `GET /onchain/networks/solana/tokens/{addr}/info` | `developer_address`, `developer_holding_percentage`, `gt_verified`, `is_honeypot`, `mint_authority`, `freeze_authority` | 1h Redis cache |
| **Serial-Rugger Check** | `GET /onchain/wallets/{developer_address}/pnl` & `/onchain/networks/solana/wallets/{dev}/trades` | Prior tokens launched & realized USD profit by the same developer wallet | 1h Redis cache |
| **Whale Exit Pressure** | `GET /onchain/networks/solana/tokens/{addr}/top_holders` | `include_pnl_details=true` (top 40 Solana holders + unrealized PnL) | 15m Redis cache |
| **Live Reserve Drops** | WS `OnchainSimpleTokenPrice (G1)` | `r` (top pool reserve USD), `tr` (total reserve USD) | 0.1 credit/msg; subscribe guarded pools only |
| **Live Sender-Attributed Swaps** | WS `OnchainTrade (G2)` *(txf added Nov 18, 2026)* | `txf` (`tx_from_address`), `bn` (`block_number`), `ty` (`b`/`s`), `vo` (USD volume), `toq` | Core signal: `txf == developer_address` and `ty == "s"` |
| **Live Seller Surge** | WS `OnchainPoolStats (G5)` *(Nov 13, 2026)* | Rolling `m5` vs `h1` `sl` (unique sellers), `svo` (sell USD vol), `bvo` (buy USD vol) | Detects sudden sell-pressure asymmetry |
| **Cacheless LP Drain Events** | `GET /onchain/networks/solana/pools/{pool}/liquidity_events` *(Oct 16, 2026)* | `kind=remove`, `volume_in_usd_greater_than`, cursor pagination (**PumpSwap & Meteora DAMM v2 only**) | **Reactive polling only** (triggered when `G1` `r` drops >5% or score ≥20) |
| **Stonk Pool Discovery** | `GET /onchain/pools/megafilter` *(Oct 19, 2026)* | `networks=solana&quote_token_preset=rwa_stock&dexes=meteora-damm-v2,pumpswap` | 5m Redis cache |
| **Replay Lab Historical Rugs** | `GET /onchain/networks/solana/pools/{pool}/trades/range` + `liquidity_events` | `from`, `to` (max 30d window), `include_anomalous=false` | Cached permanently in Postgres |

---

## 5. Deterministic Risk Engine (`Drain Velocity Score`)

All exit decisions are **100% deterministic and auditable**. The LLM only generates a concise 1–2 sentence incident rationale for the alert card—it never decides whether to sell.

### Signal Weights & Rules (Time-Decayed, 3-Minute Half-Life)
- **Hard Tripwire A (`LP_REMOVE` — weight 50):** Cumulative `kind=remove` events in `liquidity_events` exceed user threshold (default `15%` of pool `reserve_in_usd` in 5 minutes). **Instant `EXIT` override if ≥30% removed.**
- **Hard Tripwire B (`DEV_SELL` — weight 45):** `OnchainTrade (G2)` sell where `txf == developer_address` (or top-10 non-LP holder) dumps `>1.5%` of supply within 2 minutes.
- **Composite Tripwire C (`SELLER_SURGE` — weight 20):** `G5` 5-minute sell ratio `svo / (bvo + svo) > 0.85` AND `G1` reserve `r` drops `>20%` across 3 consecutive updates.
- **Whale Exit (`WHALE_EXIT` — weight 15):** Top-10 holder with high unrealized PnL (`include_pnl_details=true`) sells >25% of position.
- **Serial-Rugger Prior (`SERIAL_RUGGER` — weight 10):** Developer wallet `/pnl` shows profitable exits across ≥3 prior dead/illiquid tokens.

**Action Thresholds:** `score >= 40` → **`WARN`** (Telegram/UI alert) · `score >= 70` (or Hard Tripwire A ≥30%) → **`EXIT`** (`Ask`: fire 1-tap Blink · `Auto`: execute Jupiter swap).

### Verifiable Incident Receipt Payload (Anchored via Solana Memo)
```json
{
  "event_id": "sh_solana_457611113",
  "pool": "G9YxfMcZQiW7EmsU1Asxuomcm5iQrBDKpbozuTM2iwne",
  "dex": "meteora-damm-v2",
  "rule": "HARD_TRIPWIRE_A_LP_REMOVE",
  "score": 95,
  "evidence": {
    "lp_removed_usd_5m": 184200.50,
    "reserve_drop_pct": 30.1,
    "trigger_tx": "ya1EoX4PYj6vh3h5iVnqpXrs1K4tB2u1xsYadxU27kbKzGgfNihLgek1qSU68ws3o4VYsngpGFw4HNGqfbKaoVv",
    "block_number": 457611113
  },
  "action": "EXIT_EXECUTED",
  "route": "JUPITER_TO_USDC",
  "exit_sig": "5xK9..."
}
```
A SHA-256 hash of this JSON receipt is attached to the exit transaction via the **Solana Memo Program** on mainnet, and a cron records the token's price 15 minutes later to display verifiable **"USD Saved"** on the Receipts leaderboard.

---

## 6. Execution Modes & Custody Model

| Mode | Custody | How It Works | Hackathon Scope |
| :--- | :--- | :--- | :--- |
| **Watch** | 100% Non-Custodial | Live risk cards + Telegram/UI alerts only | Included in MVP |
| **Ask** *(default)* | 100% Non-Custodial | Sends a **Solana Action / Blink** URL (`/api/actions/exit/[pool]`) that pre-builds the exact Jupiter exit swap at the user's slippage cap; user taps and signs in Phantom/Solflare | Included in MVP |
| **Auto** | Policy-Bounded | Either (a) **Privy/Turnkey policy-limited "guarded bag" wallet** restricted to *swap guarded mints → USDC/SOL* and *withdraw to owner address only*, OR (b) capped SPL Token `Approve` delegation for the protected token balance | Included in MVP |

---

## 7. Product Surfaces & Zero-Rug-Needed 3-Minute Demo Script

### Core Screens
1. **Connect & Scan:** Paste or connect wallet → instant Risk Cards per PumpSwap/Meteora DAMM v2 holding (`developer_holding_percentage`, serial-rugger badge, top-10 concentration, LP depth, stonk-pool tag).
2. **Guard Settings:** Choose `Watch` / `Ask` / `Auto`, max slippage (bps), and exit target (`USDC` or `SOL`).
3. **Replay Lab (Demo Hero):** Trade-by-trade playback of 3 real historical PumpSwap/Meteora DAMM v2 rugs + empirical precision/recall calibration table (tested across 30 real historical rugs and 30 healthy tokens).
4. **Live Feed & Receipts:** Real-time trigger tape + Solscan-verifiable mainnet exit receipts with "USD Saved" deltas.

### 3-Minute Demo Storyboard (No Real Rug Purchase Needed)
1. **0:00–0:30 (The Hook):** Show a real PumpSwap/Meteora DAMM v2 pool that looked "safe" before losing 85% of liquidity in 6 minutes.
2. **0:30–1:20 (Replay Lab Proof — \$0 Spent):** Replay that real historical rug trade-by-trade from CoinGecko `/trades/range` + `liquidity_events`. Watch `DEV_SELL` and `LP_REMOVE` light up red, Shear fire **EXIT blocks before the collapse**, and the calibration table show real precision/recall across 60 historical tokens.
3. **1:20–2:15 (Live Mainnet Execution — \$2 Liquid Token Test):** Connect a real mainnet burner wallet holding \$2–\$5 of a normal liquid token (e.g., BONK/WIF) with a low demo threshold (e.g., *"5m sell volume > \$500"*). When CoinGecko's live WS crosses it, tap the arriving **Telegram/Web Solana Blink** (or watch `Auto` fire) → real Jupiter swap to USDC lands on mainnet with a **Solscan-verifiable Memo receipt**.
4. **2:15–3:00 (Stonk Pools, Business Model & Close):** Briefly show `MEME / TSLAx` stonk-pool scanning, Pro/B2B Vault Shield monetization, and CoinGecko API attribution.

---

## 8. 13-Day Build Plan (Dec 2 – Dec 15, 2026)

- **Day 1 (Dec 2) — Mandatory First Spike:** Claim Analyst API key; benchmark live end-to-end latency from Solana block confirmation to CoinGecko `OnchainTrade (G2)` WS arrival and `liquidity_events` visibility on active PumpSwap & Meteora DAMM v2 pools. *(If WS latency exceeds 10s, lean heavier on developer-history risk cards, Ask-mode Blinks, and Replay Lab calibration.)*
- **Days 2–3 (Dec 3–4):** Shared `packages/cg` server-only client (Redis caching, token-bucket limiter, `/key` budget guard, `<CgAttribution />`), wallet scan (`/balances` + Token Info + serial-rugger `/pnl`), and Postgres schema.
- **Days 4–5 (Dec 5–6):** Long-running WS worker (`G1`, `G2 txf`, `G5` with ping/pong + reconnect) + reactive cacheless `liquidity_events` poller (strictly gated to `pumpswap` & `meteora-damm-v2`) + Redis pub/sub to UI.
- **Days 6–7 (Dec 7–8):** Deterministic Drain Velocity Engine (`WARN` / `EXIT`), LLM rationale generator, and `MEME / TSLAx` stonk-pool megafilter scanner.
- **Days 8–9 (Dec 9–10):** **Replay Lab** (ingest 30 real rugs + 30 healthy pools via `/trades/range` + `liquidity_events`, build trade-by-trade playback UI, compute real precision/recall table).
- **Days 10–11 (Dec 11–12):** Jupiter Swap API integration, Solana Actions/Blinks `/api/actions/exit/[pool]`, policy-bounded `Auto` executor, Telegram alerts, and mainnet **Solana Memo** exit receipts.
- **Days 12–13 (Dec 13–14):** Live \$2 mainnet burner-wallet QA, `gitleaks` check (zero committed keys), CoinGecko attribution audit across all screens, README + `.env.example` + 4 screenshots/GIFs.
- **Day 14 (Dec 15):** Record 3-minute demo video and submit on Superteam Earn before **23:59 UTC**.

---

## 9. Business Model, Risks & Submission Compliance

### Startup Monetization
- **Consumer:** Free `Watch` mode (1 guarded pool); **Pro (\$19–\$49/mo)** for unlimited pools, `Auto` exits, Jito priority tips, and Telegram Blinks; or **0.3% of value saved** on Auto exits.
- **B2B Vault Shield:** License Shear's real-time LP-drain signal API / webhook to Solana wallets (Phantom, Solflare, Backpack), Telegram trading bots, and automated LP vaults.

### Key Risks & Mitigations
| Risk | Mitigation |
| :--- | :--- |
| Live WS latency beaten by single-slot Jito MEV rug | Benchmark on Day 1; emphasize Replay Lab empirical calibration, serial-rugger pre-warnings, and Ask-mode Blinks |
| Calling `/liquidity_events` on unsupported DEXes (HTTP 400) | Hard-filter `liquidity_events` strictly to `pumpswap` and `meteora-damm-v2`; fall back to `G1`/`G2`/`G5` on other pools |
| False positives selling healthy tokens | Default to non-custodial `Ask` mode; publish Replay Lab false-positive rate transparently |
| High slippage during emergency panic exit | User-configurable `slippage_bps` cap with fail-safe partial tranche exit |

### Long Tail Submission Gate Checklist
- [ ] Deployed live app URL + public GitHub repo (built Dec 1–15, 2026)
- [ ] Zero committed API keys (`.env.example` included; verified with `gitleaks`)
- [ ] Visible **"Data by CoinGecko API"** attribution on every data screen
- [ ] README with one-command setup, **"How CoinGecko API is used"**, **"How Solana is used"**, and 2–4 screenshots/GIFs
- [ ] Public <=3-minute demo video (YouTube, Loom, or X)
- [ ] Entered in **one** track only (`AI Agents` OR `Trading & Financial Markets`)
