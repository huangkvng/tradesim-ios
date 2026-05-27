---
phase: 07-leaderboard-system
plan: "01"
subsystem: leaderboard-data
tags: [swiftdata, models, seeding, leaderboard]
dependency_graph:
  requires: [WatchlistItem pattern from Phase 6, TradeSimApp ModelContainer]
  provides: [LeaderboardEntry @Model, HallOfFameEntry @Model, LeaderboardSeeder, seeded player pool]
  affects: [TradeSimApp.swift schema, downstream leaderboard views in 07-02+]
tech_stack:
  added: [SwiftData @Model (LeaderboardEntry, HallOfFameEntry), UserDefaults idempotency guard]
  patterns: [computed-division (not stored), guaranteed-tier seeding distribution, idempotent first-launch seeding]
key_files:
  created:
    - TradeSim/TradeSim/Models/LeaderboardEntry.swift
    - TradeSim/TradeSim/Models/HallOfFameEntry.swift
    - TradeSim/TradeSim/Services/LeaderboardSeeder.swift
  modified:
    - TradeSim/TradeSim/App/TradeSimApp.swift
decisions:
  - "Division tier computed (not stored) from tradeCount to prevent stale data"
  - "LeaderboardSeeder guarded by 'leaderboard_seeded' UserDefaults flag for idempotency"
  - "Guaranteed tier distribution (67/67/66) ensures all filter options populated from day one"
  - "simulatedNames array has 215 entries but loop uses only 200 — extra entries are unreachable dead data"
metrics:
  duration: "~16 min"
  completed: 2026-03-13
  tasks_completed: 2
  files_created: 3
  files_modified: 1
---

# Phase 7 Plan 01: Leaderboard Data Models and Seeding Summary

SwiftData @Model types for leaderboard persistence (LeaderboardEntry, HallOfFameEntry) with Division enum and LeaderboardSeeder that seeds 201 entries (200 simulated + 1 real user) on first launch with guaranteed tier distribution.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | LeaderboardEntry and HallOfFameEntry SwiftData models | e244cdf | LeaderboardEntry.swift, HallOfFameEntry.swift |
| 2 | LeaderboardSeeder service and TradeSimApp schema update | d597d2c | LeaderboardSeeder.swift, TradeSimApp.swift |

## What Was Built

### LeaderboardEntry.swift

SwiftData `@Model` class representing one leaderboard row. Key properties: `playerName`, `portfolioValue`, `tradeCount`, `isRealUser`, `lastUpdated`. The `division` property is a computed var (not stored) returning `.rookie` for `tradeCount < 10`, `.pro` for 10-50, `.expert` for 50+. The `isRealUser` flag distinguishes exactly one device-local real player from the 200 simulated competitors.

### HallOfFameEntry.swift

SwiftData `@Model` class for permanent monthly snapshots. Properties: `playerName`, `portfolioValue`, `tradeCount`, `rank` (1-10), `month` (e.g., "2026-03"), `capturedAt`. These records are never deleted — they accumulate as the all-time Hall of Fame.

### Division enum

`CaseIterable, Codable` enum with `.rookie`, `.pro`, `.expert` cases and `tradeRange` computed var ("< 10 trades", "10-50 trades", "50+ trades") for display.

### LeaderboardSeeder.swift

Idempotent seeding service. `seedIfNeeded(guestID:)` checks the `"leaderboard_seeded"` UserDefaults bool before proceeding. On first call it generates 200 entries with:
- Portfolio value distribution: 60 low (800-9,999), 100 mid (10K-50K), 40 high (50K-150K), shuffled
- Trade count distribution: 67 Rookie (0-9), 67 Pro (10-50), 66 Expert (51-120), shuffled

Then inserts 1 real user entry (playerName="You", portfolioValue=10,000, tradeCount=0, isRealUser=true). Calls `context.save()` and sets the UserDefaults flag.

### TradeSimApp.swift

`Schema([...])` in `sharedModelContainer` expanded with `LeaderboardEntry.self` and `HallOfFameEntry.self`. `seedIfNeeded` called in `WindowGroup.onAppear` immediately after `GuestUserService.getOrCreateGuestID()`.

## Decisions Made

1. **Division computed, not stored**: Avoids stale data if tradeCount is updated — always reflects current state.
2. **Idempotency via UserDefaults**: Simple boolean flag; no @Query needed at app launch; safe to call repeatedly.
3. **Guaranteed tier distribution**: Pre-computing tier-bucketed arrays before shuffling ensures all three tiers are always populated, preventing empty-state bugs in tier-filter UI (07-02+).
4. **201 total entries**: 200 simulated + 1 real user. UI typically shows top 100 by portfolioValue, so real user starts near the bottom and can climb.
5. **simulatedNames has 215 entries**: The loop uses `for i in 0..<200` so only the first 200 are accessed. Extra 15 entries are unreachable dead data — no impact on correctness or behavior.

## Deviations from Plan

None — plan executed exactly as written.

## Success Criteria Verification

- [x] LeaderboardEntry.swift: @Model with playerName, portfolioValue, tradeCount, isRealUser, lastUpdated, computed division (no stored division field)
- [x] HallOfFameEntry.swift: @Model with playerName, portfolioValue, tradeCount, rank, month, capturedAt
- [x] Division enum: CaseIterable with .rookie/.pro/.expert and tradeRange computed var
- [x] LeaderboardSeeder.seedIfNeeded: idempotent (UserDefaults guard), inserts 200 simulated + 1 real user entry, guaranteed tier distribution
- [x] TradeSimApp.swift: Schema includes both new @Model types; seedIfNeeded called at app launch

## Self-Check: PASSED

Files exist:
- FOUND: /Users/huangkang/TradeSim/TradeSim/Models/LeaderboardEntry.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Models/HallOfFameEntry.swift
- FOUND: /Users/huangkang/TradeSim/TradeSim/Services/LeaderboardSeeder.swift

Commits exist:
- FOUND: e244cdf — feat(07-01): add LeaderboardEntry and HallOfFameEntry SwiftData models
- FOUND: d597d2c — feat(07-01): add LeaderboardSeeder service and update TradeSimApp schema
