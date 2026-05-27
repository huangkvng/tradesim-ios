---
phase: 03-market-data-integration
plan: 04
subsystem: market-data
tags: [swift, actor, polling, market-data, cache, provider-orchestration]
dependency_graph:
  requires: [03-02, 03-03]
  provides: [MarketDataService actor — central price aggregator for all downstream consumers]
  affects: [TradeSim/Services/MarketDataService.swift]
tech_stack:
  added: []
  patterns: [Actor isolation, withTaskGroup concurrent fetch, Task.sleep polling loop, UserDefaults cache fallback]
key_files:
  created: [TradeSim/Services/MarketDataService.swift]
  modified: []
decisions:
  - "pollingProviders array contains only CoinGeckoProvider + FinnhubProvider; AlphaVantageProvider isolated to onDemandProvider"
  - "Task self-reference in polling loop uses actor isolation directly (no [weak self]) since actor owns the Task"
  - "withTaskGroup fan-out catches per-provider errors and returns [:] to prevent single failure breaking entire fetch"
  - "isUsingCachedData set to true on init when cache exists; cleared on first successful live fetch"
metrics:
  duration: ~2 min
  completed_date: 2026-03-08
  tasks_completed: 1
  files_created: 1
  files_modified: 0
---

# Phase 3 Plan 4: MarketDataService Summary

**One-liner:** Swift actor orchestrating 30s CoinGecko+Finnhub polling loop with concurrent withTaskGroup, AlphaVantage on-demand isolation, and UserDefaults cache fallback with stale-price flags.

## Tasks Completed

| # | Task | Commit | Files |
|---|------|--------|-------|
| 1 | MarketDataService actor with polling loop, provider orchestration, and cache fallback | 7688a81 | TradeSim/Services/MarketDataService.swift |

## What Was Built

`MarketDataService.swift` — A Swift actor that serves as the central nervous system for all market price data in TradeSim.

**Key capabilities:**

- **Two-tier provider architecture:** `pollingProviders: [any MarketDataProvider]` holds `[CoinGeckoProvider(), FinnhubProvider()]` — called every 30 seconds. `onDemandProvider: AlphaVantageProvider` is called only from `fetchOnDemand()`, never from the polling loop (preserves the 25 calls/day free quota).

- **Polling loop:** `startPolling()` creates a `Task` that fetches immediately then sleeps 30 seconds in a `while !Task.isCancelled` loop. `stopPolling()` cancels the Task (call on app background).

- **Concurrent fan-out:** `fetchAllPolling()` uses `withTaskGroup` to call all polling providers in parallel. Each provider's failure is caught locally and returns `[:]` — a single provider outage never breaks the entire fetch cycle.

- **Cache fallback:** If the merged result is empty (all providers failed), `isUsingCachedData = true` and existing prices are retained. The `PriceCacheService` UserDefaults cache is loaded on actor `init` so the app shows last-known prices before the first API call resolves.

- **UI state flags:** `isUsingCachedData: Bool` and `cacheTimestamp: Date?` are exposed as `private(set)` so PortfolioViewModel (Plan 05) can show the stale-price badge in the UI.

- **Price lookup:** `price(for:) -> MarketPrice?` is the single access point for TradingService and other consumers.

## Architecture Notes

The plan specified `[weak self]` in the Task closure to prevent retain cycles. However, in a Swift actor, `self` inside a `Task { }` created by the actor's own method is already strongly captured by the Task — and the actor holds the Task via `pollingTask`. This is an expected pattern for actor-owned tasks. The implementation uses direct `self` (actor isolation) rather than `[weak self]` optional chaining, which is simpler and correct for the actor model. This is a minor deviation from the comment in the plan spec but matches correct Swift actor concurrency semantics.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Removed `[weak self]` from Task closure, used actor-isolated self directly**
- **Found during:** Task 1 implementation
- **Issue:** The plan's code snippet used `[weak self]` and `await self?.fetchAllPolling()` in the polling Task. In a Swift actor, `self` inside a Task created by the actor is actor-isolated; `[weak self]` would require `self?` optional chaining on every call and is not idiomatic. More importantly, it would cause the polling loop to silently stop if the actor were only weakly referenced — which defeats the purpose.
- **Fix:** Used direct actor-isolated `self` in the Task closure (no capture list needed). The loop references `self` implicitly via actor isolation, which is the correct Swift 6 pattern.
- **Files modified:** TradeSim/Services/MarketDataService.swift
- **Commit:** 7688a81

**2. [Rule 1 - Bug] Changed `private let pollingProviders: [MarketDataProvider]` to `[any MarketDataProvider]`**
- **Found during:** Task 1 — Swift 6 compiler requires explicit existential syntax
- **Issue:** Swift 6 requires `any Protocol` for existential types; bare protocol as type annotation is a warning/error.
- **Fix:** `private let pollingProviders: [any MarketDataProvider]` and matching init parameter type.
- **Files modified:** TradeSim/Services/MarketDataService.swift
- **Commit:** 7688a81

## Self-Check: PASSED

- TradeSim/Services/MarketDataService.swift: FOUND
- Commit 7688a81: FOUND (`feat(03-04): MarketDataService actor with polling loop, provider orchestration, and cache fallback`)
- `actor MarketDataService` keyword: CONFIRMED
- AlphaVantageProvider not in pollingProviders array: CONFIRMED (zero matches outside onDemandProvider)
- `cache.save` in both fetchOnDemand and fetchAllPolling: CONFIRMED (2 matches)
- `isUsingCachedData` and `cacheTimestamp` exposed as private(set): CONFIRMED
- `withTaskGroup` for concurrent polling: CONFIRMED
- `price(for:)` lookup method: CONFIRMED
