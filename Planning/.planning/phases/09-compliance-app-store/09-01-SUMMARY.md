---
phase: 09-compliance-app-store
plan: "01"
subsystem: compliance
tags: [ump, admob, gdpr, ccpa, att, privacy-manifest, swift-package-manager]

# Dependency graph
requires:
  - phase: 04-monetization-loop
    provides: AdMob SDK (GoogleMobileAds), AdService, GADApplicationIdentifier in Info.plist
  - phase: 05-onboarding-tutorial
    provides: AppRouter, tutorialCompleted/tutorialSkipped UserDefaults flags for onboarding gate
provides:
  - UMP SDK 3.0.0 (GoogleUserMessagingPlatform) Swift Package dependency
  - ConsentManager @Observable actor with requestConsentAndLoadAds() and presentPrivacyOptionsForm()
  - PrivacyInfo.xcprivacy with NSPrivacyCollectedDataTypeDeviceID and CA92.1 UserDefaults reason
  - NSUserTrackingUsageDescription in Info.plist for ATT prompt
  - Consent-gated AdMob initialization (GADMobileAds.sharedInstance().start() gated on canRequestAds)
affects: [10-launch-polish, SettingsView (privacy options re-entry), EarnCoinsView (canShowAds gate)]

# Tech tracking
tech-stack:
  added:
    - GoogleUserMessagingPlatform 3.0.0 (UMP SDK via Swift Package Manager)
  patterns:
    - Consent-first AdMob initialization (requestConsentInfoUpdate → loadAndPresentIfRequired → canRequestAds → start())
    - @Observable ConsentManager on @MainActor for GDPR/CCPA compliance
    - PrivacyInfo.xcprivacy property list for App Store privacy manifest requirement

key-files:
  created:
    - TradeSim/Compliance/ConsentManager.swift
    - TradeSim/PrivacyInfo.xcprivacy
  modified:
    - TradeSim/Info.plist (NSUserTrackingUsageDescription added)
    - TradeSim/App/TradeSimApp.swift (removed unconditional MobileAds.start(); consent flow wired)
    - TradeSim.xcodeproj/project.pbxproj (UMP SPM reference, Compliance group, PrivacyInfo resources)

key-decisions:
  - "UMP SDK handles ATT (IDFA prompt) internally — do NOT call ATTrackingManager separately (double prompt risk)"
  - "ConsentManager.requestConsentAndLoadAds() gated on afterOnboarding Bool to avoid ATT before user sees app value"
  - "onboarding gate reads tutorialCompleted OR tutorialSkipped UserDefaults flags (set by Phase 5 AppRouter/TutorialViewModel)"
  - "consentManager injected as @State + .environment() in TradeSimApp — same pattern as router and marketDataService"
  - "PrivacyInfo.xcprivacy placed at TradeSim/ root and added to Resources build phase — App Store Connect requires bundle membership"
  - "NSPrivacyTracking = true because AdMob uses IDFA for cross-app tracking"

patterns-established:
  - "Consent-first: always requestConsentInfoUpdate before any ad SDK initialization"
  - "Actor isolation on ConsentManager (@MainActor) matches PortfolioViewModel and LeaderboardService patterns"
  - "UIWindowScene extraction for consent form presentation — same pattern required for any UIKit sheet from SwiftUI"

requirements-completed: [CMP-02]

# Metrics
duration: ~13min
completed: 2026-03-14
---

# Phase 09 Plan 01: Compliance App Store Summary

**UMP SDK 3.0.0 SPM dependency added with consent-gated AdMob init via ConsentManager actor and PrivacyInfo.xcprivacy privacy manifest**

## Performance

- **Duration:** ~13 min
- **Started:** 2026-03-14T02:20:00Z
- **Completed:** 2026-03-14T02:33:21Z
- **Tasks:** 2
- **Files modified:** 5 (project.pbxproj, Info.plist, TradeSimApp.swift, ConsentManager.swift created, PrivacyInfo.xcprivacy created)

## Accomplishments

- Added GoogleUserMessagingPlatform 3.0.0 to project.pbxproj via XCRemoteSwiftPackageReference (upToNextMajor from 3.0.0) — will resolve on next Xcode open
- Implemented ConsentManager.swift with the exact UMP flow: requestConsentInfoUpdate → loadAndPresentIfRequired → canRequestAds check → GADMobileAds.sharedInstance().start()
- Created PrivacyInfo.xcprivacy declaring NSPrivacyCollectedDataTypeDeviceID (AdMob tracking), NSPrivacyAccessedAPICategoryUserDefaults (CA92.1), tracking domains, and NSPrivacyTracking=true
- Updated TradeSimApp.swift to remove unconditional MobileAds.shared.start() call; consent flow now gated on onboarding completion

## Task Commits

Each task was committed atomically:

1. **Task 1: Add UMP SDK 3.0.0 via Swift Package Manager** - `e988514` (feat)
2. **Task 2: Implement ConsentManager and PrivacyInfo.xcprivacy** - `2387d29` (feat)

**Plan metadata:** `c4ea4fe` (docs: complete compliance consent-manager plan)

## Files Created/Modified

- `/Users/huangkang/TradeSim/TradeSim/Compliance/ConsentManager.swift` - @Observable @MainActor consent manager with requestConsentAndLoadAds() and presentPrivacyOptionsForm()
- `/Users/huangkang/TradeSim/TradeSim/PrivacyInfo.xcprivacy` - Apple privacy manifest with DeviceID, UserDefaults CA92.1, tracking domains
- `/Users/huangkang/TradeSim/TradeSim/Info.plist` - Added NSUserTrackingUsageDescription for ATT prompt
- `/Users/huangkang/TradeSim/TradeSim/App/TradeSimApp.swift` - Removed unconditional MobileAds start; consentManager @State + .environment() injected; consent flow in onAppear
- `/Users/huangkang/TradeSim/TradeSim.xcodeproj/project.pbxproj` - UMP SPM reference, Compliance group, ConsentManager/PrivacyInfo build phase entries

## Decisions Made

- UMP SDK handles ATT internally via IDFA message in AdMob console — do NOT add AppTrackingTransparency framework separately (causes double prompt)
- ConsentManager uses `afterOnboarding` Bool gate checking `tutorialCompleted || tutorialSkipped` UserDefaults flags from Phase 5
- consentManager injected via `@State private var consentManager = ConsentManager()` and `.environment(consentManager)` — consistent with project pattern for @Observable singletons
- PrivacyInfo.xcprivacy added to both PBXFileReference, PBXGroup (TradeSim root), and PBXResourcesBuildPhase — all three required for App Store recognition
- Xcode is not installed on this machine (only Command Line Tools) so build verification was done by file inspection; UMP package will resolve automatically when developer opens project in Xcode

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Removed unconditional AdMob initialization before consent**
- **Found during:** Task 2 (ConsentManager implementation)
- **Issue:** TradeSimApp.swift had `Task { await MobileAds.shared.start() }` in `init()` with a TODO comment. This is the exact anti-pattern ConsentManager is meant to fix — calling AdMob start() before consent violates GDPR/CCPA.
- **Fix:** Removed unconditional MobileAds.shared.start() call. ConsentManager now owns AdMob initialization gated on canRequestAds. Added consentManager as @State and injected via .environment().
- **Files modified:** TradeSim/App/TradeSimApp.swift
- **Verification:** No MobileAds.start() call in TradeSimApp; GADMobileAds.sharedInstance().start() only called from ConsentManager after canRequestAds check
- **Committed in:** 2387d29 (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (Rule 1 - Bug fix: consent-ungated AdMob init)
**Impact on plan:** Required for GDPR/CCPA correctness. The plan's must_haves explicitly state "gates GADMobileAds init" but the existing code violated this. Auto-fix aligned code with plan intent.

## Issues Encountered

- Xcode is not installed on the build machine (only Command Line Tools at /Library/Developer/CommandLineTools). Could not run `xcodebuild -resolvePackageDependencies` or verify build. UMP package reference is correctly added to project.pbxproj and will resolve automatically when the developer opens the project in Xcode — same approach used successfully for GoogleMobileAds in Phase 4.

## User Setup Required

None — no new external service configuration required. UMP SDK will resolve automatically in Xcode. AdMob console IDFA message configuration (for ATT prompt) was already noted as a Phase 4 prerequisite.

## Next Phase Readiness

- Phase 09-02 (if planned): SettingsView "Manage Ad Preferences" button can call `consentManager.presentPrivacyOptionsForm(from:)` using the injected environment object
- Phase 10: Launch polish — ConsentManager.canShowAds can gate ad-serving features to prevent ad calls before consent
- EarnCoinsView Phase 4: Can check `consentManager.canShowAds` before calling AdService to prevent pre-consent ad loads

---
*Phase: 09-compliance-app-store*
*Completed: 2026-03-14*
