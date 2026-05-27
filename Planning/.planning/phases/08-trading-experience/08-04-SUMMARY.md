---
phase: 08-trading-experience
plan: 04
subsystem: trading-ui
tags: [transaction-history, markets-tab, navigation, p&l, filter]
dependency_graph:
  requires: [08-03]
  provides: [markets-tab, upgraded-transaction-history]
  affects: [HomeView, TransactionHistoryView, AssetListView]
tech_stack:
  added: []
  patterns:
    - Segmented Picker for in-view filtering (no @Query predicate change)
    - TradeFilter enum with CaseIterable for Picker data
    - Direct tab insertion with tag re-numbering for new tab placement
key_files:
  modified:
    - TradeSim/TradeSim/Views/TransactionHistoryView.swift
    - TradeSim/TradeSim/Views/HomeView.swift
decisions:
  - "Markets tab uses AssetListView directly without extra NavigationStack wrapper — AssetListView already owns its NavigationStack internally"
  - "Filter Picker uses in-memory .filter on myTransactions array (not @Query predicate) — simpler and correct for expected data volumes"
  - "Earn Coins tab shifted from tag 3 to tag 4 due to Markets insertion; onSpinNow and homeTab button updated to selectedTab=4"
  - "Markets tab uses chart.bar.fill icon per plan spec (same as Portfolio tab)"
  - "Buy rows show dash (—) for P&L; sell rows always show green/red P&L amount"
metrics:
  duration: "~3 min (167 seconds)"
  completed_date: "2026-03-13"
  tasks_completed: 2
  files_modified: 2
---

# Phase 8 Plan 4: Transaction History Upgrade + Markets Tab Summary

**One-liner:** Upgraded TransactionHistoryView with Buy/Sell filter picker and P&L impact column; added Markets as a prominent Tab 3 in HomeView connecting AssetListView with live prices.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | Upgrade TransactionHistoryView with P&L impact column | 435b29b | TransactionHistoryView.swift |
| 2 | Add Markets tab to HomeView | 1719a38 | HomeView.swift |

## What Was Built

### Task 1: TransactionHistoryView Upgrade

Upgraded `TransactionHistoryView.swift` with:

- **Filter Picker**: Segmented control (All / Buy / Sell) at top of the list using a `TradeFilter` enum with `@State private var selectedFilter`. In-memory `.filter` on `myTransactions` array — no `@Query` predicate change.
- **Section header**: Shows `"\(filteredTransactions.count) trades"` in caption style above the list.
- **Upgraded row layout**: Leading `VStack` with `Label(type, systemImage: typeIcon)` in green/red, asset symbol in headline, and execution date. Trailing `VStack` with quantity, price-per-unit, and P&L.
- **P&L display logic**: Buy rows show `"—"` (no realized P&L on a buy). Sell rows show the actual P&L in green (positive) or red (negative) with bold caption styling.
- **@Query unchanged**: `@Query(sort: \Transaction.executedAt, order: .reverse)` and `ownerID == guestID` filter preserved.

### Task 2: HomeView Markets Tab

Added Markets as Tab 3 (tag 2) in `HomeView.swift`:

- `AssetListView(marketDataService: marketDataService)` inserted between Portfolio (tag 1) and History (tag 3).
- All existing tabs re-numbered: History 2→3, Earn Coins 3→4, Settings 4→5, Watchlist 5→6, Leaderboard 6→7.
- `onSpinNow` callback updated `selectedTab = 3` → `selectedTab = 4` for correct Earn Coins navigation.
- Home tab "Earn Coins" shortcut button updated `selectedTab = 3` → `selectedTab = 4`.
- `AssetListView` already owns its `NavigationStack` internally — no double-wrapping needed. `NavigationLink(value:)` + `.navigationDestination(for: AssetItem.self)` inside `AssetListView` pushes `AssetDetailView` cleanly within that stack.

## Tab Order in Final HomeView TabView

| Tag | Tab | Icon |
|-----|-----|------|
| 0 | Home | house.fill |
| 1 | Portfolio | chart.bar.fill |
| 2 | Markets (NEW) | chart.bar.fill |
| 3 | History | clock.fill |
| 4 | Earn Coins | gift.fill |
| 5 | Settings | gear |
| 6 | Watchlist | bookmark |
| 7 | Leaderboard | list.number |

## MarketDataService Environment Injection

`marketDataService` is passed as a `let` parameter directly to `AssetListView(marketDataService: marketDataService)` in HomeView — same pattern as `PortfolioView` and `WatchlistView`. `AssetListView` then polls `marketDataService.prices` every 1 second via its `startObservingPrices()` loop (already implemented in Phase 8 Plan 02). No additional `@Environment` injection was needed.

## P&L Display Logic for Buy vs Sell Rows

- **Buy rows**: P&L column shows `"—"` (em dash). No realized gain/loss on a buy transaction.
- **Sell rows**: P&L shown from `transaction.pnl`. If `pnl >= 0`, displayed as green with `+X.XX` format. If `pnl < 0`, displayed as red with `X.XX` format (negative sign is part of the number). If `pnl == 0` exactly, shown in secondary color.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing update] Tab index references updated for Earn Coins shift**
- **Found during:** Task 2
- **Issue:** `FreeSpinBannerView.onSpinNow` used `selectedTab = 3` for Earn Coins; after inserting Markets at tag 2, Earn Coins moved to tag 4. Same issue for the homeTab shortcut button.
- **Fix:** Updated both `selectedTab = 3` references to `selectedTab = 4`.
- **Files modified:** HomeView.swift
- **Commit:** 1719a38

**2. [Rule 1 - Bug prevention] No double NavigationStack wrapping for AssetListView**
- **Found during:** Task 2
- **Issue:** Plan suggested wrapping AssetListView in `NavigationStack { AssetListView() }` in HomeView. AssetListView already contains its own NavigationStack, which would create nested NavigationStacks — a known SwiftUI pitfall causing duplicate navigation bars and broken back-button behavior.
- **Fix:** Used `AssetListView(marketDataService: marketDataService)` directly as the tab content without wrapping.
- **Files modified:** HomeView.swift
- **Commit:** 1719a38

## Self-Check: PASSED

Files exist:
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/TransactionHistoryView.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/HomeView.swift
- FOUND: /Users/huangkang/.planning/phases/08-trading-experience/08-04-SUMMARY.md

Commits exist:
- FOUND: 435b29b (feat(08-04): upgrade TransactionHistoryView)
- FOUND: 1719a38 (feat(08-04): add Markets tab to HomeView)
