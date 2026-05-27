---
phase: "06"
plan: "03"
subsystem: portfolio-ux
tags: [holding-detail, watchlist, swiftdata, swiftui, navigation]
dependency_graph:
  requires: ["06-01", "06-02"]
  provides: ["HoldingDetailView", "WatchlistView", "WatchlistRow", "WatchlistAddView"]
  affects: ["PortfolioView", "HomeView"]
tech_stack:
  added: []
  patterns: ["dynamic-@Query-predicate-init", "actor-to-MainActor-1s-polling", "ContentUnavailableView"]
key_files:
  created:
    - TradeSim/TradeSim/Views/Portfolio/HoldingDetailView.swift
    - TradeSim/TradeSim/Views/Watchlist/WatchlistView.swift
    - TradeSim/TradeSim/Views/Watchlist/WatchlistRow.swift
    - TradeSim/TradeSim/Views/Watchlist/WatchlistAddView.swift
  modified:
    - TradeSim/TradeSim/Views/PortfolioView.swift
    - TradeSim/TradeSim/Views/HomeView.swift
decisions:
  - "HoldingDetailView uses 1-second Task polling loop for live price (not watchlistVM.prices delegation) to match exact Pitfall 6 mitigation from research"
  - "WatchlistAddView created as separate file (not inline .sheet content) for clarity and reusability"
  - "Watchlist tab added at tag 5 — preserves existing tab indexes 0-4, no disruption to FreeSpinBanner selectedTab=3"
metrics:
  duration: "~3 min"
  completed_date: "2026-03-09"
  tasks_completed: 2
  files_created: 4
  files_modified: 2
---

# Phase 06 Plan 03: HoldingDetailView + Watchlist Summary

HoldingDetailView with live P&L polling and per-asset transaction history; WatchlistView with @Query, empty state, swipe-to-delete, and + add sheet; Watchlist tab wired at HomeView tag 5.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | HoldingDetailView + PortfolioView NavigationLink update | 42f7903 | HoldingDetailView.swift (created), PortfolioView.swift (modified) |
| 2 | WatchlistView + WatchlistRow + HomeView Watchlist tab | e21f0a9 | WatchlistView.swift, WatchlistRow.swift, WatchlistAddView.swift (created), HomeView.swift (modified) |

## What Was Built

### HoldingDetailView (PRT-04 + watchlist entry point 1)

`/Users/huangkang/TradeSim/TradeSim/Views/Portfolio/HoldingDetailView.swift`

- `@State private var currentPrice: Double` initialized from `holding.purchasePrice`
- 1-second polling Task in `.onAppear` fetches `await marketDataService.prices[symbol]?.currentPrice`
- `priceLoaded: Bool` flag prevents showing stale `purchasePrice` as "current" before first poll
- Dynamic `@Query` with `#Predicate<Transaction>` filtering by `ownerID && assetSymbol`, sorted by `executedAt` descending
- Position section: Symbol, Quantity (%.4f), Entry Price, Current Price (—— until loaded), Unrealized P&L ($ and % with .green/.red)
- Watchlist toggle button via `watchlistVM.isWatched()` + `watchlistVM.toggleWatchlist()` — entry point 1 of 3
- Inline transaction row with BUY/SELL badge, symbol, date, quantity, price
- Static `DateFormatter` prevents per-row allocation in List

### PortfolioView Updates

`/Users/huangkang/TradeSim/TradeSim/Views/PortfolioView.swift`

- Added `@Query private var allWatchlistItems: [WatchlistItem]` with `.filter { $0.ownerID == guestID }` computed var
- Added `@State private var watchlistVM: WatchlistViewModel` initialized with marketDataService
- Stored `private let marketDataService: MarketDataService` ref for passing to HoldingDetailView
- Replaced placeholder `Text("Detail coming in Plan 03")` NavigationLink destination with real `HoldingDetailView`

### WatchlistRow (minimal)

`/Users/huangkang/TradeSim/TradeSim/Views/Watchlist/WatchlistRow.swift`

- `WatchlistRow(item: WatchlistItem, price: MarketPrice?)`
- Left: symbol (`.headline`) + assetType (`.caption`, secondary)
- Right: current price or `——`, 24h change % with .green/.red color
- No arrows or badge pills per user decision (minimal rows)

### WatchlistView

`/Users/huangkang/TradeSim/TradeSim/Views/Watchlist/WatchlistView.swift`

- Dynamic `@Query` with `#Predicate<WatchlistItem> { $0.ownerID == ownerID }` sorted by `addedDate` descending
- `WatchlistViewModel` instance owned locally, `startObservingPrices()` called on `.onAppear`
- Empty state: `ContentUnavailableView("Your Watchlist is Empty", systemImage: "bookmark", description: ...)`
- List with `WatchlistRow` + `.swipeActions(edge: .trailing)` for destructive delete
- `+` toolbar button (`.navigationBarTrailing`) triggers `WatchlistAddView` sheet — entry point 3 of 3

### WatchlistAddView

`/Users/huangkang/TradeSim/TradeSim/Views/Watchlist/WatchlistAddView.swift`

- Lists 11 known tradeable symbols: BTC, ETH, SOL, BNB, XRP, AAPL, XAUUSD, EURUSD, GBPUSD, OILFUT, SP500FUT
- Each row: symbol + assetType + bookmark toggle button
- Uses `watchlistVM.toggleWatchlist()` for immediate add/remove

### HomeView Watchlist Tab

`/Users/huangkang/TradeSim/TradeSim/Views/HomeView.swift`

- Added `WatchlistView(ownerID: guestID, marketDataService: marketDataService)` at tag 5
- Label: "Watchlist", systemImage: "bookmark"
- Existing tabs 0-4 (Home, Portfolio, History, Earn Coins, Settings) unchanged

## Success Criteria Check

- [x] HoldingDetailView: live price polling, unrealized P&L $ and % with color
- [x] HoldingDetailView: per-asset @Query transactions (newest first)
- [x] HoldingDetailView: watchlist toggle button (entry point 1)
- [x] PortfolioView: NavigationLink uses real HoldingDetailView (not placeholder)
- [x] WatchlistRow: compact with symbol, price or ——, 24h % color-only
- [x] WatchlistView: @Query items, swipe-to-delete, empty state with instruction, + button (entry point 3)
- [x] HomeView: Watchlist tab added at tag 5 with "Watchlist" label
- [x] All 3 watchlist entry points accessible (HoldingDetail toggle, WatchlistView + button, trading screen deferred to Phase 8)

## Deviations from Plan

### Auto-added file

**[Rule 2 - Missing Critical Functionality] Created WatchlistAddView.swift as separate file**
- **Found during:** Task 2
- **Issue:** Plan referenced `WatchlistAddView` as inline sheet content but gave it a full struct definition requiring its own file for proper separation of concerns
- **Fix:** Created `WatchlistAddView.swift` in the `Watchlist/` directory alongside `WatchlistView.swift`
- **Files modified:** `TradeSim/TradeSim/Views/Watchlist/WatchlistAddView.swift` (new)
- **Commit:** e21f0a9

## Self-Check: PASSED

All 4 created files found on disk. Both task commits (42f7903, e21f0a9) verified in git log.
