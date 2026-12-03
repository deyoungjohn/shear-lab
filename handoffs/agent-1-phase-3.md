# Handoff — Agent 1 (Phase 3: Long-Running CoinGecko WS Worker & Reactive LP Poller)

- **Agent:** Agent 1 (Cloud)
- **Date:** 2026-12-03
- **Target Repo / Branch:** `deyoungjohn/shear` · `feat/phase-3-ws-worker` (commit `2b1dd6c`, branched off `main` `45e7982`)
- **Bundle Handoff (`DEC-006`):** Packaged in `shear-phase-3-handoff.zip` containing `shear-phase-3.bundle`, `shear-lab-agent-1-phase-3.bundle`, and `agent-1-phase-3-handoff.md`.

---

## What Was Built

### 1. CoinGecko WebSocket Manager (`apps/worker/src/ws-manager.ts`)
- Persistent Analyst Plan WebSocket manager (`CoinGeckoWsManager`) subscribing to all 3 blueprint channels:
  - **`G1` (`OnchainSimpleTokenPrice`)**: tracks rolling baseline reserve per pool, computes `reserveDropPct`, emits `reserve_update`.
  - **`G2` (`OnchainTrade`)**: extracts `txf` (`tx_from_address`), `bn`, `ty`, `vo`, `toq`, `tx`, emits `trade`.
  - **`G5` (`OnchainPoolStats`)**: extracts `m5` & `h1` `sl`/`svo`/`bvo`, computes `m5SellRatio = svo / (bvo + svo)`, emits `pool_stats`.
- Enforces Analyst Plan caps (`MAX_WS_CONNECTIONS = 10`, `MAX_SUBS_PER_CHANNEL = 100`) with overflow warning.
- Includes ping/pong heartbeat watchdog, jittered exponential backoff reconnect (`computeBackoffMs`, 1s → 30s), automatic re-subscription of all active pools on reconnect, and injectable `WebSocketFactory` for deterministic unit tests.
- Exposes `onNormalizedEvent` hook so Phase 4 can plug `packages/core` Drain Velocity Engine directly into live WS ticks.

### 2. Reactive Cacheless `liquidity_events` Poller (`apps/worker/src/reactive-poller.ts`)
- Dormant by default (zero REST calls during calm periods).
- Triggered **reactively only** when `shouldTriggerReactivePoll({ reserveDropPct, currentScore })` is true (`reserveDropPct > 5` OR `currentScore >= 20`).
- Strictly checks `isSupportedDex(dex)` (`pumpswap` | `meteora-damm-v2`) before calling `@shear/cg`'s cacheless `client.getLiquidityEvents()` (`FL-001`), silently skipping unsupported DEXes with zero HTTP calls.
- Enforces per-pool cooldown (`10_000ms` default), auto-deactivates after quiet window, and deduplicates seen event IDs / `tx_hash` per pool (bounded Set) so Phase 4 never double-counts cumulative 5m LP removals.

### 3. Event Bus, Guard Sync, Credit Monitor, Healthcheck & Deployment (`apps/worker/src/*`)
- **`src/event-bus.ts`:** Discriminated union `ShearLiveEvent` (`reserve_update` | `trade` | `pool_stats` | `liquidity_remove` | `credit_budget` | `worker_status`), `UpstashRedisEventBus` (`LPUSH` + `LTRIM` 200-item ring buffer per pool & global + `PUBLISH` via Upstash REST pipeline), and `MemoryEventBus` fallback.
- **`src/guard-sync.ts`:** `GuardSyncLoop` polling `@shear/db` (`guards` where `status = "active"`) every 15s and reconciling diffs against `CoinGeckoWsManager`, with `WORKER_WATCH_POOLS` env fallback when `DATABASE_URL` is unset.
- **`src/credit-monitor.ts`:** `CreditBudgetMonitor` polling `client.checkCreditBudget(80)` every 10 minutes (`600_000ms`), publishing `credit_budget` events and logging warnings above threshold.
- **`src/health.ts` & `src/index.ts`:** Lightweight Node HTTP server exposing `GET /health` (`ok`, `wsConnected`, `subscribedPools`, `reconnectCount`, `activeReactivePolls`, `lastCreditStatus`, `uptimeSec`), graceful `SIGINT`/`SIGTERM` shutdown, and clean exit when `CG_PRO_API_KEY` is unset (`DEC-005`).
- **Deployment:** Multi-stage Node 20 Alpine `apps/worker/Dockerfile` + `apps/worker/fly.toml`, plus updated `.env.example` (`WORKER_PORT`, `WORKER_WATCH_POOLS`, `WORKER_SYNC_INTERVAL_MS`, `WORKER_CREDIT_CHECK_INTERVAL_MS`).

### 4. Live Stream SSE Endpoint (`apps/web/src/app/api/events/stream/route.ts`)
- `GET /api/events/stream` (optional `?pool=<address>` filter) returning `text/event-stream` with initial `worker_status` event, recent buffered events from Upstash Redis (`LRANGE`), periodic keepalive comments, and clean abort cleanup (never leaks `CG_PRO_API_KEY` or Redis tokens).

---

## Verification Results

All checks were run in `deyoungjohn/shear` on branch `feat/phase-3-ws-worker`:

| Command | Result |
| :--- | :--- |
| `npm install` | Passed |
| `npm run build` | Passed (all 5 workspaces + Next.js 15 production build including `/api/events/stream`) |
| `npm run typecheck` | Passed (all 5 workspaces + `scripts/tsconfig.json`, 0 errors) |
| `npm run lint` | Passed (`✔ No ESLint warnings or errors`) |
| `npm test` | Passed (6 test files, **29/29** tests green: `@shear/cg` 9, `@shear/db` 3, `@shear/web` 7, `@shear/worker` 5, `scripts` 5) |
| `node apps/worker/dist/index.js` (no key) | Passed (exited code 0 with clear setup instructions per `DEC-005`) |
| Secret / `.env` check | Clean (`git status` / `git diff` verified — zero real keys or `.env` files) |

---

## Notes & Contracts for Phase 4 (Deterministic Drain Velocity Engine, LLM Rationale & Stonk Pool Scanner)

1. **Plugging `packages/core` into `apps/worker`:** `startWorkerFromEnv({ getPoolRiskScore, onNormalizedEvent })` already exposes clean hooks:
   - Pass `onNormalizedEvent` to feed `reserve_update`, `trade` (`txf`, `side`, `volumeUsd`), `pool_stats` (`m5SellRatio`), and `liquidity_remove` (`volumeUsd`) directly into the `packages/core` Drain Velocity Engine.
   - Pass `getPoolRiskScore(poolAddress)` so `ReactiveLiquidityPoller` automatically wakes up whenever a pool's score crosses `>= 20` (even before `G1` reserve drops `> 5%`).
2. **Persisting Signals:** Write `WARN` (`>= 40`) and `EXIT` (`>= 70` or Hard Tripwire A `>= 30%`) outcomes to the `signals` table in `@shear/db` and publish alert events onto `EventBus` so `/api/events/stream` delivers them live to the UI.
3. **Stonk Pool Scanner:** `@shear/cg` already exports `client.getStonkPools()` (strictly omitting `checks=no_honeypot` per `FL-002`, cached 5m).
