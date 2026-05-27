---
phase: 04-monetization-loop
verified: 2026-03-08T20:00:00Z
status: human_needed
score: 9/10 must-haves verified
re_verification: false
human_verification:
  - test: "Full ad -> spin -> result -> coin balance update flow end-to-end"
    expected: "Test ad plays, reward fires, wheel spins, SpinResultView appears, coin balance increments"
    why_human: "AdMob callback timing (userDidEarnRewardHandler), SwiftUI sheet presentation, and coin balance update are async flows that cannot be verified by static grep"
  - test: "Simulator verified: Human confirmed all 8 checklist items per 04-04-SUMMARY.md"
    expected: "All 8 items pass — ad flow, spin animation, celebration, daily cap, free spin, odds table, persistence, crash safety"
    why_human: "04-04 is a human-checkpoint plan. SUMMARY documents human approval recorded on 2026-03-08 for all 8 items. Verifier cannot re-run simulator independently."
---

# Phase 4: Monetization Loop Verification Report

**Phase Goal:** AdMob integration, spin wheel service, probability engine, daily ad cap — complete monetization loop where users watch ads to earn coins for trading.
**Verified:** 2026-03-08T20:00:00Z
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| #  | Truth                                                                                       | Status     | Evidence                                                                         |
|----|---------------------------------------------------------------------------------------------|------------|----------------------------------------------------------------------------------|
| 1  | AdMob SDK v12 initialized at app launch via MobileAds.shared.start()                        | VERIFIED   | TradeSimApp.swift line 35: `Task { await MobileAds.shared.start() }`; import GoogleMobileAds at top |
| 2  | AdService.presentAd() uses withCheckedContinuation and returns true only via reward callback | VERIFIED   | AdService.swift line 60: `return await withCheckedContinuation { continuation in`; reward fires `continuation.resume(returning: true)` inside `userDidEarnRewardHandler` only |
| 3  | DailyAdTracker enforces maxDailyAds cap with midnight calendar reset                         | VERIFIED   | DailyAdTracker.swift: `canWatchAd` uses `adsWatchedToday < AppConstants.maxDailyAds`; midnight reset via `Calendar.current.isDateInToday` check on stored date |
| 4  | DailyFreeSpinTracker grants exactly one free spin per calendar day                           | VERIFIED   | DailyFreeSpinTracker.swift: `hasFreeSpinAvailable` returns false after `markFreeSpinUsed()` stores Date(); resets via `!Calendar.current.isDateInToday(lastDate)` |
| 5  | SpinService.spin() uses cumulative probability (40/35/20/4/1%) with winner-before-angle     | VERIFIED   | SpinService.swift lines 74-84: roll computed first; winner resolved before angle calculation at line 93-98; tiers array hardcodes 0.40/0.35/0.20/0.04/0.01 |
| 6  | SpinWheelView uses Canvas rendering with rotationEffect animation                            | VERIFIED   | SpinWheelView.swift: `Canvas { context, size in ... }` for wheel drawing; `.rotationEffect(Angle(degrees: rotationAngle))` and `.animation(.interpolatingSpring(stiffness: 20, damping: 10), value: rotationAngle)` present |
| 7  | EarnCoinsView wires all services together: ad button, counter, free spin, spin wheel         | VERIFIED   | EarnCoinsView.swift: calls `adService.presentAd(from: adVC)`, `DailyAdTracker.recordAdWatched()`, `DailyFreeSpinTracker.markFreeSpinUsed()`, `SpinService(context: context).spin()`, `awardCoins()` — all wired |
| 8  | SpinResultView celebration overlay exists with coins awarded display                         | VERIFIED   | SpinResultView.swift: `Text("🎉 You won!")`, `Text(result.tier.label)`, `Text("+\(Int(result.tier.coins)) coins")`; `AudioServicesPlaySystemSound(1057)` on appear; scale animation 0.5→1.0 |
| 9  | OddsTableView shows all 5 payout tiers with exact percentages (ADS-03)                      | VERIFIED   | OddsTableView.swift: 5 hardcoded rows — 100 Coins 40%, 250 Coins 35%, 500 Coins 20%, 1,000 Coins 4%, 5,000 Coins 1%; footer disclaimer present |
| 10 | HomeView has 4th "Earn Coins" tab embedding EarnCoinsView                                    | VERIFIED   | HomeView.swift line 68: `EarnCoinsView()` as Tab 4 with `Label("Earn Coins", systemImage: "gift.fill")`; also shortcut button on Home tab at line 119 |

**Score:** 10/10 truths verified (automated) — 1 truth requires human for end-to-end runtime confirmation (see Human Verification section)

---

### Required Artifacts

| Artifact                                             | Expected                                          | Status     | Details                                                     |
|------------------------------------------------------|---------------------------------------------------|------------|-------------------------------------------------------------|
| `TradeSim/Services/AdService.swift`                  | Async rewarded ad loader/presenter using AdMob v12 | VERIFIED   | 85 lines; `@MainActor`, `FullScreenContentDelegate`, `RewardedAd`, `withCheckedContinuation` |
| `TradeSim/Services/DailyAdTracker.swift`             | Daily ad count tracking with midnight reset        | VERIFIED   | 58 lines; stateless struct; countKey, dateKey, `Calendar.current.isDateInToday` |
| `TradeSim/Services/DailyFreeSpinTracker.swift`       | One free spin per calendar day detection           | VERIFIED   | 43 lines; stateless struct; lastSpinDateKey, `isDateInToday` |
| `TradeSim/Services/SpinService.swift`                | Probability engine + SpinRecord persistence        | VERIFIED   | 120 lines; tiers array with 5 entries; cumulative roll; `context.insert(record)`; `awardCoins()` |
| `TradeSim/Views/SpinWheelView.swift`                 | Canvas spin wheel with rotationEffect animation    | VERIFIED   | 189 lines; `Canvas`, `rotationEffect`, `interpolatingSpring`; pointer counter-rotates |
| `TradeSim/Views/EarnCoinsView.swift`                 | Full monetization loop UI                          | VERIFIED   | 283 lines; `EarnCoinsViewModel`; all 4 service integrations; `.background(AdViewControllerRepresentable)` |
| `TradeSim/Views/SpinResultView.swift`                | Celebration overlay with coins awarded             | VERIFIED   | 77 lines; scale animation; AudioToolbox sound 1057; `onDismiss` |
| `TradeSim/Views/OddsTableView.swift`                 | Static odds table (ADS-03 compliance)              | VERIFIED   | 96 lines; 5 OddsRow entries; exact probabilities; disclaimer footer |
| `TradeSim/Views/Components/AdViewControllerRepresentable.swift` | SwiftUI/UIKit bridge for AdMob      | VERIFIED   | 42 lines; `UIViewControllerRepresentable`; `@Binding var viewController` |
| `TradeSim/Models/SpinRecord.swift`                   | SwiftData model for spin history                   | VERIFIED   | `@Model`, `coinsAwarded`, `source`, `date`, `UUID` |
| `TradeSim/App/AppConstants.swift`                    | maxDailyAds, rewardedAdUnitID, adMobAppID          | VERIFIED   | `maxDailyAds = 10`; `rewardedAdUnitID` uses `#if DEBUG` test ID; `adMobAppID` from Info.plist |

---

### Key Link Verification

| From                                    | To                              | Via                                            | Status  | Details                                          |
|-----------------------------------------|---------------------------------|------------------------------------------------|---------|--------------------------------------------------|
| `TradeSimApp.swift`                     | `AdService.swift`               | `Task { await MobileAds.shared.start() }`      | WIRED   | Line 35; GoogleMobileAds imported at top         |
| `AdService.swift`                       | `RewardedAd`                    | `RewardedAd.load(with: adUnitID, request: Request())` | WIRED | Line 36-40; async/await load with error handling |
| `EarnCoinsView.swift`                   | `AdService.swift`               | `await adService.presentAd(from: adVC)`        | WIRED   | Line 232; result checked `if earned {`           |
| `EarnCoinsView.swift`                   | `DailyAdTracker.swift`          | `DailyAdTracker.recordAdWatched()` / `canWatchAd` | WIRED | Lines 235-236, 175; both read and write paths present |
| `EarnCoinsView.swift`                   | `DailyFreeSpinTracker.swift`    | `DailyFreeSpinTracker.markFreeSpinUsed()` / `hasFreeSpinAvailable` | WIRED | Lines 256, 17; used in viewModel init and handleFreeSpin |
| `SpinService.swift`                     | `SpinRecord.swift`              | `context.insert(SpinRecord(coinsAwarded: ..., source: ...))` | WIRED | Lines 101-103; `try? context.save()` follows |
| `SpinWheelView.swift`                   | `SpinService.swift` (via parent) | `rotationAngle` binding driven by `spinService.spin().rotationAngle` | WIRED | EarnCoinsView sets `viewModel.rotationAngle += result.rotationAngle` after spin(); passed to SpinWheelView via `$viewModel.rotationAngle` |
| `HomeView.swift`                        | `EarnCoinsView.swift`           | Tab 4 in TabView                               | WIRED   | Line 68: `EarnCoinsView()` with `.tag(3)`        |
| `EarnCoinsView.swift`                   | `AdViewControllerRepresentable` | `.background(AdViewControllerRepresentable(viewController: $adVC))` | WIRED | Line 123; `$adVC` binding captures the UIViewController |

---

### Requirements Coverage

| Requirement | Source Plan | Description                                              | Status      | Evidence                                                            |
|-------------|-------------|----------------------------------------------------------|-------------|---------------------------------------------------------------------|
| ADS-01      | 04-01, 04-03, 04-04 | Rewarded ad grants spin ticket                   | SATISFIED   | AdService.presentAd() → earned=true → SpinService.spin() in handleWatchAd() |
| ADS-02      | 04-02, 04-03, 04-04 | Spin wheel with correct probabilities and animation | SATISFIED | SpinService: 40/35/20/4/1 tiers; SpinWheelView: Canvas + rotationEffect + spring |
| ADS-03      | 04-03, 04-04 | Odds disclosed in-app with exact percentages              | SATISFIED   | OddsTableView: 5 rows with exact %; accessible via toolbar info button in EarnCoinsView |
| ADS-04      | 04-01, 04-03, 04-04 | Daily ad cap of 10                               | SATISFIED   | DailyAdTracker: `canWatchAd = adsWatchedToday < AppConstants.maxDailyAds (10)`; button disabled and relabeled at cap |
| ONB-01      | 04-01, 04-03, 04-04 | Free spin on first daily launch                  | SATISFIED   | DailyFreeSpinTracker.hasFreeSpinAvailable; freeSpinButton section in EarnCoinsView; `viewModel.hasFreeSpinToday` initialized from tracker |

---

### Anti-Patterns Found

| File                          | Line | Pattern                                             | Severity | Impact                                           |
|-------------------------------|------|-----------------------------------------------------|----------|--------------------------------------------------|
| `TradeSimApp.swift`           | 33   | `// TODO: Phase 9 — add UMP consent flow`           | Info     | Intentional deferral; documented in plan. No impact on Phase 4 goal. |
| `HomeViewModel.swift`         | 34   | `// TODO: Phase 2 — replace with @Query from SwiftData` | Info  | Not a Phase 4 file; pre-existing from earlier phase. No impact. |

No blocker or warning anti-patterns found in Phase 4 files.

---

### Human Verification Required

#### 1. End-to-End Ad Flow Runtime Confirmation

**Test:** Launch TradeSim in iPhone 16 Simulator with DEBUG build (test ad unit ID `ca-app-pub-3940256099942544/1712485313` is pre-configured in AppConstants). Navigate to Earn Coins tab. Tap "Watch Ad to Spin". Complete the test ad. Observe: wheel spins, SpinResultView appears, coin balance increments.

**Expected:** Full async chain fires without error — AdMob test ad serves, `userDidEarnRewardHandler` callback fires (not dismiss handler), `presentAd()` returns `true`, `DailyAdTracker.recordAdWatched()` called, `SpinService.spin()` executes, `SpinWheelView` animates, `SpinResultView` presented with correct tier and coins.

**Why human:** The `withCheckedContinuation` bridge between AdMob's ObjC callback and Swift async/await cannot be tested by static analysis. The UIViewController capture via `AdViewControllerRepresentable.background{}` depends on SwiftUI lifecycle timing that only manifests at runtime.

**Note:** Per 04-04-SUMMARY.md, human approval was already recorded on 2026-03-08 confirming all 8 checklist items passed. This item is flagged as human_needed because the verifier cannot independently confirm simulator execution — the evidence of approval exists in the SUMMARY.

---

### Gaps Summary

No automated gaps found. All 10 observable truths pass static verification. All artifacts are substantive (not stubs). All key links are wired (not orphaned). The `human_needed` status reflects that the one blocking async runtime flow (AdMob callback chain) requires simulator confirmation, which has been documented as approved in 04-04-SUMMARY.md.

---

_Verified: 2026-03-08T20:00:00Z_
_Verifier: Claude (gsd-verifier)_
