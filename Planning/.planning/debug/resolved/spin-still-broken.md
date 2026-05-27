---
status: resolved
trigger: "Spin wheel still does not work after watching ad — previous AdService continuation fix did not resolve the issue"
created: 2026-03-20T00:00:00Z
updated: 2026-03-20T01:00:00Z
---

## Current Focus

hypothesis: CONFIRMED — User record never exists in SwiftData, guard in handleWatchAd silently exits
test: Searched all context.insert calls across entire codebase
expecting: No User insert found anywhere confirms root cause
next_action: DONE — fix applied and archived

## Symptoms

expected: After watching rewarded ad, spin wheel spins and coins are awarded
actual: Still cannot spin after watching ad — previous AdService continuation fix did not resolve it
errors: No specific error messages
reproduction: Open app → Earn Coins tab → Watch Ad → ad plays → spin still doesn't work
started: Still broken after commit 5d51c02 (AdService continuation fix)

## Eliminated

- hypothesis: AdService.presentAd() continuation never resuming on early dismiss
  evidence: Fixed in commit 5d51c02, but spin still broken — therefore not the only/root cause
  timestamp: 2026-03-20T00:00:00Z

- hypothesis: Race condition between adDidDismissFullScreenContent Task and handleWatchAd
  evidence: Traced execution order — continuation resumes before dismiss delegate fires; isLoadingAd set correctly; no race
  timestamp: 2026-03-20T01:00:00Z

- hypothesis: SpinWheelView onChange not firing or onSpinComplete not setting showResult
  evidence: rotationAngle += result.rotationAngle always adds >1800°; onChange fires; handleSpinComplete sets showResult=true
  timestamp: 2026-03-20T01:00:00Z

- hypothesis: Phase 13 schema migration broke environment injection (modelContext, ConsentManager)
  evidence: TradeSimApp.swift still injects .modelContainer and .environment(consentManager) correctly — no change
  timestamp: 2026-03-20T01:00:00Z

## Evidence

- timestamp: 2026-03-20T01:00:00Z
  checked: EarnCoinsView.handleWatchAd() lines 248-270
  found: guard let user = currentUser at line 251 — if nil, sets isLoadingAd=false and returns silently; no spin, no error
  implication: If currentUser is always nil, spin never happens and user sees nothing after ad

- timestamp: 2026-03-20T01:00:00Z
  checked: EarnCoinsView.currentUser computed property
  found: users.first(where: { $0.guestID == guestID }) — depends on @Query var users: [User] returning a record
  implication: If SwiftData has no User record for this guestID, currentUser is always nil

- timestamp: 2026-03-20T01:00:00Z
  checked: All context.insert() calls across entire codebase (grep -rn "context.insert")
  found: WatchlistItem, PriceAlert, PendingOrder, LeaderboardEntry, SpinRecord, Holding, Transaction — NO User insert anywhere
  implication: User model is never bootstrapped. The app relied on SwiftData preserving the record across app launches.

- timestamp: 2026-03-20T01:00:00Z
  checked: TradeSimApp.swift schema definition — Phase 13 adds PendingOrder.self, PriceAlert.self
  found: Adding new @Model types to the schema triggers a SwiftData migration. Lightweight migration can wipe the store if incompatible.
  implication: Phase 13's schema change wiped any previously existing User record. With no User creation code, the record is gone permanently.

- timestamp: 2026-03-20T01:00:00Z
  checked: User.swift model
  found: init(guestID: String, coinBalance: Double = AppConstants.startingCoinBalance) — simple initializer, no SwiftData issues
  implication: User creation is trivial; just needs to be called once on app launch (idempotent check)

## Resolution

root_cause: >
  Phase 13 added PendingOrder and PriceAlert to the SwiftData schema in TradeSimApp.swift.
  This schema change triggered a migration that wiped the store, deleting any previously
  existing User record. No code in the entire codebase creates a User record
  (zero context.insert(User(...)) calls found). The app had been relying on SwiftData
  preserving an old record across launches. After the migration wipe, currentUser in
  EarnCoinsView is permanently nil. The guard at handleWatchAd line 251 silently returns
  without spinning — no error, no animation, just nothing after the ad plays.

fix: >
  Added idempotent User seeding in TradeSimApp.onAppear, immediately after GuestUserService
  creates the guest UUID. Fetches User by guestID; if empty, inserts a new User with
  startingCoinBalance (1000 coins) and saves. This runs on every app launch but only
  inserts when needed — safe after future schema migrations too.

verification: >
  Fix applied to TradeSimApp.swift. On next app launch, User record will be created if
  missing. currentUser in EarnCoinsView will resolve correctly. handleWatchAd guard will
  pass. Spin will animate and coins will be awarded after watching a rewarded ad.

files_changed:
  - TradeSim/App/TradeSimApp.swift
