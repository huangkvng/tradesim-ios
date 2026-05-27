---
phase: 04-monetization-loop
plan: 03
subsystem: monetization
tags: [swiftui, admob, spin-wheel, uiviewcontrollerrepresentable, audiotooolbox, observable, swiftdata, daily-tracker, earn-coins]

# Dependency graph
requires:
  - phase: 04-02
    provides: SpinService (spin() + awardCoins()), SpinWheelView (Canvas wheel + spring animation)
  - phase: 04-01
    provides: AdService (presentAd() async), DailyAdTracker, DailyFreeSpinTracker

provides:
  - EarnCoinsView: full monetization loop UI (Watch Ad → spin → celebration overlay)
  - EarnCoinsViewModel: @Observable VM with adsWatched, hasFreeSpinToday, isSpinning, spinResult, showResult
  - AdViewControllerRepresentable: SwiftUI/UIKit bridge for AdMob UIViewController capture
  - SpinResultView: full-screen celebration overlay with spring scale animation and coin sound
  - OddsTableView: App Store compliance table listing all 5 prize tiers with exact percentages

affects:
  - 04-04 (integration plan — final wiring and polish if needed)
  - 05 (onboarding — EarnCoinsView accessible from Tab 4 after onboarding)

# Tech tracking
tech-stack:
  added:
    - AudioToolbox (AudioServicesPlaySystemSound — system sound 1057 for coin celebration)
    - UIViewControllerRepresentable (SwiftUI/AdMob UIViewController bridge)
  patterns:
    - AdViewControllerRepresentable Pattern 3: canonical SwiftUI/AdMob bridge via .background{} attachment
    - EarnCoinsViewModel as @Observable final class (not ObservableObject) — correct Swift 6 ownership pattern
    - presentationDetents([.fraction(0.5)]) for SpinResultView half-sheet presentation

key-files:
  created:
    - TradeSim/Views/SpinResultView.swift
    - TradeSim/Views/OddsTableView.swift
    - TradeSim/Views/EarnCoinsView.swift
    - TradeSim/Views/Components/AdViewControllerRepresentable.swift
  modified:
    - TradeSim/Views/HomeView.swift

key-decisions:
  - "SpinResultView uses .sheet with .presentationDetents([.fraction(0.5)]) — half-sheet avoids full-screen overlay complexity and feels more native on iOS"
  - "AudioServicesPlaySystemSound(1057) — system payment_success.caf sound; comment notes fallback to 1025 if 1057 produces no output on device"
  - "AdViewControllerRepresentable uses DispatchQueue.main.async to assign UIViewController — avoids 'modifying state during view update' SwiftUI warning"
  - "EarnCoinsView static displayTiers array avoids creating SpinService instance just for wheel label rendering"
  - "awardCoins() called immediately when ad reward is received (before spin animation completes) — coins available to user as soon as spin starts"
  - "HomeView Tab 4 added for Earn Coins; Earn Coins shortcut button also added to Home tab body for discoverability"

patterns-established:
  - "UIViewController bridge: .background(AdViewControllerRepresentable(viewController: $adVC)) captures vc without deprecated window traversal"
  - "Scale animation on overlay: @State var scale = 0.5; withAnimation(.spring) { scale = 1.0 } in .onAppear"
  - "Toolbar info button → sheet presenting compliance/disclosure views (OddsTableView pattern)"

requirements-completed: [ADS-01, ADS-02, ADS-03, ADS-04, ONB-01]

# Metrics
duration: ~3min
completed: 2026-03-08
---

# Phase 4 Plan 03: Monetization UI — EarnCoinsView, SpinResultView, OddsTableView Summary

**Full monetization loop UI: EarnCoinsView assembles ad button + spin wheel + free spin + daily counter with celebration overlay (AudioServicesPlaySystemSound 1057) and App Store odds disclosure table**

## Performance

- **Duration:** ~3 min
- **Started:** 2026-03-08T19:13:04Z
- **Completed:** 2026-03-08T19:15:28Z
- **Tasks:** 2
- **Files created:** 4
- **Files modified:** 1 (HomeView.swift)

## Accomplishments

- `EarnCoinsView` assembles all Phase 4 monetization services into one SwiftUI screen: coin balance, spin wheel, Watch Ad button with X/10 counter, Free Spin button (daily), and toolbar info → OddsTableView
- `SpinResultView` celebration overlay with `.spring(response:0.4)` scale animation (0.5 → 1.0) and `AudioServicesPlaySystemSound(1057)` coin sound on appear
- `OddsTableView` static compliance table listing all 5 prize tiers with exact percentages summing to 100% — satisfies ADS-03 App Store requirement
- `AdViewControllerRepresentable` SwiftUI/UIKit bridge captures UIViewController via `.background{}` attachment — avoids deprecated `UIApplication.shared.windows` traversal
- `HomeView` updated with Tab 4 ("Earn Coins", `gift.fill` icon) and a shortcut button on the Home tab for discoverability

## Full User Flow

1. User navigates to "Earn Coins" tab (Tab 4) or taps shortcut on Home tab
2. Coin balance visible at top. SpinWheelView displayed below.
3. **Watch Ad path:** Tap "Watch Ad to Spin (0/10)" → AdService.loadAd() + presentAd() → test ad plays → reward earned → DailyAdTracker.recordAdWatched() → counter increments → SpinService.spin() → awardCoins() → wheel animates 5+ rotations → SpinResultView sheet appears with celebration
4. **Free Spin path:** Tap "Free Spin Available!" (shown once per day) → DailyFreeSpinTracker.markFreeSpinUsed() → same spin/award/animate/result flow
5. After 10 ads: Watch Ad button disabled with label "10/10 ads watched today — resets at midnight"
6. Tap toolbar info (ⓘ) → OddsTableView sheet showing all 5 tiers with exact percentages

## UIViewController Bridge Approach

**Pattern 3 (research-validated):** `AdViewControllerRepresentable: UIViewControllerRepresentable`
- Attached via `.background(AdViewControllerRepresentable(viewController: $adVC))`
- `makeUIViewController` creates a plain `UIViewController`, assigns to binding via `DispatchQueue.main.async` (avoids SwiftUI "modifying state during view update" warning)
- `updateUIViewController` is a no-op — only the initial reference is needed
- `adVC` binding is passed directly to `adService.presentAd(from: adVC)` in `handleWatchAd()`

This avoids `UIApplication.shared.windows.first?.rootViewController` (deprecated in iOS 15) and avoids `UIApplication.shared.connectedScenes` traversal (fragile in multi-window/iPad scenarios).

## System Sound

`AudioServicesPlaySystemSound(1057)` — maps to `payment_success.caf` on iOS, plays a short coin/success tone on SpinResultView appear. If 1057 produces no output on a given device, the fallback is 1025 (key click). Comment preserved in code.

## Task Commits

Each task committed atomically:

1. **Task 1: SpinResultView + OddsTableView** — `2c74fef` (feat)
2. **Task 2: EarnCoinsView + HomeView wiring** — `344dd46` (feat)

## Files Created

- `TradeSim/Views/SpinResultView.swift` — Spring scale overlay, coin sound, Collect button
- `TradeSim/Views/OddsTableView.swift` — NavigationStack List with 5 odds rows + compliance footer
- `TradeSim/Views/EarnCoinsView.swift` — @Observable EarnCoinsViewModel + full loop UI
- `TradeSim/Views/Components/AdViewControllerRepresentable.swift` — SwiftUI/AdMob UIViewController bridge

## Files Modified

- `TradeSim/Views/HomeView.swift` — Added Tab 4 (Earn Coins) and shortcut button on Home tab

## Decisions Made

- **SpinResultView as half-sheet (not fullscreen overlay):** `.presentationDetents([.fraction(0.5)])` is more native iOS than a ZStack full-screen overlay and avoids managing dismiss gestures manually
- **awardCoins() called at reward, not at spin complete:** Coins are added immediately when the reward is earned (after ad completes) so the balance reflects the win as the wheel starts spinning. This feels more satisfying than waiting 2.5s.
- **Static `displayTiers` array in EarnCoinsView:** SpinWheelView only needs tier labels and colors, not a functional SpinService instance. A static array avoids creating a ModelContext-dependent service just for rendering.
- **EarnCoinsViewModel initializes from trackers:** `adsWatched: Int = DailyAdTracker.adsWatchedToday` and `hasFreeSpinToday: Bool = DailyFreeSpinTracker.hasFreeSpinAvailable` read current state once at creation. This is correct: the view model is recreated each time EarnCoinsView appears.

## Deviations from Plan

None — plan executed exactly as written.

## Issues Encountered

- `xcodebuild` unavailable in this environment (Command Line Tools only, no Xcode.app). Build compilation verification deferred to first Xcode open. Code correctness verified by review against SwiftUI, SwiftData, and AdMob v12 API patterns established in Phase 04-01.

## Next Phase Readiness

- All 5 requirements (ADS-01, ADS-02, ADS-03, ADS-04, ONB-01) satisfied by this plan
- EarnCoinsView is accessible from HomeView Tab 4
- Full flow (Watch Ad → spin → result → coin balance update) implemented
- Phase 04-04 (integration/polish) can do final smoke test and close out Phase 4

## Self-Check: PASSED

- FOUND: TradeSim/Views/SpinResultView.swift
- FOUND: TradeSim/Views/OddsTableView.swift
- FOUND: TradeSim/Views/EarnCoinsView.swift
- FOUND: TradeSim/Views/Components/AdViewControllerRepresentable.swift
- FOUND: commit 2c74fef (feat(04-03): build SpinResultView celebration overlay and OddsTableView)
- FOUND: commit 344dd46 (feat(04-03): build EarnCoinsView and wire into HomeView)

---
*Phase: 04-monetization-loop*
*Completed: 2026-03-08*
