---
phase: 06-portfolio-ux
plan: "02"
subsystem: ui

tags: [swiftui, portfolio, holdings, sort, filter, swiftdata]

# Dependency graph
requires:
  - phase: 06-01
    provides: PortfolioViewModel with SortOrder enum, displayedHoldings, sort/filter state, pnlForHolding, pnlPercentForHolding, totalInvested, netPnL, portfolioReturnPercent

provides:
  - PortfolioSummaryCard: always-visible summary card with total portfolio value as primary metric
  - HoldingRow: compact holding row with color-only P&L and —— loading placeholder
  - PortfolioView: upgraded with sort/filter toolbar menus, NavigationLinks on rows, empty state with CTA

affects:
  - 06-03 (HoldingDetailView — NavigationLink destination placeholder in PortfolioView)
  - 08-trading-experience (buy/sell sheets placeholder preserved)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Views/Portfolio/ subdirectory for portfolio sub-components
    - PortfolioSummaryCard accepts viewModel + coinBalance, computes total value inline
    - HoldingRow nil-checks currentPrice to show —— placeholder (not blank, not 0)
    - .onAppear + .onChange(of:) pattern to keep viewModel.holdings fresh from @Query

key-files:
  created:
    - TradeSim/TradeSim/Views/Portfolio/PortfolioSummaryCard.swift
    - TradeSim/TradeSim/Views/Portfolio/HoldingRow.swift
  modified:
    - TradeSim/TradeSim/Views/PortfolioView.swift
    - TradeSim/TradeSim/ViewModels/PortfolioViewModel.swift

key-decisions:
  - "PortfolioSummaryCard placed above List in VStack (not inside List) so it stays visible during scroll and with empty holdings"
  - "HoldingRow passes currentPrice as Optional Double; nil triggers —— placeholder for all three price fields"
  - "NavigationLink destination is Text placeholder ('Detail coming in Plan 03') since HoldingDetailView is Plan 03 scope"
  - "Empty state CTA posts Notification 'navigateToTrading' rather than direct tab binding — PortfolioView has no tab binding; Phase 8 will wire full navigation"
  - "Rule 1 auto-fix: PortfolioViewModel.displayedHoldings compared assetType == type.rawValue (AssetType vs String mismatch); corrected to assetType == type since Holding.assetType is AssetType enum"

patterns-established:
  - "Views/Portfolio/ subdirectory for sub-components shared within the portfolio tab"
  - "Color-only P&L: foregroundStyle(.green/.red) with no arrows, no badge pills — set by plan decision PRT-02"
  - "—— placeholder: Text('——').foregroundStyle(.secondary) when price is nil — shown in both price and P&L slots"

requirements-completed: [PRT-01, PRT-02, PRT-03]

# Metrics
duration: ~8min
completed: 2026-03-09
---

# Phase 6 Plan 02: Portfolio UX Components Summary

**PortfolioSummaryCard + compact HoldingRow with —— price placeholders; PortfolioView rewritten with sort/filter toolbar menus, NavigationLinks, and empty state CTA**

## Performance

- **Duration:** ~8 min
- **Started:** 2026-03-09T03:32:51Z
- **Completed:** 2026-03-09T03:40:00Z
- **Tasks:** 2
- **Files modified:** 4 (2 created, 2 modified)

## Accomplishments

- Created PortfolioSummaryCard with total portfolio value (cash + assets) as primary metric, always-visible above the list
- Created HoldingRow as a compact dedicated component with —— placeholder when prices are not yet loaded, color-only P&L
- Rewrote PortfolioView: sort/filter toolbar menus (filter by AssetType, sort gainers/losers/default), NavigationLink on each row, empty state with SF Symbol + "Start Trading" CTA, holdings fed to ViewModel via .onAppear/.onChange

## Task Commits

Each task was committed atomically:

1. **Task 1: PortfolioSummaryCard + HoldingRow components** - `a60fd4e` (feat)
2. **Task 2: Upgraded PortfolioView with sort/filter toolbar menus + empty state** - `3fd7b4c` (feat)

## Files Created/Modified

- `TradeSim/TradeSim/Views/Portfolio/PortfolioSummaryCard.swift` - Always-visible summary card; totalPortfolioValue = coinBalance + viewModel.totalAssetsValue; secondary rows: Cash, Invested, Net P&L with color
- `TradeSim/TradeSim/Views/Portfolio/HoldingRow.swift` - Compact row; currentPrice Optional — nil renders —— for price, position value, and P&L; color-only P&L, no arrows/pills
- `TradeSim/TradeSim/Views/PortfolioView.swift` - Completely rewritten: PortfolioSummaryCard always-visible, sort/filter toolbar menus, viewModel.displayedHoldings drives List, HoldingRow per row in NavigationLink, empty state with CTA
- `TradeSim/TradeSim/ViewModels/PortfolioViewModel.swift` - Bug fix: assetType == type (was type.rawValue — type mismatch)

## Decisions Made

- PortfolioSummaryCard placed outside the List in a VStack so it is always visible during scrolling and when holdings are empty (summary card is never replaced by empty state).
- HoldingRow accepts `currentPrice: Double?` — nil means "prices still loading" and renders `——` in all three price-related slots (price, position value, P&L). When nil, P&L color logic is skipped entirely.
- NavigationLink destination is a placeholder `Text("Detail coming in Plan 03")` — HoldingDetailView is Plan 03 scope.
- Empty state "Start Trading" button posts `Notification.Name("navigateToTrading")` rather than using a tab binding, since PortfolioView has no access to the tab selection; Phase 8 will wire up full navigation.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed AssetType vs String type mismatch in displayedHoldings filter**
- **Found during:** Task 1 (reviewing PortfolioViewModel before writing components that depend on displayedHoldings)
- **Issue:** `displayedHoldings` in PortfolioViewModel compared `$0.assetType == type.rawValue` — but `Holding.assetType` is `AssetType` (enum), not `String`. The comparison would be a type mismatch compile error.
- **Fix:** Changed to `$0.assetType == type` (comparing AssetType to AssetType)
- **Files modified:** TradeSim/TradeSim/ViewModels/PortfolioViewModel.swift
- **Verification:** Type match confirmed — Holding.assetType: AssetType, selectedAssetType: AssetType?
- **Committed in:** a60fd4e (Task 1 commit)

---

**Total deviations:** 1 auto-fixed (1 type-mismatch bug)
**Impact on plan:** The fix was necessary for the filter feature to compile at all. No scope creep.

## Issues Encountered

Xcode is not installed in this environment so xcodebuild could not be run. All code was manually reviewed for correctness: type matching, optional handling, API compatibility with existing PortfolioViewModel and Holding model signatures.

## User Setup Required

None — no external service configuration required.

## Next Phase Readiness

- PortfolioSummaryCard and HoldingRow are complete and ready for use.
- PortfolioView NavigationLink rows point to a placeholder; Plan 06-03 (HoldingDetailView) will replace the placeholder destination.
- Empty state CTA posts `navigateToTrading` notification — Plan 08 or HomeView can add a listener to switch tabs.

---
*Phase: 06-portfolio-ux*
*Completed: 2026-03-09*
