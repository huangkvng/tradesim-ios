---
phase: 05-onboarding-tutorial
plan: "02"
subsystem: ui
tags: [swiftui, tutorial, overlay, spotlight, compositinggroup, tradingservice, notification, onboarding]

# Dependency graph
requires:
  - phase: 05-01
    provides: TutorialViewModel @Observable, TutorialStep enum (Int+Hashable), HighlightTarget enum, Notification.Name.firstTradeCompleted
  - phase: 02-core-data-portfolio-engine
    provides: TradingService.buy() base implementation with SwiftData context

provides:
  - SpotlightOverlay: dim layer with blendMode(.destinationOut) cutout at given CGRect, allowsHitTesting(false)
  - TutorialStepView: step card with title, instruction, Skip button on every step, Next/Finish button (hidden on .placeTrade)
  - TutorialOverlayView: ZStack overlay with SpotlightOverlay + 5-step horizontal ScrollView scrollDisabled(true), @Bindable var viewModel: TutorialViewModel
  - TradingService.buy() enhanced with first-trade milestone block: read flag → set flag → award 100 coins → post .firstTradeCompleted

affects:
  - 05-03 (settings tab — TutorialViewModel.restart() already wired; overlay views now available)
  - 05-04 (free spin banner — AppRouter + TutorialViewModel already in environment)
  - HomeView (integrate TutorialOverlayView as overlay when shouldShowTutorial is true)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "SpotlightOverlay: Color.black.opacity(0.7).compositingGroup().overlay { RoundedRectangle().blendMode(.destinationOut) } for transparent cutout"
    - "allowsHitTesting(false) on full overlay so taps pass through dim layer to real app UI"
    - "scrollDisabled(true) on horizontal ScrollView — programmatic advance() only, no free swiping"
    - "ScrollPosition(idType: TutorialStep.self) + scrollTo(id:) for animated step transitions"
    - "UIScreen.main.bounds for approximate spotlight CGRect (accepted deprecation for tutorial-only positioning)"
    - "UserDefaults guard pattern: read flag first, set flag before award, post notification after set"

key-files:
  created:
    - TradeSim/Views/Components/SpotlightOverlay.swift
    - TradeSim/Views/TutorialStepView.swift
    - TradeSim/Views/TutorialOverlayView.swift
  modified:
    - TradeSim/Services/TradingService.swift

key-decisions:
  - "UIScreen.main.bounds accepted for approximate spotlight positioning — UIScreen.main is deprecated in iOS 16+ but the alternative (GeometryReader injection from HomeView) adds complexity not justified for approximate tab bar highlights"
  - "First-trade milestone block placed after context.save() but before return — ensures database is committed before awarding bonus; flag set before coin award to prevent double-award if context.save() throws after award"
  - "scrollDisabled(true) on ScrollView — tutorial steps are gated by TutorialViewModel.advance() not by free swipe; prevents users from skipping steps by swiping"
  - "TutorialStepView stepNumber = step.rawValue + 1 — welcome (rawValue 0) displays as Step 1 of 5; completed (rawValue 5) is never shown in activeSteps"

# Metrics
duration: ~2min
completed: 2026-03-08
---

# Phase 5 Plan 02: Tutorial Overlay UI and TradingService First-Trade Detection Summary

**ZStack tutorial overlay (SpotlightOverlay + TutorialStepView + TutorialOverlayView) + TradingService.buy() first-trade milestone guard posting .firstTradeCompleted notification and awarding 100 bonus coins once**

## Performance

- **Duration:** ~2 min
- **Started:** 2026-03-08T19:33:21Z
- **Completed:** 2026-03-08T19:34:34Z
- **Tasks:** 2
- **Files modified:** 4 (3 created, 1 modified)

## Accomplishments

- SpotlightOverlay: single-pass dim layer using `compositingGroup()` + `blendMode(.destinationOut)` for transparent cutout at any CGRect; `allowsHitTesting(false)` passes all taps through to real app UI
- TutorialStepView: step card with "Step X of 5" label, Skip Tutorial button on every step, title/instruction from TutorialStep computed properties; Place Trade step shows orange "Complete a buy order to continue" with no Next button; Last step shows "Finish Tutorial"; iPad safety via `frame(maxWidth: 500)`
- TutorialOverlayView: ZStack with SpotlightOverlay + horizontal ScrollView gated by `scrollDisabled(true)`; `ScrollPosition(idType: TutorialStep.self)` for animated programmatic scrolling; `onChange(of: viewModel.currentStep)` drives both scroll and spotlight updates; `updateHighlightFrame()` maps HighlightTarget cases to approximate tab bar CGRects
- TradingService.buy() first-trade milestone: additive block (no existing logic changed) after `context.save()`; reads `tutorial.hasCompletedFirstTrade` before any action; sets flag before awarding coins; posts `.firstTradeCompleted` after flag is set — correct guard order prevents double-award

## Task Commits

Each task was committed atomically:

1. **Task 1: TutorialOverlayView, TutorialStepView, SpotlightOverlay — ZStack 5-step tutorial UI** - `cb403aa` (feat)
2. **Task 2: TradingService first-trade detection — award 100 coins, post notification** - `9e8d095` (feat)

## Files Created/Modified

- `TradeSim/Views/Components/SpotlightOverlay.swift` - Dim layer with compositingGroup + destinationOut cutout + allowsHitTesting(false)
- `TradeSim/Views/TutorialStepView.swift` - Single step card; Skip on all steps; no Next on .placeTrade; maxWidth 500; Finish Tutorial on .checkPortfolio
- `TradeSim/Views/TutorialOverlayView.swift` - ZStack overlay; 5-step ScrollView scrollDisabled(true); @Bindable var viewModel: TutorialViewModel; updateHighlightFrame per HighlightTarget
- `TradeSim/Services/TradingService.swift` - Added first-trade milestone block to buy(); flag guard read-before-set; notification post after flag set; sell() unchanged

## Decisions Made

- **UIScreen.main.bounds accepted (approved deprecation):** The research file explicitly approved approximate CGRect for spotlight positioning. Using UIScreen.main is deprecated in iOS 16+ but the GeometryReader alternative would require HomeView to inject screen size into TutorialOverlayView — unnecessary complexity for a tutorial hint overlay.
- **Milestone block placed after context.save():** Database commit happens first. If save throws, no coins are awarded and no notification fires — correct fail-safe behavior.
- **Flag set before coin award:** Prevents a theoretical double-award if `user.coinBalance += 100` were to throw after the flag is checked but before it is set. The guard order (read → set → award → notify) is the most defensive pattern.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- `xcodebuild` unavailable (only Command Line Tools installed, not full Xcode). Static code review used instead. All Swift syntax and API usage verified manually against plan specifications, TutorialViewModel.swift, and TradingService.swift source.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- TutorialOverlayView is ready to be integrated into HomeView as `.overlay(alignment: .bottom)` when `viewModel.shouldShowTutorial == true`
- SpotlightOverlay is composable for any future feature that needs a dim layer with transparent cutout
- TradingService.buy() now fires .firstTradeCompleted exactly once — TutorialViewModel.observeFirstTrade() (built in Plan 01) is already listening

---
*Phase: 05-onboarding-tutorial*
*Completed: 2026-03-08*

## Self-Check: PASSED

- FOUND: TradeSim/Views/Components/SpotlightOverlay.swift
- FOUND: TradeSim/Views/TutorialStepView.swift
- FOUND: TradeSim/Views/TutorialOverlayView.swift
- FOUND: TradeSim/Services/TradingService.swift (modified)
- FOUND: .planning/phases/05-onboarding-tutorial/05-02-SUMMARY.md
- FOUND: commit cb403aa (ZStack tutorial overlay UI)
- FOUND: commit 9e8d095 (TradingService first-trade detection)
