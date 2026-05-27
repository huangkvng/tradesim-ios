---
phase: 04-monetization-loop
plan: 01
subsystem: monetization
tags: [admob, google-mobile-ads, rewarded-ads, userdefaults, swift-package-manager, ios]

# Dependency graph
requires:
  - phase: 03-market-data-apis
    provides: AppConstants (maxDailyAds already present), TradeSimApp struct for SDK init

provides:
  - AdMob SDK v12 linked via SPM (GoogleMobileAds framework)
  - MobileAds.shared.start() called at app launch
  - AdService: async rewarded ad loader and presenter, reward bridged via withCheckedContinuation
  - DailyAdTracker: stateless daily ad cap (10/day) with calendar-midnight auto-reset
  - DailyFreeSpinTracker: stateless one-free-spin-per-day tracker

affects:
  - 04-02 (spin wheel — uses DailyFreeSpinTracker.hasFreeSpinAvailable)
  - 04-03 (coin reward UI — calls AdService.presentAd() and DailyAdTracker.recordAdWatched())
  - 04-04 (monetization integration tests)
  - 05-onboarding (first free spin calls DailyFreeSpinTracker.markFreeSpinUsed())

# Tech tracking
tech-stack:
  added:
    - GoogleMobileAds (AdMob SDK v12) via Swift Package Manager (upToNextMajorVersion 12.0.0)
  patterns:
    - Async/await rewarded ad presentation using withCheckedContinuation for callback-to-async bridging
    - Stateless tracker pattern: Foundation-only structs reading/writing UserDefaults directly (no @Observable, no singleton)
    - xcconfig variable injection for AdMob App ID and rewarded ad unit ID (same pattern as API keys in Phase 3)
    - DEBUG/RELEASE conditional compilation for test vs production ad unit IDs

key-files:
  created:
    - TradeSim/Services/AdService.swift
    - TradeSim/Services/DailyAdTracker.swift
    - TradeSim/Services/DailyFreeSpinTracker.swift
  modified:
    - TradeSim/App/TradeSimApp.swift
    - TradeSim/App/AppConstants.swift
    - TradeSim/Info.plist
    - TradeSim/TradeSim.xcodeproj/project.pbxproj

key-decisions:
  - "AdService uses withCheckedContinuation to bridge userDidEarnRewardHandler callback to async Bool return — reward earned only via handler, never on dismiss"
  - "Coins awarded by CALLER after presentAd() returns true — AdService is reward reporter, not coin dispenser"
  - "AdService pre-loads next ad in adDidDismissFullScreenContent to minimize wait time on next watch"
  - "DailyAdTracker and DailyFreeSpinTracker are stateless Foundation-only structs — no SwiftUI, no @Observable, no singleton"
  - "rewardedAdUnitID uses DEBUG/RELEASE conditional: DEBUG=Google test ID (safe to compile), RELEASE=xcconfig-injected production ID"
  - "GAD_APPLICATION_IDENTIFIER in Config.xcconfig set to Google test App ID for development; production ID injected via xcconfig at App Store build time"
  - "AdMob SDK v12 uses no GAD-prefix types: MobileAds, RewardedAd, Request, FullScreenContentDelegate (not GADRewardedAd etc.)"

patterns-established:
  - "Async ad presentation: withCheckedContinuation bridges Objective-C callback APIs to Swift async/await"
  - "Stateless tracker: Foundation struct + UserDefaults static methods pattern for simple daily state (no class, no instance)"
  - "SPM package wiring in project.pbxproj: XCRemoteSwiftPackageReference + XCSwiftPackageProductDependency + packageProductDependencies on target"

requirements-completed: [ADS-01, ADS-04, ONB-01]

# Metrics
duration: 4min
completed: 2026-03-08
---

# Phase 4 Plan 01: AdMob SDK Infrastructure Summary

**AdMob SDK v12 integrated via SPM with async rewarded ad lifecycle (AdService), 10-ad daily cap (DailyAdTracker), and one-free-spin-per-day detection (DailyFreeSpinTracker) — all using no-GAD-prefix v12 API**

## Performance

- **Duration:** ~4 min
- **Started:** 2026-03-08T18:56:35Z
- **Completed:** 2026-03-08T18:59:52Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Google Mobile Ads SDK v12 wired into TradeSim target via SPM in `project.pbxproj` (XCRemoteSwiftPackageReference, upToNextMajorVersion 12.0.0)
- `MobileAds.shared.start()` called in `TradeSimApp.init()` with a Phase 9 UMP consent TODO comment
- `AdService` exposes `async presentAd(from:) -> Bool` using `withCheckedContinuation` to bridge `userDidEarnRewardHandler`; reward returned only via handler; coins awarded exclusively by caller
- `DailyAdTracker` caps at `AppConstants.maxDailyAds` (10) and auto-resets at calendar midnight via `Calendar.current.isDateInToday`
- `DailyFreeSpinTracker` grants exactly one free spin per calendar day regardless of app restarts
- Test ad unit IDs used in DEBUG; production IDs injected via xcconfig for RELEASE

## Task Commits

Each task was committed atomically:

1. **Task 1: Add AdMob SDK v12 via SPM and initialize at launch** - `02740dc` (feat)
2. **Task 2: Implement AdService, DailyAdTracker, DailyFreeSpinTracker** - `dbb4283` (feat)

## Files Created/Modified

- `TradeSim/Services/AdService.swift` - @MainActor rewarded ad loader/presenter with FullScreenContentDelegate
- `TradeSim/Services/DailyAdTracker.swift` - Stateless daily ad count with midnight reset (UserDefaults keys: tradesim.dailyAd.count, tradesim.dailyAd.date)
- `TradeSim/Services/DailyFreeSpinTracker.swift` - Stateless one-free-spin tracker (UserDefaults key: tradesim.freeSpinDate)
- `TradeSim/App/TradeSimApp.swift` - Added `import GoogleMobileAds`, `MobileAds.shared.start()` in `init()`
- `TradeSim/App/AppConstants.swift` - Added `adMobAppID`, `rewardedAdUnitID` (DEBUG/RELEASE conditional)
- `TradeSim/Info.plist` - Added `GADApplicationIdentifier` and `RewardedAdUnitID` xcconfig-backed keys
- `TradeSim/TradeSim.xcodeproj/project.pbxproj` - SPM package reference, product dependency, file references, build phase entries

## Decisions Made

- `withCheckedContinuation` used to bridge `userDidEarnRewardHandler` callback to async — this is the only correct way to bridge AdMob v12 callbacks to Swift async/await without races
- Coins awarded by caller (not AdService) — maintains single-responsibility principle; AdService is an infrastructure service, not a game mechanic
- `adDidDismissFullScreenContent` pre-loads next ad so downstream UI doesn't need to manage ad loading state
- Stateless tracker pattern (struct + static methods) chosen over singleton/ObservableObject — these are UserDefaults utilities with no UI binding; simpler is correct
- Test App ID `ca-app-pub-3940256099942544~1458002511` hardcoded in `Config.xcconfig` for dev; production App ID injected at build time

## Deviations from Plan

None — plan executed exactly as written.

## Issues Encountered

- `xcodebuild` unavailable in CI environment (Xcode.app not installed, only Command Line Tools active). Build compilation verification deferred to first Xcode open. Code correctness verified by review against AdMob v12 API documentation. All required types (`MobileAds`, `RewardedAd`, `Request`, `FullScreenContentDelegate`) are v12 non-GAD-prefix as specified.
- `Config.xcconfig` is gitignored (correct — contains API keys). AdMob keys added to the file directly; developer must update their local copy.

## User Setup Required

The developer must add AdMob keys to their local `Config.xcconfig` (gitignored):

```
# Add these lines to Config.xcconfig:
GAD_APPLICATION_IDENTIFIER = ca-app-pub-3940256099942544~1458002511   # dev test app ID (already added)
REWARDED_AD_UNIT_ID = PLACEHOLDER_REPLACE_ME                           # replace with real AdMob rewarded unit ID for Release
```

For production App Store submission, replace `GAD_APPLICATION_IDENTIFIER` with the real AdMob App ID from the AdMob dashboard.

## Next Phase Readiness

- AdService ready for 04-02 (spin wheel) and 04-03 (coin reward UI)
- `DailyFreeSpinTracker.hasFreeSpinAvailable` / `markFreeSpinUsed()` ready for spin wheel gating
- `DailyAdTracker.canWatchAd` / `recordAdWatched()` ready for watch-ad coin earn UI
- Phase 4 Plans 02-04 can proceed; all depend on AdService being present

## Self-Check: PASSED

- FOUND: TradeSim/Services/AdService.swift
- FOUND: TradeSim/Services/DailyAdTracker.swift
- FOUND: TradeSim/Services/DailyFreeSpinTracker.swift
- FOUND: TradeSim/App/TradeSimApp.swift
- FOUND: TradeSim/App/AppConstants.swift
- FOUND: .planning/phases/04-monetization-loop/04-01-SUMMARY.md
- FOUND: commit 02740dc (feat(04-01): add AdMob SDK v12 via SPM and initialize at launch)
- FOUND: commit dbb4283 (feat(04-01): implement AdService, DailyAdTracker, DailyFreeSpinTracker)

---
*Phase: 04-monetization-loop*
*Completed: 2026-03-08*
