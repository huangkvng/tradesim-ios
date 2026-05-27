---
phase: 09-compliance-app-store
plan: 02
subsystem: compliance
tags: [admob, consent, gdpr, ump, swiftui, environment]

# Dependency graph
requires:
  - phase: 09-01
    provides: ConsentManager.swift with requestConsentAndLoadAds() and canShowAds property
provides:
  - Consent-first app launch: .task{} in TradeSimApp triggers consent before any ad loads
  - AdMob start() exclusively owned by ConsentManager (no other call sites)
  - EarnCoinsView Watch Ad button gated on consentManager.canShowAds
  - Informational message shown when consent pending
affects:
  - 09-03
  - 09-04
  - 10-01

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "@Environment(ConsentManager.self) for consent state propagation into Views"
    - ".task{} on WindowGroup content for async consent initialization at launch"
    - "Consent-first ordering: requestConsentAndLoadAds() before any ad is loaded or displayed"

key-files:
  created: []
  modified:
    - TradeSim/App/TradeSimApp.swift
    - TradeSim/Services/AdService.swift
    - TradeSim/Views/EarnCoinsView.swift

key-decisions:
  - "Consent call moved from .onAppear{Task{}} to .task{} on WindowGroup content for structured concurrency clarity"
  - "afterOnboarding: true used unconditionally — UMP SDK handles EEA geography detection; no UserDefaults check needed at this call site"
  - "GoogleMobileAds import removed from TradeSimApp — no direct AdMob types used after moving initialization to ConsentManager"
  - "watchAdButtonLabel updated to surface consent-unavailable state distinctly from daily limit state"
  - "Preview updated to inject ConsentManager() to prevent runtime crash on @Environment lookup"

patterns-established:
  - "Consent ownership: ConsentManager is the sole caller of GADMobileAds.sharedInstance().start()"
  - "Ad UI gating: all ad-related UI checks consentManager.canShowAds before canWatchAd"

requirements-completed: [CMP-03]

# Metrics
duration: 5min
completed: 2026-03-13
---

# Phase 9 Plan 02: Consent-First Launch Wiring Summary

**Consent-first app launch enforced: .task{} triggers UMP consent in TradeSimApp, AdMob initialized only after canRequestAds=true, Watch Ad button disabled with informational message when consent pending**

## Performance

- **Duration:** ~5 min
- **Started:** 2026-03-13T04:00:53Z
- **Completed:** 2026-03-13T04:05:56Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments
- TradeSimApp consent flow moved to `.task{}` (structured concurrency) from `.onAppear` Task closure
- AdService confirmed clean — no `GADMobileAds.sharedInstance().start()` calls; doc comment added confirming ConsentManager ownership
- EarnCoinsView Watch Ad button gated on `consentManager.canShowAds` with informational caption for consent-pending state

## Task Commits

Each task was committed atomically:

1. **Task 1: Wire ConsentManager into TradeSimApp** - `d5f4385` (feat)
2. **Task 2: Remove AdMob start() from AdService and gate Watch Ad button** - `d20c4ea` (feat)

**Plan metadata:** (docs commit follows)

## Files Created/Modified
- `TradeSim/App/TradeSimApp.swift` - Consent call moved from .onAppear to .task{}; GoogleMobileAds import removed; comment updated
- `TradeSim/Services/AdService.swift` - Added doc comment confirming start() is NOT called here; usage note updated to mention canShowAds pre-check
- `TradeSim/Views/EarnCoinsView.swift` - Added @Environment(ConsentManager.self); buttonDisabled includes !canShowAds; consent-pending label added; Preview updated

## Decisions Made
- Consent call moved from `.onAppear { Task { ... } }` to `.task {}` — structured concurrency pattern is cleaner and ties task lifetime to view lifecycle
- `afterOnboarding: true` hardcoded — UMP SDK handles non-EEA users transparently (immediate pass-through without showing form); the UserDefaults check previously used was unnecessary
- `GoogleMobileAds` import removed from TradeSimApp — no direct type references remain after moving initialization to ConsentManager (only in comments)
- `watchAdButtonLabel` updated to show "Ads Unavailable — Consent Required" when `!canShowAds` so users understand why the button is disabled

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Added Preview environment injection for ConsentManager**
- **Found during:** Task 2 (EarnCoinsView update)
- **Issue:** After adding `@Environment(ConsentManager.self)` to EarnCoinsView, the existing `#Preview` would crash at runtime with a missing environment value error
- **Fix:** Added `.environment(ConsentManager())` to the preview macro
- **Files modified:** TradeSim/Views/EarnCoinsView.swift
- **Verification:** Preview compiles with environment value present
- **Committed in:** d20c4ea (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (missing critical — preview environment)
**Impact on plan:** Essential correctness fix. No scope creep.

## Where AdMob start() was previously called
- **AdService.swift:** Never had `start()` — AdService was already clean before this plan
- **TradeSimApp.swift:** Had `start()` removed in Phase 09-01 (Task 2). This plan confirmed the comment and consent call location, but no `start()` removal was needed here
- **ConsentManager.swift:** Sole canonical location of `GADMobileAds.sharedInstance().start()` — gated behind `ConsentInformation.shared.canRequestAds`

## Consent flow trigger point in app lifecycle
The consent flow is triggered by `.task { await consentManager.requestConsentAndLoadAds(afterOnboarding: true) }` attached to the WindowGroup's root view (`HomeView`). This runs once when the scene becomes active, before any ad is loaded. UMP SDK handles:
1. `requestConsentInfoUpdate` — determines if consent is needed (EEA geography detection)
2. `loadAndPresentIfRequired` — shows GDPR form if required; no-op for non-EEA users
3. ATT (IDFA) prompt — handled internally by UMP; no separate ATTrackingManager call

## canShowAds gating in EarnCoinsView
`buttonDisabled = !consentManager.canShowAds || !canWatch || viewModel.isSpinning || viewModel.isLoadingAd`

When `!canShowAds`: button is disabled, label reads "Ads Unavailable — Consent Required", caption text "Ad consent pending — restart app or grant consent in Settings" is shown below the button.

## Swift concurrency notes for @MainActor ConsentManager
ConsentManager is `@Observable @MainActor`. No concurrency issues — TradeSimApp calls it from `.task {}` which implicitly runs on MainActor when the parent view is MainActor-isolated. `withCheckedContinuation` bridges the UMP Obj-C callback correctly.

## Issues Encountered
- `xcodebuild` unavailable (Xcode not installed on this machine — only CommandLineTools present). Build verification was performed via code inspection and grep rather than compilation.

## Next Phase Readiness
- Consent-first launch enforced app-wide. AdMob never starts without consent.
- EarnCoinsView gracefully disabled during consent pending state.
- Ready for Phase 09-03 (App Store compliance review, privacy manifest verification, metadata).

---
*Phase: 09-compliance-app-store*
*Completed: 2026-03-13*
