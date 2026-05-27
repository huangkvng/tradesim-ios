---
phase: 08-trading-experience
plan: 03
subsystem: trading-ui
tags: [trade-sheet, view-model, price-lock, state-machine, swift-concurrency]
dependency_graph:
  requires: [08-02, TradingService, MarketDataService]
  provides: [TradeSheetViewModel, TradeSheetView, TradeSide, TradeStep, TradeReceipt]
  affects: [AssetDetailView]
tech_stack:
  added: []
  patterns: [Observable-MainActor ViewModel, structured-concurrency polling, price-lock via fresh actor read]
key_files:
  created:
    - TradeSim/TradeSim/ViewModels/TradeSheetViewModel.swift
    - TradeSim/TradeSim/Views/TradeSheetView.swift
  modified:
    - TradeSim/TradeSim/Views/AssetDetailView.swift
decisions:
  - "TradeSheetViewModel marked @MainActor — consistent with PortfolioViewModel pattern; avoids Swift 6 concurrency warnings when awaiting MarketDataService actor"
  - "stopPolling() called BEFORE lockedPrice capture in confirmTrade() — ensures no stale previewPrice can race with the fresh actor read"
  - "TradingService created in TradeSheetView.onAppear from modelContext — @Environment(\.modelContext) not available at init time (same pattern as HomeView)"
  - "startPreviewPolling() started via single .task {} on TradeSheetView body (not per-step) — polling runs immediately from quantityInput; sheet dismiss always calls stopPolling() via .onDisappear"
  - "hasInsufficientFunds and canProceedFromQuantity are methods taking User parameter (not computed vars) — avoids storing User reference in ViewModel; User fetched via @Query in View"
metrics:
  duration: ~2min
  completed_date: "2026-03-13"
  tasks_completed: 2
  files_created: 2
  files_modified: 1
requirements_satisfied:
  - TRD-01
  - TRD-02
  - TRD-05
---

# Phase 08 Plan 03: TradeSheetViewModel + TradeSheetView Summary

Three-step trade sheet (quantity input → order preview → confirmation receipt) with 5-second live price polling and fresh-read price lock at confirmation tap moment.

## What Was Built

### Task 1: TradeSheetViewModel (commit a55f7f1)

**TradeStep enum** — 3 cases: `quantityInput`, `orderPreview`, `confirmation`. Hashable for NavigationStack value-based navigation compatibility.

**TradeSide enum** — `buy` / `sell`.

**TradeReceipt struct** — Immutable record: `side`, `assetSymbol`, `quantity`, `executionPrice` (locked), `totalCoins`, `newCoinBalance`, `timestamp`.

**TradeSheetViewModel (@Observable @MainActor)**:
- `previewPrice: Double` — updated every 5s by polling task. Never used as execution price.
- `lockedPrice: Double` (private(set)) — set ONLY in `confirmTrade()` via `await marketDataService.prices[symbol]?.currentPrice`. This is the TRD-05 correctness invariant.
- `startPreviewPolling()` — spawns a `Task` that polls every 5s.
- `stopPolling()` — cancels the task. Called first in `confirmTrade()`, then again on sheet dismiss.
- `confirmTrade()` — stops polling → fresh actor read → tradingService.buy/sell → build receipt → advance to `.confirmation`.

**Price lock behavior (TRD-05)**:
- `previewPrice` reflects the last poll value (up to 5 seconds stale).
- `lockedPrice` is a fresh `await marketDataService.prices[...]?.currentPrice` captured at the moment Confirm is tapped — after polling is cancelled. The two values will differ any time the market moves between the last poll and the tap.

### Task 2: TradeSheetView + AssetDetailView (commit 834bd3d)

**TradeSheetView** — `NavigationStack` wrapping a `switch viewModel.step { }` that renders three distinct pages:

1. **quantityInputView** — decimal pad input, total cost/proceeds display, balance row, insufficient funds warning (red label), "Preview Order" button disabled when `canProceedFromQuantity` is false.

2. **orderPreviewView** — `Label("Updating every 5s", systemImage: "arrow.clockwise")` badge, full order summary card (type, asset, symbol, quantity, live price, total, "No fees"), Back + "Confirm Buy/Sell" buttons. Confirm disabled while `isConfirming`.

3. **confirmationView** — green checkmark icon, "Trade Executed" title, receipt card (order type, asset, quantity, execution price, total, new balance, "No fees", timestamp), "Done" button dismisses sheet.

**Polling lifecycle**:
- `.task {}` on TradeSheetView body starts polling immediately on sheet open.
- `.onDisappear` calls `viewModel.stopPolling()` — no background timer leaks.

**AssetDetailView changes**:
- Added `@State private var tradeSide: TradeSide = .buy`.
- Buy button: sets `tradeSide = .buy` before presenting sheet.
- Sell button: sets `tradeSide = .sell` before presenting sheet (remains disabled when no holding).
- `.sheet` now presents `TradeSheetView(asset: asset, side: tradeSide, marketDataService: marketDataService)` — no more TODO stub.

## Confirmed Behaviors

| Requirement | Implementation | Status |
|-------------|---------------|--------|
| TRD-05: Price lock at confirmation | `lockedPrice` = fresh actor read in `confirmTrade()`, after `stopPolling()` | Satisfied |
| TRD-01: Buy flow | `tradingService.buy()` called with `lockedPrice`; holding appears in portfolio | Satisfied |
| TRD-02: Sell flow | `tradingService.sell()` called; holding quantity reduces or disappears | Satisfied |
| No fees label | "No fees" shown in both orderPreview and confirmation receipt | Satisfied |
| Sell disabled when no holding | `userHolding == nil` disables Sell button in AssetDetailView | Satisfied |
| Polling task lifecycle | `stopPolling()` on confirmTrade + .onDisappear — no leaks | Satisfied |

## Deviations from Plan

### Auto-fixed Issues

None — plan executed exactly as written.

Minor adaptations within spec:
- `hasInsufficientFunds` and `canProceedFromQuantity` implemented as methods (taking `User` parameter) rather than computed vars, since User is @Query-derived in the View. The plan description was consistent with this approach.
- Added `@MainActor` to TradeSheetViewModel (plan showed `@Observable class` only) — required for Swift 6 strict concurrency consistency with existing PortfolioViewModel pattern.

## Self-Check: PASSED

- /Users/huangkang/TradeSim/TradeSim/ViewModels/TradeSheetViewModel.swift — FOUND
- /Users/huangkang/TradeSim/TradeSim/Views/TradeSheetView.swift — FOUND
- /Users/huangkang/TradeSim/TradeSim/Views/AssetDetailView.swift — FOUND (modified)
- Commit a55f7f1 — FOUND (Task 1)
- Commit 834bd3d — FOUND (Task 2)
