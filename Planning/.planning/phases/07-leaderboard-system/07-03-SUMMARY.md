---
phase: 07-leaderboard-system
plan: "03"
subsystem: leaderboard-ui-views
tags: [swiftui, views, leaderboard, podium, hall-of-fame, swiftdata, @query]
dependency_graph:
  requires: [LeaderboardEntry @Model (07-01), HallOfFameEntry @Model (07-01), LeaderboardService (07-02), LeaderboardViewModel (07-02), Division enum (07-01), MarketDataService (03-04), Holding @Model (02-01), Transaction @Model (02-01)]
  provides: [LeaderboardView, LeaderboardPodiumView, LeaderboardRowView, UserProfileCardView, HallOfFameView — full leaderboard UI; HomeView Leaderboard tab at tag 6]
  affects: [HomeView.swift (tab count now 7), TradeSimApp (indirect via HomeView)]
tech_stack:
  added: [LeaderboardView, LeaderboardPodiumView, LeaderboardRowView, UserProfileCardView, HallOfFameView]
  patterns: [@Query in View (not ViewModel), actor-prices bridge via Task polling, pinned user row with accentColor, ContentUnavailableView for empty state, RoundedCorner Shape for podium bars, UIRectCorner extension on View]
key_files:
  created:
    - TradeSim/TradeSim/Views/Leaderboard/LeaderboardView.swift
    - TradeSim/TradeSim/Views/Leaderboard/LeaderboardPodiumView.swift
    - TradeSim/TradeSim/Views/Leaderboard/LeaderboardRowView.swift
    - TradeSim/TradeSim/Views/Leaderboard/UserProfileCardView.swift
    - TradeSim/TradeSim/Views/Leaderboard/HallOfFameView.swift
  modified:
    - TradeSim/TradeSim/Views/HomeView.swift
decisions:
  - "MarketDataService is an actor — prices bridged via 5-second Task polling loop (mapValues to [String: Double]) instead of synchronous access"
  - "LeaderboardView filters holdings to ownerID == guestID before passing to ViewModel, preventing other users' holdings from polluting real-user portfolio value"
  - "Transaction @Query added to LeaderboardView for accurate userTransactionCount (not holdings proxy)"
  - "startPriceBridge() Task is Task { @MainActor in ... } matching PortfolioViewModel.startObservingPrices() pattern"
  - "RoundedCorner Shape + UIRectCorner View extension placed in LeaderboardPodiumView.swift (not a separate file) — scoped to its sole consumer"
metrics:
  duration: "~2 min"
  completed: 2026-03-13
  tasks_completed: 2
  files_created: 5
  files_modified: 1
---

# Phase 7 Plan 03: Leaderboard UI Views Summary

Full leaderboard UI with podium display, ranked rows, pinned user row, profile card, Hall of Fame modal, and HomeView tab 6 wiring — actor price bridge via 5-second Task polling.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | LeaderboardView and supporting component views | 3daf28b | LeaderboardView.swift, LeaderboardPodiumView.swift, LeaderboardRowView.swift, UserProfileCardView.swift, HallOfFameView.swift |
| 2 | Wire LeaderboardView as tab 6 in HomeView | 790239c | HomeView.swift |

## What Was Built

### LeaderboardView.swift

Main leaderboard screen. `@Query` fetches `[LeaderboardEntry]`, `[Holding]`, and `[Transaction]` directly in the View struct. Key design decisions:

- **Actor bridge**: `startPriceBridge()` runs a `Task { @MainActor in }` loop that calls `await marketDataService.prices` every 5 seconds, maps `[String: MarketPrice]` → `[String: Double]`, and stores in `@State var currentPrices`. This is the same pattern as `PortfolioViewModel.startObservingPrices()`.
- **Holdings filter**: `holdings.filter { $0.ownerID == guestID }` passed to `updateRankings` so only the real user's holdings affect their portfolio value.
- **Transaction count**: `transactions.filter { $0.ownerID == guestID }.count` gives accurate trade count (not holdings proxy).
- **ViewModel wiring**: `refreshRankings()` called on `.onAppear`, `.onChange(of: entries)`, `.onChange(of: currentPrices)`, and `.refreshable`. `startTimer` is re-called each refresh so the timer always has fresh data.
- **Pinned user row**: `Color.accentColor.opacity(0.08)` background on the user's LeaderboardRowView at the bottom of the screen.
- **Pull-to-refresh**: `.refreshable` modifier triggers `refreshRankings()`.
- **Division filter picker**: Segmented control at top; `.onChange` triggers `refreshRankings()`.
- **Hall of Fame**: Toolbar button (`star.circle` icon) presents `HallOfFameView` as a sheet.

### LeaderboardPodiumView.swift

Displays 2nd (left) → 1st (center, tallest at 90pt) → 3rd (right, shortest at 55pt) in a classic podium layout. Each slot shows medal emoji, player name, portfolio value. Colored podium bars (yellow/gray/brown) use a `RoundedCorner` `Shape` for top-corner-only rounding. `View.cornerRadius(_:corners:)` extension added here.

### LeaderboardRowView.swift

Single row: `#N` rank label (bold for top 3), medal emoji for ranks 1-3, player name (semibold for real user), division badge with color, and portfolio value with `¢` suffix. Text concatenation pattern (`Text(...) + Text("¢")`) used for in-line styling.

### UserProfileCardView.swift

Profile card with rank, division (color-coded), portfolio value, trade count, best asset, and worst asset. `statCell` helper renders each stat in a VStack column. Uses `Color(.secondarySystemBackground)` for card background.

### HallOfFameView.swift

`@Query(sort: \HallOfFameEntry.capturedAt, order: .reverse)` fetches all entries. Groups by `$0.month` (String "yyyy-MM") into a sorted-descending array. Renders as `List` with `Section` per month. Empty state uses `ContentUnavailableView` with `star.circle` system image.

### HomeView.swift (modified)

Leaderboard tab appended after Watchlist (tag 5) at tag 6. All existing tags (0-5) and `selectedTab=3` (EarnCoins/FreeSpinBanner) unchanged. Doc comment updated from "five tabs" to "six tabs".

## Decisions Made

1. **Actor bridge pattern**: `MarketDataService` is a Swift actor — you cannot read `prices` synchronously from a `View`. The 5-second `Task { @MainActor in }` loop (same pattern as `PortfolioViewModel.startObservingPrices()`) bridges actor state to `@State` correctly.

2. **Holdings filter in View**: Passing `holdings.filter { $0.ownerID == guestID }` to `updateRankings` (rather than all holdings) ensures the real user's portfolio value reflects only their own positions.

3. **Transaction query for trade count**: Using `@Query var transactions: [Transaction]` and `.filter { $0.ownerID == guestID }.count` is more accurate than the holdings-count proxy suggested in the plan's NOTE.

4. **RoundedCorner in PodiumView file**: The `RoundedCorner` Shape and `cornerRadius(_:corners:)` extension live in `LeaderboardPodiumView.swift` — their only consumer — rather than a separate utility file.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing functionality] Actor price bridge instead of synchronous access**
- **Found during:** Task 1
- **Issue:** Plan's `LeaderboardView` code used `marketDataService.currentPrices` (non-existent property). The real `MarketDataService` is a `Swift actor` with `private(set) var prices: [String: MarketPrice]`. Synchronous access from a View is a compile error.
- **Fix:** Added `@State private var currentPrices: [String: Double]` and `startPriceBridge()` Task that polls `await marketDataService.prices` every 5 seconds, mirroring `PortfolioViewModel.startObservingPrices()`.
- **Files modified:** LeaderboardView.swift
- **Commit:** 3daf28b

**2. [Rule 2 - Missing functionality] Transaction @Query for accurate trade count**
- **Found during:** Task 1
- **Issue:** Plan suggested using `holdings.count` as a proxy for `transactionCount`. Plan's NOTE also recommended adding a Transaction @Query for accuracy.
- **Fix:** Added `@Query var transactions: [Transaction]` and computed `userTransactionCount` using `.filter { $0.ownerID == guestID }.count`.
- **Files modified:** LeaderboardView.swift
- **Commit:** 3daf28b

**3. [Rule 1 - Bug] Fixed `Text(...)` concatenation syntax in LeaderboardRowView**
- **Found during:** Task 1
- **Issue:** Plan's code had `Text(...) + Text("¢")` split across two lines without wrapping parentheses — would not compile as a single expression.
- **Fix:** Wrapped in `( Text(...) + Text("¢") )` parentheses to form a valid expression.
- **Files modified:** LeaderboardRowView.swift
- **Commit:** 3daf28b

## Success Criteria Verification

- [x] Views/Leaderboard/ directory exists with 5 files: LeaderboardView, LeaderboardPodiumView, LeaderboardRowView, UserProfileCardView, HallOfFameView
- [x] LeaderboardView: @Query for entries, holdings, transactions in the View struct — NOT in ViewModel
- [x] LeaderboardView: ViewModel called via onAppear/onChange
- [x] LeaderboardView: pinned user row with Color.accentColor.opacity(0.08) background
- [x] LeaderboardView: pull-to-refresh (.refreshable)
- [x] HallOfFameView: grouped by month (newest first), ContentUnavailableView for empty state
- [x] HallOfFameView: accessible via toolbar button (star.circle icon)
- [x] HomeView: Leaderboard tab added at tag 6, all existing tag numbers (0-5) unchanged

## Self-Check: PASSED

Files exist:
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/Leaderboard/LeaderboardView.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/Leaderboard/LeaderboardPodiumView.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/Leaderboard/LeaderboardRowView.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/Leaderboard/UserProfileCardView.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Views/Leaderboard/HallOfFameView.swift

Commits exist:
- FOUND: 3daf28b — feat(07-03): create all 5 leaderboard UI views
- FOUND: 790239c — feat(07-03): wire LeaderboardView as tab 6 in HomeView
