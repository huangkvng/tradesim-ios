---
phase: 07-leaderboard-system
plan: "02"
subsystem: leaderboard-service-viewmodel
tags: [swiftdata, service, viewmodel, leaderboard, monthly-reset, hall-of-fame, timer]
dependency_graph:
  requires: [LeaderboardEntry @Model (07-01), HallOfFameEntry @Model (07-01), TradingService.totalPortfolioValue, Holding model, Division enum]
  provides: [LeaderboardService, LeaderboardViewModel — full sort/filter/timer/reset logic]
  affects: [LeaderboardView (07-03) which will use LeaderboardViewModel directly]
tech_stack:
  added: [LeaderboardService class, LeaderboardViewModel @Observable class]
  patterns: [UserDefaults-first guard (write before snapshot), in-memory sort+filter, Timer with weak self, computed P&L profile card]
key_files:
  created:
    - TradeSim/TradeSim/Services/LeaderboardService.swift
    - TradeSim/TradeSim/ViewModels/LeaderboardViewModel.swift
  modified: []
decisions:
  - "UserDefaults date written FIRST in resetIfNeeded before any snapshot work to prevent double-fire"
  - "TradingService(context:) instantiated inside updateRealUserEntry — LeaderboardService already holds context so no additional injection needed"
  - "Division filter applied after top-100 slice so userRank reflects global standing not filtered standing"
  - "startTimer captures entries/holdings/prices/etc by value at call time — caller must re-call startTimer when data changes for timer to use fresh data"
  - "Profile card uses min/max on holdings by P&L% with '—' fallback when holdings empty"
metrics:
  duration: "~2 min"
  completed: 2026-03-13
  tasks_completed: 2
  files_created: 2
  files_modified: 0
---

# Phase 7 Plan 02: LeaderboardService and LeaderboardViewModel Summary

LeaderboardService with monthly Hall-of-Fame reset (UserDefaults-first guard), simulated-player ±0.5% drift, and real-user value recomputation via TradingService; LeaderboardViewModel with @Observable in-memory sort, division filter, 5-minute Timer, 1-based userRank, and profile-card best/worst asset by P&L%.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | LeaderboardService — reset, update, drift | 1c1e84b | LeaderboardService.swift |
| 2 | LeaderboardViewModel — sort, filter, timer, profile card | 184a9bb | LeaderboardViewModel.swift |

## What Was Built

### LeaderboardService.swift

Plain class (not @Observable) injected with `ModelContext` at init. Three public methods:

- **resetIfNeeded(entries:)**: Guards with a `"leaderboard_last_reset"` UserDefaults `Date` key. If the stored date is not in the current calendar month, it writes `Date()` to UserDefaults FIRST (preventing double-fire), then snapshots the top-10 entries to `HallOfFameEntry` objects using the previous month's label (e.g., "2026-02"), then resets all entries — real user gets `tradeCount = 0` and keeps portfolioValue (recomputed next refresh), simulated players get re-randomized portfolioValue and tradeCount via private helpers with distribution weights (30% low/50% mid/20% high for value; uniform 1-of-3 roll for tier).

- **updateRealUserEntry(...)**: Creates a `TradingService(context:)` and calls `totalPortfolioValue(holdings:coinBalance:prices:)` to recompute the real user's portfolioValue. Updates tradeCount and lastUpdated, then saves context.

- **applyDrift(to:)**: Iterates all non-real-user entries, applies `Double.random(in: -0.005...0.005)` multiplier, clamps to `max(100, ...)` floor.

### LeaderboardViewModel.swift

`@Observable` class. `@Query` is explicitly NOT used here — only in SwiftUI View structs.

- **updateRankings(...)**: The core method. Calls `service.resetIfNeeded`, `service.applyDrift`, `service.updateRealUserEntry` (for the real user entry), then sorts all entries descending by portfolioValue. Computes `userRank` as 1-based index into the sorted array. Takes `prefix(100)` as `top100`, then filters by `selectedDivision` if non-nil. Finally calls `updateProfileCard`.

- **startTimer / stopTimer**: `Timer.scheduledTimer(withTimeInterval: 300, repeats: true)` with `[weak self]` capture. View calls `startTimer` on `.onAppear` and `stopTimer` on `.onDisappear`.

- **updateProfileCard**: Computes `pnlPercent` for each holding as `(currentPrice - purchasePrice) / purchasePrice`. Sets `bestAssetName` and `worstAssetName` to the max/min holders. Falls back to `"—"` when holdings array is empty.

## Decisions Made

1. **UserDefaults date written first**: The WRITE DATE FIRST pattern prevents double-fire if `resetIfNeeded` is called again in the same app session before `context.save()` completes — a real risk since `updateRankings` is called on every timer tick.

2. **TradingService instantiated inline**: `LeaderboardService` already holds `context`, so it can create a `TradingService(context:)` without any additional injection. This keeps `LeaderboardService`'s init simple.

3. **Division filter after top-100**: `userRank` reflects global standing (before filter), and `filteredEntries` is only the display-scoped list. This is the correct UX — rank 42 globally stays rank 42 even if only viewing the Pro division.

4. **startTimer captures values at call time**: The timer closure captures the parameters passed when `startTimer` is called. If holdings or prices update, the View should call `startTimer` again (or call `updateRankings` directly). This is a simple, safe design for v1.

## Deviations from Plan

None — plan executed exactly as written. The `TradingService.__valueCalculator()` placeholder in the plan template was replaced with the correct `TradingService(context: context)` instantiation as explicitly instructed in the plan's NOTE.

## Success Criteria Verification

- [x] LeaderboardService.swift: resetIfNeeded writes UserDefaults date first, snapshots top 10 to HallOfFame, re-randomizes simulated, resets real user tradeCount to 0
- [x] updateRealUserEntry calls TradingService(context:).totalPortfolioValue with correct (holdings:coinBalance:prices:) signature
- [x] applyDrift applies ±0.5% walk with max(100,...) floor
- [x] LeaderboardViewModel.swift: @Observable class confirmed
- [x] updateRankings integrates all 3 service calls in order: reset → drift → updateRealUser
- [x] selectedDivision filter applied after top-100 slice
- [x] userRank is 1-based global rank
- [x] startTimer/stopTimer manage 5-minute Timer with [weak self]
- [x] Profile card shows best/worst asset by P&L% with "—" fallback when empty
- [x] No @Query macro in LeaderboardViewModel.swift

## Self-Check: PASSED

Files exist:
- FOUND: /Users/huangkang/TradeSim/TradeSim/Services/LeaderboardService.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/ViewModels/LeaderboardViewModel.swift

Commits exist:
- FOUND: 1c1e84b — feat(07-02): implement LeaderboardService — monthly reset, real-user update, simulated drift
- FOUND: 184a9bb — feat(07-02): implement LeaderboardViewModel — sort, filter, 5-min timer, profile card
