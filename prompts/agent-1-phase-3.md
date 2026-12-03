# Agent 1 Prompt — Phase 3: Long-Running CoinGecko WS Worker & Reactive LP Poller

**Assigned Agent:** Agent 1 (Cloud Agent — continuing from Phase 2)  
**Phase:** Phase 3 (Days 4–5)  
**Target Code Repo:** `https://github.com/deyoungjohn/shear`  
**Target Branch:** `feat/phase-3-ws-worker` (branched off latest `main` `45e7982`)  
**Lab Docs Repo:** `https://github.com/deyoungjohn/shear-lab` (`main`)

---

## 0. Mandatory Pre-Flight Reading
Before writing any code, pull latest `deyoungjohn/shear-lab` (`main`) and `deyoungjohn/shear` (`main`), and read:
1. `AGENTS.md` (especially Rules 1–4 and `DEC-006` bundle handoff)
2. `ORCHESTRATOR.md`
3. `BUILD_PLAN.md` (Phase 3 specification & Phase 4 boundaries)
4. `MEMORY.md` & `FRICTION_LOG.md` (especially `FL-001`, `FL-002`, `FL-007` — keep root `overrides` in `package.json`!)

---

## 1. Your Mission
Build **Phase 3** on branch `feat/phase-3-ws-worker` off `deyoungjohn/shear` `main`:
1. **`apps/worker` CoinGecko WS Manager (`G1`, `G2 txf`, `G5`):**
   - Long-running Node/TypeScript service holding persistent CoinGecko Analyst WebSocket connections for all active guarded pools.
   - Enforces Analyst Plan limits (≤10 concurrent WS connections, ≤100 subscriptions per channel), heartbeat/ping-pong keepalive, and jittered exponential backoff reconnect.
   - Dynamically syncs active guarded pools from `@shear/db` (`guards` table where `status = "active"`, with a clean pluggable/in-memory/env pool source fallback when `DATABASE_URL` is unset).
2. **Reactive Cacheless `liquidity_events` Poller:**
   - Strictly gated to `pumpswap` and `meteora-damm-v2` via `@shear/cg`'s `client.getLiquidityEvents()` (`FL-001`).
   - **NEVER** polls on a blind tight interval (Rule 4). Triggered **reactively only** when:
     - `G1` (`OnchainSimpleTokenPrice`) reserve `r` drops `> 5%` from recent baseline, OR
     - Current pool risk score `>= 20` (injected via a clean hook/callback ready for Phase 4's `packages/core` Drain Velocity Engine).
   - Uses `kind="remove"`, `volumeInUsdGreaterThan`, and cursor/event-ID deduplication so removals are never double-counted across reactive polls.
3. **Normalized Live Event Bus (Upstash Redis Pub/Sub / Stream + SSE Bridge in `apps/web`):**
   - Publishes normalized live events (`reserve_update`, `trade`, `pool_stats`, `liquidity_remove`, `credit_budget`, `worker_status`) via an `EventBus` interface with `UpstashRedisEventBus` (REST publish/list-tail ring buffer compatible with Upstash HTTP REST) and `MemoryEventBus` fallback.
   - Add a lightweight Server-Sent Events endpoint in `apps/web`: `GET /api/events/stream?pool=<poolAddress>` (reading from the event bus / Redis ring buffer with heartbeat comments) so Phase 4–6 UI screens can subscribe to live worker ticks immediately.
4. **10-Minute `/key` Credit Budget Monitor + Deployment Config:**
   - Periodic loop (default every 10 minutes, configurable for tests) calling `client.checkCreditBudget(80)` and emitting warning events if monthly credit consumption exceeds threshold.
   - HTTP healthcheck server in `apps/worker` (`GET /health` returning connection state, subscribed pool count, WS reconnect count, last `/key` credit status, uptime).
   - Production-ready `apps/worker/Dockerfile` and `apps/worker/fly.toml` (or Railway-compatible start script) for Fly.io / Railway deployment.

Stay strictly within Phase 3 scope. Do NOT implement the full Phase 4 Drain Velocity Score math, LLM rationale writer, Stonk Pool UI, Phase 5 Replay Lab, or Phase 6 Jupiter/Blink swaps — instead expose clean typed event hooks (`onNormalizedEvent`) so Phase 4 plugs `packages/core` directly into `apps/worker`.

---

## 2. Detailed Deliverables

### Deliverable A — CoinGecko WebSocket Manager (`apps/worker/src/ws-manager.ts`)
- Add `"@shear/db": "*"` and `"ws"` (plus `@types/ws`) to `apps/worker/package.json`.
- Subscribe to the 3 blueprint channels (`wss://stream.coingecko.com/v1?x_cg_pro_api_key=...` or `CG_WS_URL`):
  1. **`OnchainSimpleTokenPrice` (`G1`)** — extracts `r` (top pool reserve USD), `tr` (total reserve USD), tracks rolling baseline reserve per pool, and computes `reserveDropPct`.
  2. **`OnchainTrade` (`G2`)** — extracts `txf` (`tx_from_address`), `bn` (`block_number`), `ty` (`"b" | "s"`), `vo` (USD volume), `toq` (token quantity), pool/token address.
  3. **`OnchainPoolStats` (`G5`)** — extracts rolling `m5` and `h1` `sl` (unique sellers), `svo` (sell USD volume), `bvo` (buy USD volume), and computes 5m sell ratio `svo / (bvo + svo)`.
- **Analyst Plan Limit Enforcement:**
  - Hard cap: `MAX_WS_CONNECTIONS = 10`, `MAX_SUBS_PER_CHANNEL = 100`.
  - If more than 100 pools are ever queued, cleanly cap/shard or reject overflow with a structured warning (never violate Analyst plan caps).
- **Resilience:**
  - Heartbeat / ping-pong watchdog (detects silent half-open sockets and forces reconnect).
  - Jittered exponential backoff reconnect (e.g., 1s → 2s → 4s → ... capped at 30s), automatically re-subscribing all active guarded pools on reconnect.
  - Injectable `WebSocketFactory` so unit tests can simulate messages, disconnects, and reconnects deterministically with zero live network calls.

### Deliverable B — Reactive Cacheless `liquidity_events` Poller (`apps/worker/src/reactive-poller.ts`)
- Maintains per-pool reactive polling state:
  - Dormant by default (0 REST calls during calm periods).
  - Activated ONLY when `shouldTriggerReactivePoll({ reserveDropPct, currentScore })` returns `true` (`reserveDropPct > 5` OR `currentScore >= 20`).
  - Enforces a per-pool minimum poll cooldown (e.g., `10_000ms` default, configurable) and auto-deactivates after a quiet window once reserve stabilizes / score drops `< 20`.
  - Strictly checks `isSupportedDex(dex)` (`pumpswap` | `meteora-damm-v2`) before calling `client.getLiquidityEvents(pool, dex, { kind: "remove", volumeInUsdGreaterThan, cursor })` — silently skips unsupported DEXes with a debug log rather than crashing.
  - Deduplicates seen event IDs / tx hashes per pool (bounded LRU/Set) so cumulative 5-minute LP removal calculations in Phase 4 never double-count.

### Deliverable C — Event Bus, Guard Sync, Credit Monitor & Healthcheck (`apps/worker/src/*`)
- **`src/event-bus.ts`:**
  - Normalized `ShearLiveEvent` discriminated union (`reserve_update` | `trade` | `pool_stats` | `liquidity_remove` | `credit_budget` | `worker_status`).
  - `UpstashRedisEventBus`: writes latest events to an Upstash Redis list/ring buffer (`LPUSH` + `LTRIM` to last 200 events per pool & global feed, plus `PUBLISH`) via Upstash REST API (zero extra Redis client bloat) so serverless Next.js API routes can read/stream reliably.
  - `MemoryEventBus`: in-memory pub/sub + ring buffer fallback for local dev & tests.
- **`src/guard-sync.ts`:**
  - Periodically polls `@shear/db` (`guards` where `status = "active"`) every 15s (configurable) and reconciles diffs (added/removed pools) against `WsManager`.
  - Falls back cleanly to `WORKER_WATCH_POOLS` env var (comma-separated `dex:poolAddress`) or idle mode when `DATABASE_URL` is unset.
- **`src/credit-monitor.ts`:**
  - Runs `client.checkCreditBudget(80)` every 10 minutes (`600_000ms`), publishes `credit_budget` event, logs warning when `warn === true`.
- **`src/health.ts` & `src/index.ts`:**
  - Lightweight Node `http.createServer` exposing `GET /health` on `PORT` (default `8080`) returning JSON status (`ok`, `wsConnected`, `subscribedPools`, `reconnectCount`, `activeReactivePolls`, `lastCreditStatus`, `uptimeSec`).
  - Graceful `SIGINT`/`SIGTERM` shutdown closing WS, timers, and HTTP server.
  - Exits/idles gracefully with clear setup instructions when `CG_PRO_API_KEY` is unset (`DEC-005`).
- **`apps/worker/Dockerfile` & `apps/worker/fly.toml`:**
  - Multi-stage Node 20 Alpine Dockerfile building `@shear/core`, `@shear/cg`, `@shear/db`, `@shear/worker`, exposing `8080`, healthcheck on `/health`.
  - Update root `.env.example` with any new worker env vars (`WORKER_PORT`, `WORKER_WATCH_POOLS`, `WORKER_SYNC_INTERVAL_MS`, `WORKER_CREDIT_CHECK_INTERVAL_MS`).

### Deliverable D — Live Stream SSE Endpoint (`apps/web/src/app/api/events/stream/route.ts`)
- Add `GET /api/events/stream` (optional `?pool=<address>` filter) returning `text/event-stream` with initial `worker_status` / recent buffered events and periodic keepalive comments, reading from Upstash Redis when configured or returning a clean status stream when unconfigured (never leaking `CG_PRO_API_KEY` or Redis tokens).

### Deliverable E — Unit & Integration Tests
Add comprehensive Vitest tests in `apps/worker/test/` (and add `apps/worker/test/**/*.test.ts` to `vitest.config.ts`) covering:
- `WsManager`: subscribes to `G1`, `G2`, `G5`, parses messages accurately (`txf`, `bn`, `ty`, `vo`, `r`, `tr`, `sl`, `svo`, `bvo`), enforces `MAX_SUBS_PER_CHANNEL = 100`, reconnects with backoff on simulated socket drop and re-subscribes active pools.
- `ReactivePoller`: stays completely silent when `reserveDropPct <= 5` and `score < 20`; triggers on `reserveDropPct > 5` or `score >= 20`; enforces cooldown; skips non-`pumpswap`/non-`meteora-damm-v2` DEXes with zero HTTP calls; deduplicates repeated `liquidity_events`.
- `CreditMonitor`: polls `checkCreditBudget`, emits warning event when threshold exceeded.
- `EventBus`: `MemoryEventBus` pub/sub + ring buffer trimming; `UpstashRedisEventBus` REST call formatting (mocked `fetch`).
- Health endpoint returns expected JSON payload.

---

## 3. Verification Requirements
Run and verify all of the following in `deyoungjohn/shear`:
1. `npm install`
2. `npm run build`
3. `npm run typecheck`
4. `npm run lint`
5. `npm test`
6. Confirm zero secrets or `.env` files in `git status` / `git diff`.

---

## 4. Cloud Agent Bundle Handoff Protocol (`DEC-006`)
1. **In `deyoungjohn/shear`:**
   - Commit cleanly on `feat/phase-3-ws-worker` (branched off `main` `45e7982`).
   - Export bundle: `git bundle create shear-phase-3.bundle main..HEAD`
2. **In `deyoungjohn/shear-lab`:**
   - Commit updates locally on `main`:
     - Append Phase 3 summary & exported `@shear/worker` / SSE contracts to `MEMORY.md`
     - Log any bugs, tooling quirks, or wrong assumptions in `FRICTION_LOG.md`
     - Create `handoffs/agent-1-phase-3.md` with verification outputs and Phase 4 handoff notes
   - Export bundle: `git bundle create shear-lab-agent-1-phase-3.bundle origin/main..HEAD`
3. Package `shear-phase-3.bundle`, `shear-lab-agent-1-phase-3.bundle`, and `agent-1-phase-3-handoff.md` into `shear-phase-3-handoff.zip`.
