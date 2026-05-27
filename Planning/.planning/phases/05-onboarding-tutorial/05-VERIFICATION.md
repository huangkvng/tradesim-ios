---
phase: 05-onboarding-tutorial
verified: 2026-03-08T12:00:00Z
status: passed
score: 20/20 must-haves verified
re_verification:
  previous_status: passed
  previous_score: 20/20
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 5: Onboarding Tutorial Verification Report

**Phase Goal:** New users see tutorial overlay on first launch, can skip or follow 5-step guided tour, earn 100-coin first-trade bonus, and access a Settings tab to restart the tutorial. Free spin banner surfaces on eligible launches.
**Verified:** 2026-03-08T12:00:00Z
**Status:** PASSED
**Re-verification:** Yes — regression check against live codebase (previous verification also passed)

---

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | TutorialViewModel persists step progress across app restarts (UserDefaults) | VERIFIED | Computed get/set properties over `UserDefaults.standard` for all 4 keys: `tutorial.currentStep`, `tutorial.hasCompleted`, `tutorial.hasSkipped`, `tutorial.hasCompletedFirstTrade` |
| 2 | TutorialViewModel.shouldShowTutorial is false after skip() or complete | VERIFIED | `shouldShowTutorial = !hasCompletedTutorial && !hasSkippedTutorial`; `skip()` sets hasSkippedTutorial; `advance()` sets hasCompletedTutorial when next == .completed |
| 3 | TutorialViewModel.restart() resets all three flags to fresh state | VERIFIED | `restart()` writes 0/.welcome, false, false to UserDefaults; explicitly does NOT reset `hasCompletedFirstTrade` (permanent reward) |
| 4 | AppRouter reads UserDefaults at init and sets currentRoute to .tutorial for new users | VERIFIED | `AppRouter.init()` reads `tutorial.hasCompleted` and `tutorial.hasSkipped`; routes to `.tutorial` if both false |
| 5 | AppRouter sets currentRoute to .main for users who have completed or skipped | VERIFIED | `if hasCompleted || hasSkipped { self.currentRoute = .main }` confirmed in AppRouter.swift line 35-36 |
| 6 | TradeSimApp injects AppRouter into the environment | VERIFIED | `@State private var router = AppRouter()` in TradeSimApp; `.environment(router)` applied to HomeView at line 45 |
| 7 | Tutorial overlay shows 5 step cards; tapping Next advances to next card | VERIFIED | TutorialOverlayView iterates `activeSteps = [.welcome, .earnCoins, .chooseAsset, .placeTrade, .checkPortfolio]`; `onNext: { viewModel.advance() }` wired |
| 8 | Skip button appears on every step card and dismisses the overlay | VERIFIED | TutorialStepView always renders "Skip Tutorial" button calling `onSkip()`; no conditional guard |
| 9 | Place Trade step card shows no Next button — it waits for real trade | VERIFIED | `if step == .placeTrade { Text("Complete a buy order to continue") } else { Button("Next ->") }` |
| 10 | Spotlight dim layer passes taps through to real app UI underneath | VERIFIED | SpotlightOverlay has `.allowsHitTesting(false)` at line 26 |
| 11 | TradingService.buy() posts firstTradeCompleted notification and awards 100 coins once | VERIFIED | Lines 129-136: reads flag, sets flag, awards 100 coins, posts `.firstTradeCompleted` — all in correct order |
| 12 | First trade milestone fires exactly once (guarded by hasCompletedFirstTrade flag) | VERIFIED | `if !defaults.bool(forKey: "tutorial.hasCompletedFirstTrade")` guard before award; flag set to true before coin award |
| 13 | HomeView shows a 5th Settings tab alongside Home, Portfolio, History, and Earn Coins | VERIFIED | HomeView has 5 tabs (Home=0, Portfolio=1, History=2, EarnCoins=3, Settings=4); SettingsView at `.tag(4)` |
| 14 | Settings tab has Restart Tutorial button that re-shows the tutorial overlay | VERIFIED | SettingsView calls `tutorialVM.restart()` then `showTutorialOverlay = true`; overlay rendered when `showTutorialOverlay` is true |
| 15 | Settings tab shows free spin status (Ready or Used Today) | VERIFIED | `DailyFreeSpinTracker().hasFreeSpinAvailable` read in SettingsView Daily Spin section |
| 16 | HomeView shows tutorial overlay when tutorialVM.shouldShowTutorial is true | VERIFIED | `.overlay { if tutorialVM.shouldShowTutorial { TutorialOverlayView(viewModel: tutorialVM) } }` on TabView |
| 17 | HomeView shows free spin banner on launch if DailyFreeSpinTracker.hasFreeSpinAvailable | VERIFIED | `.task { showFreeSpinBanner = spinTracker.hasFreeSpinAvailable }` wired in HomeView at line 131 |
| 18 | Free spin banner dismisses on tap and when spin is used | VERIFIED | FreeSpinBannerView has `onDismiss` and `onSpinNow` (calls both onSpinNow+onDismiss); HomeView passes `{ withAnimation { showFreeSpinBanner = false } }` |
| 19 | First-trade milestone toast appears for 3 seconds then fades out | VERIFIED | `.onReceive(.firstTradeCompleted)` sets `showMilestoneToast = true`; `DispatchQueue.main.asyncAfter(deadline: .now() + 3)` sets false |
| 20 | Banner re-checked when app returns from background (scenePhase .active) | VERIFIED | `.onChange(of: scenePhase) { _, phase in if phase == .active { showFreeSpinBanner = spinTracker.hasFreeSpinAvailable } }` at lines 135-138 |

**Score:** 20/20 truths verified

---

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `TradeSim/ViewModels/TutorialViewModel.swift` | Tutorial state machine with advance/skip/restart; first-trade milestone award; TutorialStep enum | VERIFIED | 179 lines; TutorialStep (Int, Hashable, 6 cases), HighlightTarget, TutorialViewModel @Observable, Notification.Name.firstTradeCompleted |
| `TradeSim/App/AppRouter.swift` | Launch routing enum and @Observable router | VERIFIED | 51 lines; AppRoute enum (.tutorial/.main), AppRouter @Observable with UserDefaults init, goToMain()/goToTutorial() |
| `TradeSim/App/TradeSimApp.swift` | AppRouter injected as environment; MobileAds.shared.start() present | VERIFIED | `@State private var router = AppRouter()` + `.environment(router)` on HomeView; `Task { await MobileAds.shared.start() }` in init |
| `TradeSim/Views/Components/SpotlightOverlay.swift` | Dim layer with blendMode(.destinationOut) cutout | VERIFIED | 28 lines; compositingGroup() + destinationOut + allowsHitTesting(false) |
| `TradeSim/Views/TutorialStepView.swift` | Single step card with title, instruction, Skip, and Next/Finish buttons | VERIFIED | 54 lines; Skip on every step, no Next on .placeTrade, "Finish Tutorial" on .checkPortfolio, maxWidth 500 |
| `TradeSim/Views/TutorialOverlayView.swift` | ZStack overlay with dim layer, spotlight cutout, and step card ScrollView | VERIFIED | 67 lines; @Bindable var viewModel, scrollDisabled(true), onChange for step transitions |
| `TradeSim/Services/TradingService.swift` | buy() with first-trade detection and notification post | VERIFIED | Lines 129-136: read flag, set flag, award coins, post notification — all in correct order |
| `TradeSim/Views/SettingsView.swift` | Settings tab with Restart Tutorial and Free Spin Status | VERIFIED | 54 lines; Restart Tutorial button, Daily Spin status row, inline TutorialOverlayView overlay |
| `TradeSim/Views/FreeSpinBannerView.swift` | Dismissible top banner with sparkles icon and Spin Now CTA | VERIFIED | 31 lines; sparkles icon, "Your free spin is ready!", Spin Now (.borderedProminent), dismiss X |
| `TradeSim/Views/HomeView.swift` | 5-tab TabView; tutorial overlay; free spin banner; milestone toast | VERIFIED | 230 lines; 5 tabs (Home+Portfolio+History+EarnCoins+Settings), all overlays present and wired |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| TutorialViewModel.swift | UserDefaults.standard | direct get/set on `tutorial.*` keys | WIRED | All 4 computed properties use `defaults.integer/bool/set` |
| AppRouter.swift | UserDefaults.standard | read tutorial.hasCompleted and tutorial.hasSkipped at init | WIRED | `defaults.bool(forKey: "tutorial.hasCompleted")` + `defaults.bool(forKey: "tutorial.hasSkipped")` in init |
| TradeSimApp.swift | AppRouter.swift | `.environment(router)` | WIRED | Line 45: `.environment(router)` on HomeView |
| TutorialOverlayView.swift | TutorialViewModel.swift | `@Bindable var viewModel: TutorialViewModel` | WIRED | Line 4 of TutorialOverlayView.swift |
| TutorialOverlayView.swift | SpotlightOverlay.swift | `SpotlightOverlay(highlightFrame:)` in ZStack | WIRED | `SpotlightOverlay(highlightFrame: highlightFrame)` in body |
| TradingService.swift | Notification.Name.firstTradeCompleted | `NotificationCenter.default.post(name: .firstTradeCompleted)` | WIRED | Line 135 of TradingService.swift |
| HomeView.swift | TutorialOverlayView.swift | `.overlay { if tutorialVM.shouldShowTutorial }` | WIRED | Lines 92-98 of HomeView.swift |
| HomeView.swift | FreeSpinBannerView.swift | `.overlay(alignment: .top) { if showFreeSpinBanner }` | WIRED | Lines 100-109 of HomeView.swift |
| HomeView.swift | Notification.Name.firstTradeCompleted | `.onReceive(NotificationCenter.default.publisher(for: .firstTradeCompleted))` | WIRED | Lines 140-146 of HomeView.swift |
| SettingsView.swift | TutorialViewModel.swift | `tutorialVM.restart()` on button tap | WIRED | Lines 13-14 of SettingsView.swift |

---

### Requirements Coverage

| Requirement | Source Plans | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| ONB-02 | 05-01, 05-02, 05-03, 05-04 | User completes interactive tutorial (guided first trade in < 3 min) | SATISFIED | TutorialOverlayView (5-step guided tour), TradingService first-trade detection (100-coin bonus), milestone toast, tutorial persistence across restarts |
| ONB-03 | 05-01, 05-02, 05-03, 05-04 | User receives one free spin per day (no ads required) | SATISFIED | FreeSpinBannerView surfaces DailyFreeSpinTracker.hasFreeSpinAvailable on every eligible launch; free spin status in SettingsView; scenePhase re-check on foreground |
| ONB-04 | 05-01, 05-02, 05-03, 05-04 | User plays immediately without registration (guest mode with local UUID) | SATISFIED (Phase 1) | GuestUserService.getOrCreateGuestID() called in TradeSimApp.onAppear and HomeView; REQUIREMENTS.md marks as Complete via Phase 1 (01-01, 01-03 verified) |

Note: ONB-04 is marked Complete in REQUIREMENTS.md with implementation credit to Phase 1 (01-01, 01-03 verified). Phase 5 plans claim it because the tutorial system depends on guest mode being active — the requirement was implemented and verified in Phase 1. No gap.

---

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `TradeSim/App/TradeSimApp.swift` | 37 | `// TODO: Phase 9 — add UMP consent flow before MobileAds.start()` | Info | Future Phase 9 work; no impact on Phase 5 goal |

No blocker or warning anti-patterns found in Phase 5 files. The single TODO is a planned Phase 9 deferral in a pre-existing Phase 4 file with no impact on tutorial, onboarding, or free spin functionality.

---

### Human Verification Required

Phase 5 Plan 04 was a human verification checkpoint. The SUMMARY records that all interactive test suites passed on the 2026-03-08 review. The following behaviors are confirmed by prior human approval and cannot be re-verified programmatically:

**1. Tutorial auto-advance on first trade**
- Test: Execute a buy order while on Step 4 (Place Trade) of the tutorial
- Expected: Tutorial auto-advances to Step 5 (Check Portfolio) without tapping Next
- Why human: NotificationCenter timing and step guard behavior require live execution

**2. Tutorial persistence across app kill/relaunch**
- Test: Complete or skip tutorial, kill app, relaunch
- Expected: Overlay does NOT reappear
- Why human: Requires process kill and relaunch to test UserDefaults persistence behavior

**3. Milestone toast timing**
- Test: Complete first trade, observe toast duration
- Expected: "+100 Bonus Coins! First Trade Complete!" appears and fades after approximately 3 seconds
- Why human: Animation timing requires visual inspection

**4. Free spin banner slide-in animation**
- Test: Launch app with free spin available; observe banner entry
- Expected: Banner slides in from top with spring animation
- Why human: SwiftUI animation quality requires visual inspection

All four were approved by the human reviewer in Plan 04 (2026-03-08).

---

### Re-Verification Summary

No regressions found. All 10 artifacts read directly from `/Users/huangkang/TradeSim` — every file is substantive and matches the implementation documented in the initial verification. All 20 observable truths hold. All 10 key links are wired. Requirements ONB-02, ONB-03, and ONB-04 are all marked Complete in REQUIREMENTS.md.

Specific regression checks performed:
- `TradeSim/ViewModels/TutorialViewModel.swift` (179 lines): UserDefaults persistence, shouldShowTutorial logic, restart() semantics, advance() step gate — all intact
- `TradeSim/App/AppRouter.swift` (51 lines): UserDefaults read at init, correct branching to .tutorial/.main — intact
- `TradeSim/App/TradeSimApp.swift` (70 lines): AppRouter environment injection, GuestUserService call — intact
- `TradeSim/Services/TradingService.swift` (lines 129-136): first-trade guard, flag set before coin award, notification post — intact
- `TradeSim/Views/HomeView.swift` (230 lines): 5-tab structure, tutorial overlay, free spin banner, milestone toast, scenePhase handler — intact
- `TradeSim/Views/SettingsView.swift` (54 lines): Restart Tutorial button with restart()+showTutorialOverlay, Daily Spin status row — intact
- `TradeSim/Views/TutorialOverlayView.swift` (67 lines): 5 activeSteps, advance/skip wired, scrollDisabled — intact
- `TradeSim/Views/TutorialStepView.swift` (54 lines): Skip always present, no Next on .placeTrade, Finish on .checkPortfolio — intact
- `TradeSim/Views/Components/SpotlightOverlay.swift` (28 lines): allowsHitTesting(false), destinationOut blend — intact
- `TradeSim/Views/FreeSpinBannerView.swift` (31 lines): sparkles icon, Spin Now CTA, dismiss X — intact

---

_Verified: 2026-03-08T12:00:00Z_
_Verifier: Claude (gsd-verifier)_
