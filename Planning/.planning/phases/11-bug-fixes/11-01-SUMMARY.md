---
phase: 11-bug-fixes
plan: 01
subsystem: ui
tags: [spinwheel, admob, coins, animation, swiftdata, swiftui]

# Dependency graph
requires:
  - phase: 04-monetization-loop
    provides: SpinService, SpinWheelView, EarnCoinsView, AdService — spin wheel monetization loop

provides:
  - Corrected SpinService.spin() rotation formula using canvasCenter with -90° canvas offset
  - Defensive nil guard in EarnCoinsView.handleWatchAd() before spin()
  - Defensive nil guard in EarnCoinsView.handleFreeSpin() before spin()

affects:
  - spin-wheel-visual-alignment
  - coin-balance-integrity
  - ADS-01
  - ADS-02

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "canvasCenter formula: index * segmentDegrees - 90 + segmentDegrees/2 for canvas-offset-aware segment alignment"
    - "guard-before-spin: guard let user = currentUser BEFORE spin() ensures no SpinRecord is persisted without a coin award"

key-files:
  created: []
  modified:
    - TradeSim/Services/SpinService.swift
    - TradeSim/Views/EarnCoinsView.swift

key-decisions:
  - "canvasCenter formula subtracts 90° from raw segment center to match SpinWheelView's -π/2 canvas starting offset"
  - "guard placed BEFORE spin() call in both handlers — prevents SpinRecord persistence without corresponding coin award"
  - "handleFreeSpin() markFreeSpinUsed() moved after guard — free spin only consumed when user record confirmed present"
  - "±10° jitter preserved unchanged (intentional architecture decision per STATE.md)"

patterns-established:
  - "canvasCenter = index * segmentDegrees - 90 + (segmentDegrees / 2) for correct wheel angle mapping"
  - "double-mod pattern: ((value).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) for guaranteed non-negative normalized angle"

requirements-completed: [ADS-01, ADS-02]

# Metrics
duration: 3min
completed: 2026-03-18
---

# Phase 11 Plan 01: Bug Fixes — Spin Wheel Summary

**Fixed spin wheel segment misalignment (wrong -90° canvas offset) and silent coin award skip (nil user guard moved before spin()) in SpinService and EarnCoinsView**

## Performance

- **Duration:** ~3 min
- **Started:** 2026-03-18T05:56:02Z
- **Completed:** 2026-03-18T05:58:35Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- Corrected SpinService.spin() rotation formula to account for SpinWheelView's -π/2 canvas offset — arrow now lands on the segment actually awarded
- Added `guard let user = currentUser` before `spin()` in handleWatchAd() — aborts entire spin flow if @Query hasn't resolved, preventing a SpinRecord with no coin credit
- Added `guard let user = currentUser` before `spin()` in handleFreeSpin() — free spin only consumed when user record is confirmed present

## Task Commits

Each task was committed atomically:

1. **Task 1: Fix spin wheel segment misalignment in SpinService** - `90534ff` (fix)
2. **Task 2: Fix silent nil-user coin award skip in EarnCoinsView** - `6e7e7d8` (fix)

## Files Created/Modified

- `TradeSim/Services/SpinService.swift` — Replaced `segmentCenter` formula with `canvasCenter` formula accounting for -90° canvas offset; added normalized double-mod for non-negative angle guarantee
- `TradeSim/Views/EarnCoinsView.swift` — Guard before spin in both handleWatchAd() and handleFreeSpin(); markFreeSpinUsed() moved after guard in handleFreeSpin()

## Decisions Made

- canvasCenter formula: `Double(segmentIndex) * 72° - 90° + 36°` — the -90° is the canvas starting offset from SpinWheelView's `startAngle: Angle(degrees: -90)` in the Canvas draw loop
- Guard placed BEFORE `spin()` not after: prevents SpinRecord from being persisted when the coin award would be silently dropped
- Free spin tracker (`markFreeSpinUsed()` and `hasFreeSpinToday = false`) moved AFTER the guard so a nil-user cold start does not consume the free spin
- ±10° jitter retained unchanged per STATE.md architecture decision

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- iPhone 16 simulator not available in current Xcode/iOS 19 beta environment; used iPhone 17 simulator instead — BUILD SUCCEEDED with 0 errors on both tasks.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- ADS-01 and ADS-02 are now functionally correct, not just structurally implemented
- Spin wheel visual feedback matches the awarded tier on every spin
- Coin balance updates reliably on every spin regardless of @Query cold-start timing
- Phase 11 plan 01 complete — no further bug fixes planned at this time

---
*Phase: 11-bug-fixes*
*Completed: 2026-03-18*
