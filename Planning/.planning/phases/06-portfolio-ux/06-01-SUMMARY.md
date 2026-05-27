---
phase: 06-portfolio-ux
plan: "01"
subsystem: ui
tags: [swiftdata, swiftui, observable, portfolio, watchlist, mvvm]

requires:
  - phase: 03-market-data-integration
    provides: MarketDataService actor with prices dict and startPolling/fetchOnDemand
  - phase: 02-core-data-portfolio-engine
    provides: Holding/Transaction @Models with ownerID pattern; PortfolioViewModel base

provides:
  - WatchlistItem @Model with assetSymbol/assetType/ownerID/addedDate for SwiftData persistence
  - AssetType CaseIterable conformance for filter Picker enumeration
  - WatchlistItem.self registered in TradeSimApp ModelContainer schema
  - PortfolioViewModel.SortOrder enum (gainersFirst/losersFirst/none)
  - PortfolioViewModel holdings/sortOrder/selectedAssetType stored properties
  - PortfolioViewModel totalInvested/totalAssetsValue/netPnL/portfolioReturnPercent computed vars
  - PortfolioViewModel.displayedHoldings computed property (filter + sort)
  - WatchlistViewModel with prices dict, startObservingPrices(), isWatched(), toggleWatchlist()

affects:
  - 06-02-portfolio-view (depends on displayedHoldings, sortOrder, selectedAssetType, summary vars)
  - 06-03-watchlist-view (depends on WatchlistViewModel and WatchlistItem)

tech-stack:
  added: []
  patterns:
    - "ownerID String matching for WatchlistItem (same pattern as Holding/Transaction — no @Relationship)"
    - "actor-to-MainActor 1s polling bridge in WatchlistViewModel (same pattern as PortfolioViewModel)"
    - "Holdings injected into PortfolioViewModel via View's @Query to stored var (not @Query in class)"

key-files:
  created:
    - TradeSim/TradeSim/Models/WatchlistItem.swift
    - TradeSim/TradeSim/ViewModels/WatchlistViewModel.swift
  modified:
    - TradeSim/TradeSim/Models/AssetType.swift
    - TradeSim/TradeSim/App/TradeSimApp.swift
    - TradeSim/TradeSim/ViewModels/PortfolioViewModel.swift

key-decisions:
  - "WatchlistItem uses ownerID String matching (no @Relationship) — consistent with Holding/Transaction pattern; avoids relationship cascade complexity"
  - "assetType stored as String on WatchlistItem — prevents schema migration if AssetType enum gains new cases"
  - "displayedHoldings uses switch on SortOrder enum inside PortfolioViewModel — encapsulates sort logic in VM, not View"
  - "xcodebuild not available in execution environment (Xcode not installed) — code correctness verified via manual review"

patterns-established:
  - "SortOrder as nested enum inside PortfolioViewModel — avoids polluting global namespace"
  - "selectedAssetType: AssetType? = nil — nil means all types; non-nil filters to that type"

requirements-completed: [PRT-02, PRT-03, PRT-05]

duration: 2min
completed: 2026-03-08
---

# Phase 6 Plan 01: Portfolio UX Foundation Summary

**WatchlistItem SwiftData model, AssetType CaseIterable, PortfolioViewModel sort/filter/summary computed properties, and WatchlistViewModel with actor-bridged price observation and toggle-watchlist logic**

## Performance

- **Duration:** ~2 min
- **Started:** 2026-03-08T00:27:54Z
- **Completed:** 2026-03-08T00:29:43Z
- **Tasks:** 2
- **Files modified:** 5 (3 modified, 2 created)

## Accomplishments

- Created WatchlistItem @Model with ownerID-based matching (no @Relationship), registered in TradeSimApp ModelContainer schema — new SwiftData table will auto-migrate
- Added CaseIterable to AssetType enum enabling filter Picker iteration across all 5 asset classes
- Extended PortfolioViewModel with SortOrder enum, holdings injection slot, selectedAssetType filter, and 4 portfolio summary computed vars (totalInvested, totalAssetsValue, netPnL, portfolioReturnPercent)
- Added displayedHoldings computed property combining asset-type filter and sort-order logic
- Created WatchlistViewModel with 1-second actor-to-MainActor price bridge, isWatched() query, and toggleWatchlist() add/remove with context.save()

## Task Commits

Each task was committed atomically:

1. **Task 1: WatchlistItem model + AssetType CaseIterable + TradeSimApp schema registration** - `fc149c9` (feat)
2. **Task 2: PortfolioViewModel sort/filter/summary + WatchlistViewModel** - `d95853c` (feat)

## Files Created/Modified

- `TradeSim/TradeSim/Models/WatchlistItem.swift` - @Model class for watchlist persistence (created)
- `TradeSim/TradeSim/Models/AssetType.swift` - Added CaseIterable conformance
- `TradeSim/TradeSim/App/TradeSimApp.swift` - Added WatchlistItem.self to ModelContainer schema
- `TradeSim/TradeSim/ViewModels/PortfolioViewModel.swift` - Added SortOrder, holdings, sortOrder, selectedAssetType, summary computed vars, displayedHoldings
- `TradeSim/TradeSim/ViewModels/WatchlistViewModel.swift` - New ViewModel with price bridge and watchlist mutations (created)

## Decisions Made

- WatchlistItem uses ownerID String matching (no @Relationship) — consistent with Holding/Transaction pattern; avoids relationship cascade complexity
- assetType stored as String on WatchlistItem — prevents schema migration if AssetType enum gains new cases in future phases
- displayedHoldings encapsulates sort+filter logic in PortfolioViewModel, not in the View — keeps View code thin
- xcodebuild not available in execution environment (Xcode not installed on machine) — code correctness verified via manual review of all 5 files against plan specifications

## Deviations from Plan

None — plan executed exactly as written. Code review confirms all artifacts match plan specifications.

## Issues Encountered

- xcodebuild verification unavailable: the host machine does not have Xcode installed (`xcode-select --print-path` returns CommandLineTools only). All files were manually reviewed against plan specs. No errors detected.

## User Setup Required

None — no external service configuration required. SwiftData auto-migration handles the new WatchlistItem table on first app launch.

## Next Phase Readiness

- Plan 02 (PortfolioView upgrade) can now use: `displayedHoldings`, `sortOrder`, `selectedAssetType`, `netPnL`, `portfolioReturnPercent`, `totalInvested`, `totalAssetsValue`
- Plan 03 (WatchlistView) can now use: `WatchlistViewModel` with `prices`, `isWatched()`, `toggleWatchlist()`
- No blockers — all foundation types are in place

## Self-Check: PASSED

All created files found on disk. Both task commits verified in git log.

- FOUND: TradeSim/Models/WatchlistItem.swift
- FOUND: TradeSim/Models/AssetType.swift
- FOUND: TradeSim/App/TradeSimApp.swift
- FOUND: TradeSim/ViewModels/PortfolioViewModel.swift
- FOUND: TradeSim/ViewModels/WatchlistViewModel.swift
- FOUND commit: fc149c9
- FOUND commit: d95853c

---
*Phase: 06-portfolio-ux*
*Completed: 2026-03-08*
