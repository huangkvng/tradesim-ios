---
phase: 12-advanced-charts-indicators
plan: 03
subsystem: ui
tags: [swift, swiftui, swift-charts, candlestick, trading-view, ohlcv, technical-indicators, ios]

# Dependency graph
requires:
  - phase: 12-advanced-charts-indicators
    plan: 02
    provides: ChartViewModel, IndicatorEngine, PriceHistoryService.fetchOHLCV, all 10 indicator proxy methods
  - phase: 12-advanced-charts-indicators
    plan: 01
    provides: OHLCVPoint, ChartTimeframe, ChartIndicator, TwelveDataService

provides:
  - CandlestickChartView — complete TradingView-style dark chart with RectangleMark candlesticks, overlay indicators, volume panel, oscillator panel, and chartXSelection crosshair
  - OHLCVTooltipView — OHLCV callout annotation shown on crosshair touch
  - TimeframeSelectorView — horizontal scrollable pill buttons for 10 chart timeframes
  - IndicatorToggleView — modal sheet with 10 indicator toggles (overlay + oscillator sections)
  - Color+Hex.swift — CSS hex string Color initializer used by all chart views
  - AssetDetailView updated — CandlestickChartView replaces PriceChartView; .task(id: selectedTimeframe) drives automatic reload

affects:
  - 12-04 (any further chart polish or additional panels will build on these components)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - chartXSelection(value:) with onChange for crosshair (iOS 17 pattern; avoids DragGesture+chartOverlay)
    - Single Chart block for price + all overlay LineMark indicators (Pitfall 3 avoidance)
    - Separate Chart views for oscillator sub-panel and volume panel (avoid mixing Y-axis domains)
    - .chartYScale(domain: .automatic(includesZero: false)) always on price chart (Pitfall 1 avoidance)
    - .task(id: dependency) pattern for reactive async reload on binding change

key-files:
  created:
    - TradeSim/Views/Components/CandlestickChartView.swift
    - TradeSim/Views/Components/OHLCVTooltipView.swift
    - TradeSim/Views/Components/TimeframeSelectorView.swift
    - TradeSim/Views/Components/IndicatorToggleView.swift
    - TradeSim/Views/Extensions/Color+Hex.swift
  modified:
    - TradeSim/Views/AssetDetailView.swift

key-decisions:
  - "CandlestickChartView uses a single Chart block for price + all overlays — adding a second Chart for MA/EMA would desync X axes"
  - "Oscillator panel shows only the first active oscillator — showing all simultaneously would require complex multi-Y-axis layout unsupported by Swift Charts"
  - "Color+Hex extension placed in Views/Extensions/ — not in a global Extensions/ folder — because it is only used by chart Views; keeps dependency scope tight"
  - "pbxproj quoting required for Color+Hex.swift — old-style plist parser rejects bare + characters in unquoted strings; name and path values quoted with double quotes"

patterns-established:
  - "TradingView color constants: #131722 background, #26a69a up, #ef5350 down — enforced via Color(hex:) extension throughout chart layer"
  - "Chart sub-panel sizing: price 280pt, volume 60pt, oscillator 100pt"

requirements-completed: [TRD-03, TRD-04]

# Metrics
duration: 15min
completed: 2026-03-18
---

# Phase 12 Plan 03: Chart UI — CandlestickChartView + AssetDetailView Wiring Summary

**TradingView-style dark candlestick chart (RectangleMark, chartXSelection crosshair, 10 indicator overlays/panels) wired into AssetDetailView replacing PriceChartView**

## Performance

- **Duration:** ~15 min
- **Started:** 2026-03-18T21:00:00Z
- **Completed:** 2026-03-18T21:15:00Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments
- Created CandlestickChartView.swift: RectangleMark wicks (width 2) + bodies (width 8), TradingView dark theme (#131722 bg, #26a69a up, #ef5350 down), chartXSelection crosshair with OHLCVTooltipView annotation, overlay LineMark for MA/EMA/BB/VWAP, volume bar panel (60pt), oscillator sub-panel (100pt) for RSI/MACD/Stochastic/ATR with per-indicator labeling
- Created OHLCVTooltipView.swift: compact callout showing date, O/H/L/C with color-coded values and volume; smart price formatting based on magnitude
- Created TimeframeSelectorView.swift: horizontal ScrollView with Capsule pill buttons for all 10 ChartTimeframe cases; active pill shows dark text on white background
- Created IndicatorToggleView.swift: NavigationStack sheet with two List sections (Price Chart Overlays / Oscillator Panels), each using computed Binding for Set membership
- Created Color+Hex.swift in Views/Extensions/: CSS hex string Color initializer; properly quoted in pbxproj to handle the + character in filename
- Updated AssetDetailView.swift: @State ChartViewModel, CandlestickChartView wired in, .task(id: chartViewModel.selectedTimeframe) for automatic timeframe-triggered reload; removed chartPoints/isLoadingChart/priceHistoryService

## Task Commits

Each task was committed atomically:

1. **Task 1: CandlestickChartView + OHLCVTooltipView + TimeframeSelectorView + IndicatorToggleView** - `43f595a` (feat)
2. **Task 2: Wire CandlestickChartView into AssetDetailView** - `769ade5` (feat)

**Plan metadata:** (docs commit below)

## Files Created/Modified
- `TradeSim/Views/Components/CandlestickChartView.swift` - Main chart component with all panels and crosshair
- `TradeSim/Views/Components/OHLCVTooltipView.swift` - OHLCV callout annotation
- `TradeSim/Views/Components/TimeframeSelectorView.swift` - 10-timeframe pill selector
- `TradeSim/Views/Components/IndicatorToggleView.swift` - 10-indicator toggle sheet
- `TradeSim/Views/Extensions/Color+Hex.swift` - CSS hex Color initializer
- `TradeSim/Views/AssetDetailView.swift` - Replaced PriceChartView with CandlestickChartView

## Decisions Made
- Single Chart block for price + overlays: adding a second Chart would desync X axes and break alignment
- Only show first active oscillator: Swift Charts does not support multiple Y-axis domains in one Chart; showing multiple simultaneously would require separate positioned views
- Color+Hex in Views/Extensions/: dependency scope should be as narrow as possible; only chart Views use this extension
- pbxproj quoting for `+` in filename: old-style plist parser rejects bare `+`; double-quoted `name` and `path` values resolve the parse failure

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Fixed pbxproj parse failure from Color+Hex.swift filename**
- **Found during:** Task 1 (build verification)
- **Issue:** Old-style plist parser in Xcode rejected `+` in unquoted plist strings — `xcodebuild` returned "Unable to read project"
- **Fix:** Wrapped `name` and `path` values for `Color+Hex.swift` file reference in double quotes; also fixed doubled-path issue (group path + file path were concatenating to `Extensions/Extensions/Color+Hex.swift`)
- **Files modified:** `TradeSim.xcodeproj/project.pbxproj`
- **Verification:** BUILD SUCCEEDED after fix
- **Committed in:** `43f595a` (Task 1 commit)

---

**Total deviations:** 1 auto-fixed (1 blocking)
**Impact on plan:** Necessary fix to make the project readable by Xcode. No scope creep.

## Issues Encountered
- pbxproj old-style plist format rejects `+` in unquoted identifier strings — required quoting the name/path fields for `Color+Hex.swift`. Standard Xcode behavior when filenames contain special characters.

## User Setup Required
None — no external service configuration required. All API keys were configured in prior phases.

## Next Phase Readiness
- Full chart UI is complete: candlestick rendering, timeframe selection, indicator toggle, crosshair with OHLCV tooltip
- AssetDetailView now loads real OHLCV data via ChartViewModel on appear and on timeframe change
- Ready for Phase 12 Plan 04 (indicator polish, additional chart features, or Phase 13)

## Self-Check: PASSED

- CandlestickChartView.swift: FOUND
- OHLCVTooltipView.swift: FOUND
- TimeframeSelectorView.swift: FOUND
- IndicatorToggleView.swift: FOUND
- Color+Hex.swift: FOUND
- AssetDetailView.swift (modified): FOUND
- Commit 43f595a: FOUND (feat(12-03): add CandlestickChartView...)
- Commit 769ade5: FOUND (feat(12-03): wire CandlestickChartView...)
- xcodebuild: BUILD SUCCEEDED

---
*Phase: 12-advanced-charts-indicators*
*Completed: 2026-03-18*
