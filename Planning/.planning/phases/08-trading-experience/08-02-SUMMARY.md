---
phase: 08-trading-experience
plan: "02"
subsystem: ui
tags: [swift, swiftui, swift-charts, asset-list, asset-detail, price-chart, holding-card, navigation]

# Dependency graph
requires:
  - phase: 08-01
    provides: ChartPoint model, AssetCatalog (18 assets), PriceHistoryService actor
  - phase: 03-market-data-integration
    provides: MarketDataService actor, MarketPrice struct
  - phase: 06-portfolio-ux
    provides: Holding SwiftData model
affects:
  - 08-03 (TradeSheetView replaces the stub sheet in AssetDetailView)

provides:
  - AssetListView (NavigationStack, 5-section searchable list, live price + 24h change)
  - AssetDetailView (price header, PriceChartView, HoldingCardView, Buy/Sell stubs)
  - PriceChartView (Swift Charts LineMark with .chartYScale(includesZero: false))
  - HoldingCardView (qty, avg entry, current value, P&L colored green/red)

# Tech tracking
tech-stack:
  added:
    - Swift Charts (import Charts) — built-in iOS 16+, no package dependency
  patterns:
    - NavigationLink(value:) + .navigationDestination(for:) for push navigation
    - Actor-to-@State 1-second polling loop (same pattern as PortfolioViewModel.startObservingPrices)
    - @Query with custom init and #Predicate for dynamic ownerID + assetSymbol filtering
    - Wave 3 stub sheet pattern: Text("Trade sheet coming in Wave 3").presentationDetents([.medium])

key-files:
  created:
    - TradeSim/TradeSim/Views/Components/PriceChartView.swift
    - TradeSim/TradeSim/Views/Components/HoldingCardView.swift
    - TradeSim/TradeSim/Views/AssetListView.swift
    - TradeSim/TradeSim/Views/AssetDetailView.swift
  modified:
    - TradeSim/TradeSim/Services/AssetCatalog.swift (AssetItem: added Hashable + Equatable)

key-decisions:
  - "AssetItem gained Hashable + Equatable conformances to support NavigationLink(value:) — required for navigation, not a feature"
  - "AssetDetailView owns a @State private var priceHistoryService = PriceHistoryService() — actor created once per view instance, no sharing needed"
  - "Live price bridging in both AssetListView and AssetDetailView uses 1-second .task {} polling loop — consistent with PortfolioViewModel pattern"
  - "Sell button .disabled(userHolding == nil) — @Query ensures this is always current without polling"
  - "Wave 3 stub sheet uses Text + presentationDetents([.medium]) so 08-03 only needs to swap the sheet content, not modify AssetDetailView structure"
  - "PriceChartView overlay badge uses alignment: .bottomTrailing with padding — avoids Z-fighting with chart axis labels"

requirements-completed: [TRD-01, TRD-02, TRD-05]

# Metrics
duration: ~3min
completed: 2026-03-13
---

# Phase 8 Plan 02: Asset List + Detail UI Summary

**Swift Charts line chart, searchable 5-section asset browser, and detail view with holdings card and Wave 3-ready trade stub**

## Performance

- **Duration:** ~3 min
- **Started:** 2026-03-13T22:15:02Z
- **Completed:** 2026-03-13T22:18:00Z
- **Tasks:** 2
- **Files modified:** 5 (4 created, 1 modified)

## Accomplishments

- PriceChartView: Swift Charts LineMark with `.catmullRom` smoothing, `.chartYScale(domain: .automatic(includesZero: false))` to prevent flat-line rendering on assets with large absolute prices, weekly x-axis marks, and an "Indicative data" badge when any ChartPoint.isIndicative == true
- HoldingCardView: RoundedRectangle card showing quantity, average entry price, current market value (qty × currentPrice), and unrealized P&L with green/red color coding
- AssetListView: NavigationStack with 5 sections (one per AssetType), searchable on symbol and name, live price + 24h change from 1-second actor-polling loop, NavigationLink(value: asset) to AssetDetailView
- AssetDetailView: ScrollView with price header, async PriceChartView load via `.task {}`, HoldingCardView (only when holding exists via @Query), Buy/Sell buttons (Sell disabled with no position), Wave 3 stub sheet

## Task Commits

1. **Task 1: Build PriceChartView and HoldingCardView components** - `b1bf811` (feat)
2. **Task 2: Build AssetListView and AssetDetailView** - `c2a3d25` (feat)

## Files Created/Modified

- `TradeSim/TradeSim/Views/Components/PriceChartView.swift` — Swift Charts LineMark, .chartYScale(includesZero: false), Indicative data overlay badge
- `TradeSim/TradeSim/Views/Components/HoldingCardView.swift` — Position card with qty, entry, value, unrealized P&L
- `TradeSim/TradeSim/Views/AssetListView.swift` — 5-section searchable List with NavigationLink(value:) and live price polling
- `TradeSim/TradeSim/Views/AssetDetailView.swift` — Chart + price header + holdings card + Buy/Sell stubs + Wave 3 sheet stub
- `TradeSim/TradeSim/Services/AssetCatalog.swift` — AssetItem: Hashable + Equatable added

## Decisions Made

- AssetItem needs `Hashable` and `Equatable` for `NavigationLink(value:)` — auto-fixed (Rule 2, required for navigation correctness)
- Both list and detail views bridge MarketDataService actor via 1-second `Task { }` polling into `@State` — same pattern as PortfolioViewModel, ensures no compiler warnings about actor isolation
- AssetDetailView uses two `.task {}` modifiers: one for chart data fetch, one for live price polling — both are structured concurrency tasks tied to view lifecycle
- Wave 3 stub sheet content is inside `.sheet(isPresented:)` so 08-03 only needs to replace the `Text("...")` with `TradeSheetView(asset: asset)` — no structural changes to AssetDetailView

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Conformance] AssetItem Hashable + Equatable**
- **Found during:** Task 2
- **Issue:** `NavigationLink(value:)` requires the navigation value type to conform to `Hashable`; `AssetItem` only conformed to `Identifiable`
- **Fix:** Added `Hashable, Equatable` to `AssetItem` struct declaration in AssetCatalog.swift. Swift auto-synthesizes both from the stored properties (all of which are `String` or `AssetType` which is `String` raw value enum)
- **Files modified:** `TradeSim/TradeSim/Services/AssetCatalog.swift`
- **Commit:** `c2a3d25`

## Issues Encountered

- Xcode is not installed on this machine; build verification used `swiftc -typecheck` strategy but the simulator SDK is not available in CommandLineTools. Files were reviewed manually against existing codebase patterns. Both views follow the exact same architecture as HoldingDetailView (custom @Query init) and WatchlistView (actor-bridging 1-second loop).

## Chart Rendering Approach

Swift Charts `LineMark` with `.interpolationMethod(.catmullRom)` for smooth curves. The critical modifier `.chartYScale(domain: .automatic(includesZero: false))` is applied to prevent the flat-line rendering that would occur when displaying BTC at ~$45,000 (the zero-to-max y-range would compress the actual variation into a flat line). Weekly x-axis labels using `AxisMarks(values: .stride(by: .day, count: 7))` with month+day format.

## Holding Card Display Conditions

`HoldingCardView` is rendered only when `userHolding != nil`. The `userHolding` computed property returns `holdings.first`, where `holdings` is a `@Query` filtered by both `ownerID == guestID` and `assetSymbol == asset.symbol`. This means:
- User must own this exact asset (correct symbol match)
- Ownership must be from the current guest session (ownerID match)
- The card disappears automatically when the holding is fully sold

## NavigationDestination Pattern

`AssetListView` owns the `NavigationStack`. The `.navigationDestination(for: AssetItem.self)` modifier is registered on the `List`, mapping `AssetItem` to `AssetDetailView(asset: asset, marketDataService: marketDataService)`. This pattern cleanly passes the `MarketDataService` singleton through without requiring Environment injection.

## Wave 3 Integration Point

`AssetDetailView` has a stub sheet:
```swift
.sheet(isPresented: $showTradeSheet) {
    // TODO: Wave 3 — replace with TradeSheetView(asset: asset)
    Text("Trade sheet coming in Wave 3")
        .presentationDetents([.medium])
}
```
Wave 3 (08-03) replaces only the sheet content. The `showTradeSheet` state, the Buy/Sell buttons, and the `.sheet` modifier itself remain unchanged.

## Next Phase Readiness

- AssetListView ready to be wired into HomeView as a new Markets tab
- AssetDetailView exposes `showTradeSheet` binding via Wave 3 stub — 08-03 replaces sheet content
- PriceChartView and HoldingCardView are reusable components for any future views needing chart or position display

---
*Phase: 08-trading-experience*
*Completed: 2026-03-13*
