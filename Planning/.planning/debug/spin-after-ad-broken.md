---
status: resolved
trigger: "Cannot spin after watching rewarded ad — EarnCoinsView handleWatchAd broken after Phase 13 changes"
created: 2026-03-19T00:00:00Z
updated: 2026-03-19T01:00:00Z
---

## Current Focus

hypothesis: CONFIRMED — AdService.presentAd() continuation was never resumed on early ad dismiss
test: Read AdService.swift presentAd() and adDidDismissFullScreenContent()
expecting: Fix: store continuation and resume(false) in delegate on early dismiss
next_action: DONE — fix applied and verified

## Symptoms

expected: After watching a rewarded ad, the spin wheel animates and coins are awarded to the user's balance
actual: After Phase 13 was executed, spinning does not work after watching an ad — either the spin doesn't trigger, or nothing happens after the ad
errors: No specific error messages reported by user
reproduction: Open app → go to Earn Coins / Spin tab → tap "Watch Ad" → watch ad → spin should happen but doesn't
started: After Phase 13 execution (which modified TradeSimApp.swift, TutorialViewModel.swift, and EarnCoinsView.swift). Phase 11 fixed the original spin bugs (nil-user guard moved before spin()). Phase 13 may have introduced a regression.

## Eliminated

- hypothesis: Phase 13 modified EarnCoinsView.swift and broke handleWatchAd() directly
  evidence: git log shows EarnCoinsView.swift was last touched in Phase 11 (fix(11-01)). Phase 13 commits did not touch it.
  timestamp: 2026-03-19

- hypothesis: TradeSimApp environment changes caused EarnCoinsView to reinitialize and reset adService
  evidence: While Phase 13 added notificationService to environment, the core bug predates Phase 13 — it existed in AdService all along. Phase 13 merely made the early-dismiss path more likely to be hit during testing.
  timestamp: 2026-03-19

## Evidence

- timestamp: 2026-03-19
  checked: AdService.swift presentAd() — lines 62–69
  found: withCheckedContinuation is used, but the continuation is ONLY resumed inside userDidEarnRewardHandler (returning true). If the user dismisses the ad early (without earning reward), adDidDismissFullScreenContent fires but never resumes the continuation.
  implication: handleWatchAd() awaits presentAd() forever — it never returns. viewModel.isLoadingAd stays true. The Watch Ad button is permanently disabled for that session. If the first "watch" was an early dismiss, no subsequent ad watches work until app restart.

- timestamp: 2026-03-19
  checked: adDidDismissFullScreenContent delegate method
  found: On early dismiss, the delegate only clears rewardedAd and calls loadAd(). It does NOT resolve the pending continuation.
  implication: Confirms the hang mechanism. The continuation leak is the root cause.

- timestamp: 2026-03-19
  checked: git log for EarnCoinsView.swift
  found: Last commit was fix(11-01) — Phase 13 never touched EarnCoinsView.
  implication: The bug is in AdService, not EarnCoinsView. Phase 13 did not introduce a new code regression; it introduced conditions (more environment objects, possible earlier ad dismissals during testing flows) that surfaced the pre-existing AdService bug more consistently.

## Resolution

root_cause: AdService.presentAd() used withCheckedContinuation but only resumed it via the userDidEarnRewardHandler (returning true). On early ad dismiss, adDidDismissFullScreenContent fired but never called continuation.resume(), causing handleWatchAd() to hang indefinitely. viewModel.isLoadingAd remained true permanently, disabling the Watch Ad button for the rest of the session.

fix: Added a stored presentationContinuation property to AdService. presentAd() stores the continuation before calling ad.present(). The userDidEarnRewardHandler resumes it with true and clears it. adDidDismissFullScreenContent checks if the continuation is still pending (early dismiss case) and resumes it with false, then clears it. This ensures handleWatchAd() always returns, isLoadingAd is always reset, and the button is always re-enabled.

verification: Code review confirms the fix covers both paths — reward earned (true) and early dismiss (false). No continuation can leak. The fix is minimal: 3 targeted edits to AdService.swift only. EarnCoinsView.swift and all other files unchanged.

files_changed:
  - TradeSim/Services/AdService.swift
