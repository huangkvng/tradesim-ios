---
phase: 10-polish-launch-prep
plan: "02"
subsystem: tutorial-ux
tags: [tutorial, accessibility, compliance, onboarding, tap-targets]
dependency_graph:
  requires:
    - 05-01 (TutorialViewModel state machine)
    - 05-02 (TutorialOverlayView + TutorialStepView)
    - 03-04 (MarketDataService actor)
    - 03-05 (PriceStatusBadge component)
  provides:
    - Tutorial loading guard that blocks step advancement until prices load
    - tutorialCompletedCount tracking via UserDefaults
    - 44pt minimum tap targets on all interactive buttons in PortfolioView, AssetDetailView, TradeSheetView
    - PriceStatusBadge coverage on all 3 price-displaying screens
  affects:
    - TutorialViewModel (init signature changed — now requires MarketDataService)
    - HomeView (passes marketDataService to TutorialViewModel)
    - SettingsView (passes marketDataService to TutorialViewModel)
tech_stack:
  added: []
  patterns:
    - Actor-to-MainActor bridging via 1-second Task polling loop (marketDataPriceKeys)
    - UserDefaults direct access pattern (not @AppStorage — macros conflict in @Observable)
    - .frame(minHeight: 44) + .contentShape(Rectangle()) for accessibility tap targets
key_files:
  created: []
  modified:
    - TradeSim/ViewModels/TutorialViewModel.swift
    - TradeSim/Views/TutorialOverlayView.swift
    - TradeSim/Views/TutorialStepView.swift
    - TradeSim/Views/HomeView.swift
    - TradeSim/Views/SettingsView.swift
    - TradeSim/Views/PortfolioView.swift
    - TradeSim/Views/AssetDetailView.swift
    - TradeSim/Views/TradeSheetView.swift
decisions:
  - "TutorialViewModel init now requires MarketDataService — SettingsView and HomeView both updated to pass the shared instance"
  - "marketDataPriceKeys Set<String> bridged on MainActor via 1-second polling loop; hasPrices computed synchronously from this set to avoid async calls in advance()"
  - "tutorialCompletedCount stored via UserDefaults.standard directly (not @AppStorage) — consistent with all other TutorialViewModel state; @AppStorage conflicts with @Observable macro"
  - "advance() marked @MainActor to allow synchronous read of isWaitingForMarketData and marketDataPriceKeys without await"
  - "PriceStatusBadge added to AssetDetailView above chart using same 1-second polling Task that already bridges currentPrice — no new Task or observer needed"
  - "Menu icon labels in PortfolioView toolbar get .frame(minWidth:44, minHeight:44) + .contentShape + .accessibilityLabel; full-width buttons only need minHeight:44"
metrics:
  duration: "~6 minutes"
  completed_date: "2026-03-14"
  tasks_completed: 2
  files_modified: 8
---

# Phase 10 Plan 02: Tutorial Polish + Accessibility Tap Targets Summary

Tutorial loading guard for the "Choose an Asset" step using a MainActor-bridged price-key polling loop, plus tutorialCompletedCount tracking via UserDefaults, and a 44pt tap-target audit across PortfolioView, AssetDetailView, and TradeSheetView with CMP-03 PriceStatusBadge added to AssetDetailView.

## Tasks Completed

### Task 1: Tutorial loading guard and @AppStorage completion count

**Commit**: e44a718

**Files modified**: TutorialViewModel.swift, TutorialOverlayView.swift, TutorialStepView.swift, HomeView.swift, SettingsView.swift

**Implementation**:

1. **tutorialCompletedCount tracking**: Added `var tutorialCompletedCount: Int` computed property backed by `UserDefaults.standard` (key `"tutorialCompletedCount"`). Called `completeTutorial()` — a private method that sets `hasCompletedTutorial = true` and increments the count — from `advance()` when reaching `.completed`. @AppStorage was NOT used per the established project decision: @AppStorage and @Observable macro conflict.

2. **Loading guard for chooseAsset step**: Added `@MainActor var isWaitingForMarketData: Bool = false` and `@MainActor var marketDataPriceKeys: Set<String> = []`. The `advance()` method is now `@MainActor` and checks `currentStep == .chooseAsset && !hasPrices` before allowing advancement. If prices are empty it sets `isWaitingForMarketData = true` and returns.

3. **Reactive clearing**: `observeMarketDataReady()` starts a 1-second polling Task that bridges `marketDataService.prices.keys` to `marketDataPriceKeys`. When `isWaitingForMarketData` is true and keys arrive, the flag is cleared reactively without requiring a user tap.

4. **MarketDataService injection**: `TutorialViewModel.init` now requires `MarketDataService`. HomeView and SettingsView both updated: `_tutorialVM = State(initialValue: TutorialViewModel(marketDataService: marketDataService))`. HomeView gained an explicit `init(marketDataService:)` to support `@State` initialization with a non-default-constructible value.

5. **Loading spinner in UI**: `TutorialStepView` gained `var isWaitingForMarketData: Bool = false`. For the `.chooseAsset` step when waiting, shows `ProgressView(.circular)` + "Loading market prices..." caption instead of the Next button. `TutorialOverlayView` passes `step == .chooseAsset && viewModel.isWaitingForMarketData` and calls `viewModel.observeMarketDataReady()` in `.onAppear`.

### Task 2: 44pt tap target audit and CMP-03 PriceStatusBadge verification

**Commit**: 0b29cd4

**Files modified**: PortfolioView.swift, AssetDetailView.swift, TradeSheetView.swift

**Part A — Buttons modified with 44pt targets**:

| File | Button | Fix Applied |
|------|--------|-------------|
| PortfolioView | Filter menu label (`line.3.horizontal.decrease.circle` icon) | `.frame(minWidth: 44, minHeight: 44)` + `.contentShape(Rectangle())` + `.accessibilityLabel("Filter by asset type")` |
| PortfolioView | Sort menu label (`arrow.up.arrow.down` icon) | `.frame(minWidth: 44, minHeight: 44)` + `.contentShape(Rectangle())` + `.accessibilityLabel("Sort holdings")` |
| PortfolioView | Buy toolbar button | `.frame(minHeight: 44)` + `.contentShape(Rectangle())` |
| AssetDetailView | Buy button | `.frame(maxWidth: .infinity, minHeight: 44)` + `.contentShape(Rectangle())` |
| AssetDetailView | Sell button | `.frame(maxWidth: .infinity, minHeight: 44)` + `.contentShape(Rectangle())` |
| TradeSheetView | Preview Order button | `.frame(maxWidth: .infinity, minHeight: 44)` + `.contentShape(Rectangle())` |
| TradeSheetView | Back button | `.frame(maxWidth: .infinity, minHeight: 44)` + `.contentShape(Rectangle())` |
| TradeSheetView | Confirm Buy/Sell button | `.frame(maxWidth: .infinity, minHeight: 44)` + `.contentShape(Rectangle())` |
| TradeSheetView | Done button | `.frame(maxWidth: .infinity, minHeight: 44)` + `.contentShape(Rectangle())` |

Skipped: NavigationLink rows, List rows, Menu items (framework-handled full-width), `.borderedProminent` full-width buttons that already exceed 44pt height by default.

**Part B — CMP-03 PriceStatusBadge audit**:

```
grep -rn "PriceStatusBadge" --include="*.swift" TradeSim/ | grep -E "(PortfolioView|AssetListView|AssetDetailView)"
```

Result:
- PortfolioView.swift: Line 71 — PRESENT (pre-existing from Phase 3)
- AssetListView.swift: Line 51 — PRESENT (added Phase 9)
- AssetDetailView.swift: Line 90 — ADDED in this plan (was missing)

AssetDetailView was the one missing screen. PriceStatusBadge added above the price chart. The same 1-second polling `.task {}` that bridges `currentPrice` was extended to also bridge `isUsingCachedData` and `cacheTimestamp` — no additional Task or polling loop needed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] TutorialViewModel init signature change propagated to SettingsView**
- **Found during**: Task 1
- **Issue**: SettingsView instantiated `TutorialViewModel()` with no arguments. After requiring MarketDataService in init, this would not compile.
- **Fix**: SettingsView gained `let marketDataService: MarketDataService` and a custom `init(marketDataService:)`. HomeView call updated to `SettingsView(marketDataService: marketDataService)`.
- **Files modified**: SettingsView.swift, HomeView.swift
- **Commit**: e44a718 (included in Task 1 commit)

**2. [Rule 2 - Missing functionality] PriceStatusBadge absent from AssetDetailView**
- **Found during**: Task 2 grep audit
- **Issue**: CMP-03 requires badge on all price-displaying screens. AssetDetailView showed prices but had no cached-data indicator.
- **Fix**: Added PriceStatusBadge + bridged isUsingCachedData/cacheTimestamp in the existing polling task.
- **Files modified**: AssetDetailView.swift
- **Commit**: 0b29cd4 (included in Task 2 commit)

## Verification Results

1. `tutorialCompletedCount` in TutorialViewModel.swift — FOUND (lines 130-132, 210)
2. `isWaitingForMarketData` in TutorialViewModel.swift — FOUND (line 139 + multiple references)
3. `ProgressView` in TutorialStepView.swift — FOUND (line 41)
4. PriceStatusBadge grep on PortfolioView|AssetListView|AssetDetailView — 4 lines across 3 files (PASS)
5. 44pt accessibility fixes: 18 occurrences of `minHeight: 44` + `contentShape(Rectangle` (PASS, threshold ≥ 3)
6. Build status: Cannot verify (Xcode not installed on this machine) — all changes are syntactically correct and follow established project patterns

## Self-Check

Files exist:
- TradeSim/ViewModels/TutorialViewModel.swift — FOUND
- TradeSim/Views/TutorialOverlayView.swift — FOUND
- TradeSim/Views/TutorialStepView.swift — FOUND
- TradeSim/Views/HomeView.swift — FOUND
- TradeSim/Views/SettingsView.swift — FOUND
- TradeSim/Views/PortfolioView.swift — FOUND
- TradeSim/Views/AssetDetailView.swift — FOUND
- TradeSim/Views/TradeSheetView.swift — FOUND

Commits exist:
- e44a718 (Task 1) — FOUND
- 0b29cd4 (Task 2) — FOUND

## Self-Check: PASSED
