---
phase: 05-onboarding-tutorial
plan: "01"
subsystem: ui
tags: [swiftui, observable, userdefaults, tutorial, onboarding, state-machine, routing]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: User @Model with coinBalance, GuestUserService
  - phase: 02-core-data-portfolio-engine
    provides: TradingService.buy() where firstTradeCompleted notification fires
  - phase: 04-monetization-loop
    provides: SpinService, DailyFreeSpinTracker already built; AdMob MobileAds.shared.start()

provides:
  - TutorialViewModel @Observable class with step state machine backed by UserDefaults
  - TutorialStep enum (Int, Hashable) with 6 cases and title/instruction/highlightTarget props
  - HighlightTarget enum for spotlight overlay targeting
  - Notification.Name.firstTradeCompleted for TradingService → TutorialViewModel signal
  - AppRouter @Observable class for launch routing (tutorial vs main)
  - AppRoute enum with .tutorial and .main cases
  - AppRouter injected as environment object from TradeSimApp into HomeView

affects:
  - 05-02 (tutorial overlay UI — uses TutorialViewModel and TutorialStep)
  - 05-03 (settings tab — uses TutorialViewModel.restart())
  - 05-04 (free spin banner — uses AppRouter environment)
  - 08-trading-experience (TradingService.buy() must post .firstTradeCompleted notification)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "@Observable class with UserDefaults.standard direct reads/writes (no @AppStorage inside @Observable)"
    - "TutorialStep: Int, Hashable enum for ScrollPosition idType compatibility"
    - "Notification.Name extension for inter-service signaling from TradingService to TutorialViewModel"
    - "AppRouter reads UserDefaults at init for launch routing decision (not as live proxy)"

key-files:
  created:
    - TradeSim/ViewModels/TutorialViewModel.swift
    - TradeSim/App/AppRouter.swift
  modified:
    - TradeSim/App/TradeSimApp.swift

key-decisions:
  - "No @AppStorage inside @Observable — TutorialViewModel uses UserDefaults.standard directly for all reads/writes to avoid macro conflict"
  - "AppRouter reads UserDefaults only at init; live overlay visibility driven by TutorialViewModel.shouldShowTutorial, not AppRouter.currentRoute"
  - "restart() does NOT reset hasCompletedFirstTrade — first-trade milestone reward is permanent and cannot be lost"
  - "observeFirstTrade() guards on currentStep == .placeTrade before calling advance() to prevent out-of-order step skipping"

patterns-established:
  - "Pattern: Tutorial state machine using computed get/set properties over UserDefaults (4 keys)"
  - "Pattern: NotificationCenter for TradingService → TutorialViewModel decoupled first-trade signal"
  - "Pattern: AppRouter as @State in TradeSimApp, injected via .environment(router)"

requirements-completed: [ONB-02, ONB-03, ONB-04]

# Metrics
duration: 2min
completed: 2026-03-08
---

# Phase 5 Plan 01: Tutorial State Machine and App Launch Router Summary

**TutorialViewModel @Observable step state machine with UserDefaults persistence + AppRouter launch routing enum injected as environment object from TradeSimApp**

## Performance

- **Duration:** ~2 min
- **Started:** 2026-03-08T19:27:54Z
- **Completed:** 2026-03-08T19:29:41Z
- **Tasks:** 2
- **Files modified:** 3 (2 created, 1 modified)

## Accomplishments

- TutorialViewModel with 6-step state machine (welcome → earnCoins → chooseAsset → placeTrade → checkPortfolio → completed), all persisted to UserDefaults
- TutorialStep enum conforming to Int and Hashable (required for ScrollPosition ID type compatibility in Phase 5 UI plans)
- advance()/skip()/restart() state machine; restart() explicitly preserves hasCompletedFirstTrade (milestone reward is permanent)
- awardFirstTradeMilestone(to:) with guard against double-award; observeFirstTrade() guards on currentStep == .placeTrade
- AppRouter @Observable reading UserDefaults at init for launch routing (tutorial vs main); injected as .environment(router) in TradeSimApp
- Existing Phase 4 MobileAds.shared.start(), sharedModelContainer, and MarketDataService polling unchanged (no regression)

## Task Commits

Each task was committed atomically:

1. **Task 1: TutorialViewModel — step state machine with UserDefaults backing** - `10303a6` (feat)
2. **Task 2: AppRouter — launch routing + TradeSimApp environment injection** - `31721d4` (feat)

**Plan metadata:** `98dbff3` (docs: complete plan)

## Files Created/Modified

- `TradeSim/ViewModels/TutorialViewModel.swift` - TutorialViewModel @Observable, TutorialStep enum (Int+Hashable, 6 cases), HighlightTarget enum, Notification.Name.firstTradeCompleted extension
- `TradeSim/App/AppRouter.swift` - AppRoute enum (.tutorial/.main), AppRouter @Observable with init routing from UserDefaults, goToMain()/goToTutorial() methods
- `TradeSim/App/TradeSimApp.swift` - Added @State private var router = AppRouter(); .environment(router) on HomeView

## Decisions Made

- **No @AppStorage inside @Observable:** TutorialViewModel uses `UserDefaults.standard` directly for all reads/writes. The @AppStorage and @Observable macros conflict (both rewrite stored property accessors). This is a documented pitfall in the Phase 5 research.
- **AppRouter is launch-routing only:** AppRouter.currentRoute determines the initial screen at launch. After launch, real-time tutorial overlay visibility is driven by `TutorialViewModel.shouldShowTutorial` — AppRouter is not a live proxy for tutorial state.
- **restart() preserves hasCompletedFirstTrade:** The first-trade milestone reward (100 bonus coins) is permanent. restart() resets step/completed/skipped but not hasCompletedFirstTrade, so users who restart from Settings cannot farm the milestone reward.
- **observeFirstTrade() guards on .placeTrade step:** Prevents out-of-order advancement if the notification fires while the user is on a different step (e.g., they returned to trade after skipping).

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- `xcodebuild` unavailable (only Command Line Tools installed, not full Xcode). Static code review used instead. All Swift syntax verified manually against plan specifications and research patterns.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- TutorialViewModel and TutorialStep are ready for Phase 5 Plan 02 (TutorialOverlayView, TutorialStepView, SpotlightOverlay)
- AppRouter is available in the environment for any view that needs to check or change routing state
- Notification.Name.firstTradeCompleted is ready to be posted from TradingService.buy() in Phase 8

---
*Phase: 05-onboarding-tutorial*
*Completed: 2026-03-08*

## Self-Check: PASSED

- FOUND: TradeSim/ViewModels/TutorialViewModel.swift
- FOUND: TradeSim/App/AppRouter.swift
- FOUND: .planning/phases/05-onboarding-tutorial/05-01-SUMMARY.md
- FOUND: commit 10303a6 (TutorialViewModel)
- FOUND: commit 31721d4 (AppRouter + TradeSimApp)
