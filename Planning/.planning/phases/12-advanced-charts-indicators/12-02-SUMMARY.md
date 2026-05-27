---
phase: 12-advanced-charts-indicators
plan: 02
subsystem: api
tags: [swift, indicators, technical-analysis, ohlcv, viewmodel, observable, coingecko, twelve-data]

# Dependency graph
requires:
  - phase: 12-advanced-charts-indicators
    plan: 01
    provides: OHLCVPoint, ChartTimeframe, ChartIndicator, TwelveDataService actor
  - phase: 08-trading-experience
    provides: AssetItem, AssetType, PriceHistoryService actor pattern

provides:
  - IndicatorEngine struct — pure static computation of 10 technical indicators (MA, EMA, RSI, MACD, BB, Volume, Stochastic, ATR, VWAP)
  - IndicatorEngine.IndicatorPoint, BollingerBandPoint, MACDPoint — typed Identifiable output structs
  - PriceHistoryService.fetchOHLCV(for:timeframe:) — OHLCV routing by AssetType
  - ChartViewModel (@MainActor @Observable) — single source of truth for chart state

affects:
  - 12-03 (CandlestickChartView depends on ChartViewModel and all IndicatorEngine output types)
  - 12-04 (indicator overlay/sub-chart rendering calls ChartViewModel proxy methods)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Pure struct indicator engine with static methods — no UI imports, no async, no services
    - MACD computed via synthetic OHLCVPoint array passed back through EMA for signal line
    - CoinGecko OHLC [[ts_ms, o, h, l, c]] decode with volume=0 fallback
    - ChartViewModel proxies all IndicatorEngine calls to avoid computing in View body

key-files:
  created:
    - TradeSim/Services/IndicatorEngine.swift
    - TradeSim/ViewModels/ChartViewModel.swift
  modified:
    - TradeSim/Services/PriceHistoryService.swift

key-decisions:
  - "IndicatorEngine is a struct (not actor/class) — pure computation with no shared state; static methods are thread-safe by definition"
  - "MACD signal line computed by wrapping MACD values in synthetic OHLCVPoint candles and passing to ema() — avoids code duplication"
  - "PriceHistoryService holds a private TwelveDataService instance (not injected) — consistent with existing service patterns in the codebase"
  - "ChartViewModel.hasOscillatorIndicators excludes .volume from oscillator sub-chart — volume gets its own panel; oscillator is RSI/MACD/Stochastic/ATR"
  - "VWAP uses equal-weight fallback (vol=1) for forex/gold where volume=0 — prevents division-by-zero and keeps indicator meaningful"

patterns-established:
  - "IndicatorEngine pattern: pure struct, static methods, Foundation-only import, guard for insufficient data returning []"
  - "ChartViewModel.loadChart(for:) is the single data trigger — called from View .task{} on appear and on timeframe change"

requirements-completed: [TRD-03, TRD-04]

# Metrics
duration: 4min
completed: 2026-03-19
---

# Phase 12 Plan 02: IndicatorEngine + ChartViewModel Summary

**Pure indicator computation engine (10 formulas) + PriceHistoryService OHLCV routing (CoinGecko for crypto / TwelveData for all else) + @Observable ChartViewModel bridging async actor fetches to SwiftUI chart state**

## Performance

- **Duration:** ~4 min
- **Started:** 2026-03-19T00:54:55Z
- **Completed:** 2026-03-19T00:58:51Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments
- Created IndicatorEngine.swift: pure struct with 9 static methods covering all 10 indicator variants (MA, EMA, RSI, MACD 12/26/9, Bollinger Bands 20/2, Volume, Stochastic 14/3, ATR 14, VWAP). All guard against insufficient data with empty array returns.
- Created typed output structs IndicatorPoint, BollingerBandPoint, MACDPoint — all Identifiable for use in SwiftUI ForEach/Chart
- Added PriceHistoryService.fetchOHLCV(for:timeframe:) with private TwelveDataService property, routing crypto to CoinGecko OHLC endpoint and stocks/forex/gold/futures to TwelveDataService
- Created ChartViewModel: @MainActor @Observable class holding candles, selectedTimeframe, activeIndicators, selectedCandle; loadChart(for:) as single async data trigger; 9 indicator proxy methods; toggle() and computed hasOscillatorIndicators/hasVolumeIndicator helpers

## Task Commits

Each task was committed atomically:

1. **Task 1: IndicatorEngine — all 10 indicator computations** - `6e6aaa6` (feat)
2. **Task 2: PriceHistoryService fetchOHLCV extension + ChartViewModel** - `52d207c` (feat)

**Plan metadata:** (docs commit below)

## Files Created/Modified
- `TradeSim/Services/IndicatorEngine.swift` - Pure struct with 9 static indicator methods and 3 typed output structs
- `TradeSim/ViewModels/ChartViewModel.swift` - @MainActor @Observable state machine for chart with all indicator proxy methods
- `TradeSim/Services/PriceHistoryService.swift` - Added fetchOHLCV routing method + private TwelveDataService instance

## Decisions Made
- IndicatorEngine is a value type (struct) with static methods — pure computation requires no shared state; Swift compiler enforces thread-safety by default
- MACD signal line: wraps MACD values array in synthetic OHLCVPoint candles and calls ema() recursively — avoids duplicating EMA logic
- PriceHistoryService stores a private TwelveDataService instance rather than accepting it via injection — matches existing service patterns (all other services are instantiated inline)
- VWAP equal-weight fallback: when candle.volume == 0 (forex/gold), uses vol=1 so typical price contributes equally to cumulative average — prevents division-by-zero
- ChartViewModel.hasOscillatorIndicators: volume excluded from the oscillator sub-chart check; volume gets its own dedicated panel between price and oscillator

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- Build failed on first attempt because ChartViewModel.swift was registered in pbxproj at Task 1 time (pre-emptively) but the file didn't exist yet. The build error was expected and transient — resolved immediately when ChartViewModel.swift was created in Task 2 and the full build passed with BUILD SUCCEEDED.

## User Setup Required
None — all API keys were already configured in Config.xcconfig from prior phases.

## Next Phase Readiness
- IndicatorEngine ready for direct use in CandlestickChartView (all 9 methods return Identifiable arrays compatible with SwiftUI Charts)
- ChartViewModel ready to be instantiated in AssetDetailView with @State and loaded via .task {}
- PriceHistoryService.fetchOHLCV provides unified entry point for all OHLCV data regardless of asset class

## Self-Check: PASSED

- IndicatorEngine.swift: FOUND at TradeSim/Services/IndicatorEngine.swift
- ChartViewModel.swift: FOUND at TradeSim/ViewModels/ChartViewModel.swift
- PriceHistoryService.swift (modified): FOUND
- Commit 6e6aaa6: FOUND (feat(12-02): add IndicatorEngine)
- Commit 52d207c: FOUND (feat(12-02): add PriceHistoryService.fetchOHLCV routing and ChartViewModel)
- xcodebuild: BUILD SUCCEEDED

---
*Phase: 12-advanced-charts-indicators*
*Completed: 2026-03-19*
