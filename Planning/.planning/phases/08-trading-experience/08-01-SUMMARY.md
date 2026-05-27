---
phase: 08-trading-experience
plan: "01"
subsystem: api
tags: [swift, swiftui, coingecko, alpha-vantage, chart-data, asset-catalog]

# Dependency graph
requires:
  - phase: 03-market-data-integration
    provides: APIKeys.swift, AssetType enum, URLSession networking pattern
provides:
  - ChartPoint model (Identifiable; date, price, isIndicative)
  - AssetCatalog namespace (18 assets across 5 classes; asset(for:) lookup)
  - PriceHistoryService actor (30-day [ChartPoint] per asset; 24h cache; fallback mock)
affects:
  - 08-02 (AssetListView consumes AssetCatalog.all)
  - 08-03 (AssetDetailView / PriceChartView consume PriceHistoryService.fetchHistory)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Actor-based service with in-memory 24h TTL cache keyed by symbol
    - API routing by AssetType enum case (crypto/stock/forex/gold/futures)
    - Deterministic pseudo-random walk mock generator for indicative assets

key-files:
  created:
    - TradeSim/TradeSim/Models/ChartPoint.swift
    - TradeSim/TradeSim/Services/AssetCatalog.swift
    - TradeSim/TradeSim/Services/PriceHistoryService.swift
  modified: []

key-decisions:
  - "PriceHistoryService is an actor (not @Observable class) for Swift 6 strict concurrency correctness; ViewModel bridges via await"
  - "isIndicative flag on ChartPoint drives badge rendering in PriceChartView (Wave 2) — not a separate model property"
  - "AssetCatalog is a caseless enum (namespace) not a struct — prevents accidental instantiation and matches APIKeys.swift pattern"
  - "generateMockHistory uses symbol-hash-seeded LCG for deterministic ±2% walk — same run always returns same shape per symbol"
  - "Forex symbol split is purely positional (prefix 3 / suffix 3) — works for all 5 EURUSD-style pairs in catalog"
  - "Alpha Vantage 200-OK quota response checked for Information/Note key before Codable decode — same pattern as AlphaVantageProvider.swift"

patterns-established:
  - "Pattern: chartYScale domain must be set to .automatic(includesZero: false) in any Chart view rendering ChartPoint arrays"
  - "Pattern: All PriceHistoryService errors silently fall back to generateMockHistory — no thrown errors cross actor boundary"

requirements-completed: [TRD-01, TRD-02, TRD-05]

# Metrics
duration: ~8min
completed: 2026-03-13
---

# Phase 8 Plan 01: Trading Experience Data Foundation Summary

**ChartPoint model + 18-asset catalog + PriceHistoryService actor routing CoinGecko/AlphaVantage/mock by asset class with 24h cache**

## Performance

- **Duration:** ~8 min
- **Started:** 2026-03-13T22:10:14Z
- **Completed:** 2026-03-13T22:18:00Z
- **Tasks:** 2
- **Files modified:** 3 created

## Accomplishments

- ChartPoint Identifiable struct with date, price, and isIndicative flag (defaults false; true signals mock/estimated data)
- AssetCatalog namespace with 18 assets: 5 crypto + 5 stocks + 5 forex + 1 gold + 2 futures; asset(for:) symbol lookup
- PriceHistoryService actor: routes by AssetType, 24h in-memory cache, graceful mock fallback on any API error

## Task Commits

1. **Task 1: Create ChartPoint model and AssetCatalog** - `f25ad3a` (feat)
2. **Task 2: Implement PriceHistoryService** - `26f28d0` (feat)

## Files Created/Modified

- `TradeSim/TradeSim/Models/ChartPoint.swift` — Identifiable struct: id UUID, date, price Double, isIndicative Bool (default false)
- `TradeSim/TradeSim/Services/AssetCatalog.swift` — 18-asset static catalog; AssetItem Identifiable (id == symbol); asset(for:) lookup
- `TradeSim/TradeSim/Services/PriceHistoryService.swift` — Actor; fetchHistory(for:) routes by AssetType; CoinGecko + AV daily + AV FX_DAILY + mock; 24h TTL cache

## Decisions Made

- PriceHistoryService is an actor for Swift 6 strict concurrency; ViewModels bridge via `await`
- isIndicative flag on ChartPoint (not a separate type) — views use it to show an "Indicative" badge
- AssetCatalog as caseless enum (namespace pattern, consistent with APIKeys.swift)
- Deterministic symbol-hash LCG seed for mock history — same symbol always produces same chart shape
- Alpha Vantage quota 200-OK check (Information/Note key) applied before JSON decode — consistent with AlphaVantageProvider pattern

## Deviations from Plan

None — plan executed exactly as written.

## Issues Encountered

- Xcode is not installed on this machine; build verification used `swiftc -typecheck` instead of xcodebuild. Both ChartPoint/AssetCatalog and PriceHistoryService type-checked with zero errors.

## API Routing Summary

| Asset Type | Data Source | isIndicative |
|------------|-------------|--------------|
| .crypto    | CoinGecko /market_chart | false (real) / true (fallback) |
| .stock     | Alpha Vantage TIME_SERIES_DAILY | false (real) / true (fallback) |
| .forex     | Alpha Vantage FX_DAILY | false (real) / true (fallback) |
| .gold      | Mock (generateMockHistory) | always true |
| .futures   | Mock (generateMockHistory) | always true |

## Cache Strategy

In-memory `[String: CacheEntry]` dictionary inside the actor. TTL = 24 hours. Cache is keyed by symbol string. On cache hit within TTL, no network call is made. Cache resets on app termination (intentional — fresh data on next launch while staying within API free-tier limits).

## Next Phase Readiness

- AssetCatalog.all ready for AssetListView (Plan 08-02)
- PriceHistoryService.fetchHistory(for:) ready for PriceChartView (Plan 08-03)
- Both services have zero UI dependencies — Wave 2 UI can consume them without modification

---
*Phase: 08-trading-experience*
*Completed: 2026-03-13*
