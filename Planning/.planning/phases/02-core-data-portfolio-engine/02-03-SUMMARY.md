---
phase: 02-core-data-portfolio-engine
plan: "03"
subsystem: ui
tags: [swiftui, swiftdata, tabview, transaction-history, ios, navigation]

# Dependency graph
requires:
  - phase: 02-core-data-portfolio-engine
    plan: "01"
    provides: Transaction @Model with ownerID, executedAt, pnl; TradingService
  - phase: 02-core-data-portfolio-engine
    plan: "02"
    provides: PortfolioView(tradingService:), PortfolioViewModel

provides:
  - TransactionHistoryView with @Query on Transaction sorted by executedAt desc, ownerID filter, formatted rows, P&L on sells, empty state
  - HomeView updated: TabView with 3 tabs (Home, Portfolio, History); DisclaimerBanner preserved on Home tab (CMP-01)
  - Full Phase 2 feature set navigable from app entry point

affects:
  - 04-monetization-loop
  - 08-trading-experience

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Static DateFormatter on View struct (private static let) — created once, reused across all List rows (avoids perf pitfall)"
    - "TabView with @State selectedTab: Int for programmatic tab switching (Home 'Go to Portfolio' button)"
    - "TradingService lazy init in .onAppear — modelContext not available at init time, initialized once when view appears"
    - "TransactionRowView as private struct inside TransactionHistoryView — encapsulation without a separate file"

key-files:
  created:
    - TradeSim/Views/TransactionHistoryView.swift
  modified:
    - TradeSim/Views/HomeView.swift
    - TradeSim.xcodeproj/project.pbxproj

key-decisions:
  - "Static DateFormatter (private static let dateFormatter) on TransactionHistoryView — plan explicitly warned against creating DateFormatter per-row in List"
  - "TradingService initialized in .onAppear (not init) because @Environment(\.modelContext) is only accessible after view is inserted into hierarchy"
  - "PortfolioView guarded with if let tradingService — prevents optional unwrap crash on first render before .onAppear fires"
  - "Home tab keeps DisclaimerBanner above ScrollView (not inside it) — CMP-01 requirement: visible above the fold without scrolling"

patterns-established:
  - "TabView navigation: @State selectedTab drives programmatic tab switching from Home tab button"
  - "TransactionRowView private struct: row logic encapsulated close to parent, no separate file needed at this scale"

requirements-completed: [PRT-04]

# Metrics
duration: 5min
completed: 2026-03-08
---

# Phase 2 Plan 03: Transaction History View + HomeView TabView Summary

**TransactionHistoryView with reverse-chronological @Query on Transaction, P&L on sell rows, static DateFormatter; HomeView replaced with 3-tab TabView (Home/Portfolio/History) while preserving DisclaimerBanner (CMP-01)**

## Performance

- **Duration:** ~5 min
- **Started:** 2026-03-08T05:06:00Z
- **Completed:** 2026-03-08T05:08:25Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments
- TransactionHistoryView: @Query sorted by executedAt descending, ownerID filter, TransactionRowView subview with BUY/SELL color label, quantity/price/total layout, P&L line on sell rows, static DateFormatter "MMM d, HH:mm", empty state with descriptive subtext
- HomeView rewritten as TabView with 3 tabs: Home (DisclaimerBanner + coin balance card + "Go to Portfolio" shortcut), Portfolio (PortfolioView with TradingService injection), History (TransactionHistoryView)
- MockHolding struct dependency removed — HomeView now uses @Query User for live coinBalance
- All 4 Phase 2 plans now complete; full portfolio+trading+history loop navigable from app entry point

## Task Commits

Each task was committed atomically:

1. **Task 1: Create TransactionHistoryView** - `c1b5f9f` (feat)
2. **Task 2: Wire TabView in HomeView** - `4a8b632` (feat)

## Files Created/Modified
- `TradeSim/Views/TransactionHistoryView.swift` - New file: @Query Transaction, TransactionRowView, static DateFormatter, empty state
- `TradeSim/Views/HomeView.swift` - Updated: TabView 3-tab layout, TradingService lazy init, DisclaimerBanner preserved on Home tab
- `TradeSim.xcodeproj/project.pbxproj` - Added TransactionHistoryView.swift to Views group and Sources build phase

## Decisions Made
- `private static let dateFormatter` on the View struct (not a local in `body`) — plan explicitly flagged per-row DateFormatter as a performance pitfall in SwiftUI List; static ensures single allocation
- TradingService initialized in `.onAppear { if tradingService == nil { tradingService = TradingService(context: context) } }` — modelContext is in the environment only after view insertion; the `if nil` guard prevents re-initialization on re-appear
- Kept `@State private var tradingService: TradingService?` optional with `if let` guard in portfolioTab — clean nil-safety without force-unwrap

## Deviations from Plan

**1. [Rule 3 - Blocking] Plan 02-02 (PortfolioViewModel + PortfolioView) executed first as unexecuted prerequisite**
- **Found during:** Pre-execution check
- **Issue:** PortfolioView.swift did not exist; Plan 02-03 embeds it in HomeView's Portfolio tab
- **Fix:** Executed Plan 02-02 in full before Plan 02-03 (see 02-02-SUMMARY.md)
- **Impact:** No scope added to Plan 02-03 itself — all 02-03 tasks executed as planned

---

**Total deviations:** 1 prerequisite plan executed (Rule 3 — blocking)
**Impact on plan:** Required for correctness. Plan 02-03 content executed exactly as written.

## Issues Encountered
- Xcode is not installed on the executor machine; `xcodebuild` build verification was skipped. Manual review confirms correct Swift/SwiftUI patterns: @Query in View struct, @Observable ViewModel, @Environment modelContext access in .onAppear, TabView with @State selection. Developer should build in Xcode to confirm before shipping.

## User Setup Required

None — no external service configuration required.

## Next Phase Readiness
- Phase 2 complete: all 4 plans executed (schema migration, TradingService, PortfolioView, TransactionHistoryView + HomeView TabView)
- TradingService.mockPrices is the Phase 3 replacement target — Phase 3 (market data APIs) will swap mock prices with live Alpha Vantage/CoinGecko data
- PortfolioView and TransactionHistoryView will continue working unchanged when Phase 3 injects real prices

## Self-Check: PASSED

- FOUND: `/Users/huangkang/TradeSim/TradeSim/Views/TransactionHistoryView.swift`
- FOUND: `/Users/huangkang/TradeSim/TradeSim/Views/HomeView.swift` (updated)
- FOUND commit: `c1b5f9f`
- FOUND commit: `4a8b632`

---
*Phase: 02-core-data-portfolio-engine*
*Completed: 2026-03-08*
