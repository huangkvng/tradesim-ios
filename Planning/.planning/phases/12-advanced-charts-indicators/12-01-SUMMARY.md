---
phase: 12-advanced-charts-indicators
plan: 01
subsystem: api
tags: [swift, ohlcv, candlestick, twelve-data, chart-data, actors]

# Dependency graph
requires:
  - phase: 08-trading-experience
    provides: AssetCatalog, AssetItem, PriceHistoryService patterns
  - phase: 03-market-data-integration
    provides: APIKeys xcconfig injection pattern, actor service pattern
provides:
  - OHLCVPoint struct — OHLCV candlestick data model with isGreen computed var
  - ChartTimeframe enum — 10 timeframes with twelveDataInterval, coinGeckoDays, twelveDataOutputsize mappings
  - ChartIndicator enum — 11 technical indicator cases with isOverlay classification
  - TwelveDataService actor — OHLCV fetching with 1h cache, mock fallback, symbol mapping
  - APIKeys.twelveData — reads TWELVE_DATA_API_KEY from Info.plist
affects:
  - 12-02 (IndicatorEngine depends on OHLCVPoint and ChartTimeframe)
  - 12-03 (ChartViewModel depends on TwelveDataService and all 3 enums)
  - 12-04 (CandlestickChartView depends on OHLCVPoint and ChartIndicator)

# Tech tracking
tech-stack:
  added: [Twelve Data API (time_series endpoint), URLComponents async/await]
  patterns:
    - Actor service with in-memory cache keyed by symbol+timeframe
    - LCG deterministic mock fallback (symbol-hash seed, same pattern as PriceHistoryService)
    - xcconfig key injection via Info.plist string substitution

key-files:
  created:
    - TradeSim/Models/OHLCVPoint.swift
    - TradeSim/Models/ChartTimeframe.swift
    - TradeSim/Models/ChartIndicator.swift
    - TradeSim/Services/TwelveDataService.swift
  modified:
    - TradeSim/Services/APIKeys.swift
    - TradeSim/Info.plist
    - TradeSim.xcodeproj/project.pbxproj

key-decisions:
  - "TwelveDataService reverses values array (.reversed()) after decode — Twelve Data returns newest-first; indicators need chronological order"
  - "Cache key is symbol:timeframeRawValue (e.g. AAPL:1D) — prevents cross-timeframe cache collisions"
  - "ChartIndicator has 11 cases (plan said 10 but also specified vwap as 11th) — done criteria confirmed 11"
  - "TwelveDataService falls back to mock for OILFUT/SP500FUT if CL1!/ES1! symbols return API error"
  - "TWELVE_DATA_API_KEY already existed in Config.xcconfig — only needed Info.plist entry and APIKeys accessor"

patterns-established:
  - "OHLCVPoint replaces ChartPoint for candlestick rendering; ChartPoint remains for legacy line chart fallback"
  - "isIndicative: Bool on OHLCVPoint signals mock/estimated data — same pattern as ChartPoint"

requirements-completed: [TRD-03, TRD-04]

# Metrics
duration: 5min
completed: 2026-03-18
---

# Phase 12 Plan 01: Advanced Charts Data Foundation Summary

**OHLCV data layer for candlestick charts: OHLCVPoint, 10-timeframe ChartTimeframe enum, 11-indicator ChartIndicator enum, and TwelveDataService actor with 1h-TTL cache and deterministic mock fallback**

## Performance

- **Duration:** ~5 min
- **Started:** 2026-03-18T06:46:48Z
- **Completed:** 2026-03-18T06:51:07Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments
- Created OHLCVPoint with open/high/low/close/volume fields and isGreen computed var
- Created ChartTimeframe (10 cases) with API mappings for Twelve Data intervals, CoinGecko days, and outputsize computation
- Created ChartIndicator (11 cases) with isOverlay classification separating price-chart overlays from oscillator sub-chart indicators
- Created TwelveDataService actor with per-symbol+timeframe 1h cache, API fetch with reversed chronological ordering, and deterministic LCG mock fallback
- Added APIKeys.twelveData accessor and Info.plist TWELVE_DATA_API_KEY entry

## Task Commits

Each task was committed atomically:

1. **Task 1: OHLCVPoint, ChartTimeframe, ChartIndicator models** - `fa167ac` (feat)
2. **Task 2: APIKeys twelveData accessor + TwelveDataService actor** - `34c9c2b` (feat)

## Files Created/Modified
- `TradeSim/Models/OHLCVPoint.swift` - OHLCV candlestick data point struct with isGreen computed var
- `TradeSim/Models/ChartTimeframe.swift` - 10-case enum with twelveDataInterval, coinGeckoDays, twelveDataOutputsize mappings
- `TradeSim/Models/ChartIndicator.swift` - 11-case enum with isOverlay classification
- `TradeSim/Services/TwelveDataService.swift` - Actor fetching OHLCV from Twelve Data API with 1h cache and mock fallback
- `TradeSim/Services/APIKeys.swift` - Added twelveData static accessor
- `TradeSim/Info.plist` - Added TWELVE_DATA_API_KEY string substitution entry
- `TradeSim.xcodeproj/project.pbxproj` - Registered all 4 new Swift files in Xcode project

## Decisions Made
- TwelveDataService always calls `.reversed()` after decoding — Twelve Data API returns newest-first; IndicatorEngine requires chronological order (ascending date)
- Cache key format is `symbol:rawValue` (e.g. `AAPL:1D`) to prevent cross-timeframe collisions on same symbol
- ChartIndicator has 11 cases (plan done criteria specified count == 11, includes vwap)
- TWELVE_DATA_API_KEY was already set in Config.xcconfig by prior setup — only Info.plist entry and APIKeys accessor were needed

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- Build failed initially because TwelveDataService.swift was registered in pbxproj during Task 1 but file not yet created. Resolved by immediately proceeding to Task 2 before running the Task 1 build verification. Final combined build succeeded with BUILD SUCCEEDED.

## User Setup Required
None — TWELVE_DATA_API_KEY already set in Config.xcconfig from prior research/setup phase.

## Next Phase Readiness
- All downstream plans (12-02 IndicatorEngine, 12-03 ChartViewModel, 12-04 CandlestickChartView) have their data foundation
- TwelveDataService.fetchOHLCV(symbol:timeframe:) is the single entry point for all OHLCV data
- ChartIndicator.isOverlay property ready for IndicatorEngine routing logic

## Self-Check: PASSED

- OHLCVPoint.swift: FOUND
- ChartTimeframe.swift: FOUND
- ChartIndicator.swift: FOUND
- TwelveDataService.swift: FOUND
- APIKeys.swift: FOUND
- Commit fa167ac: FOUND (feat(12-01): add OHLCVPoint, ChartTimeframe, ChartIndicator models)
- Commit 34c9c2b: FOUND (feat(12-01): add TwelveDataService actor and APIKeys.twelveData accessor)
- xcodebuild: BUILD SUCCEEDED

---
*Phase: 12-advanced-charts-indicators*
*Completed: 2026-03-18*
