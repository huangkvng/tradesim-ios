---
phase: 10-polish-launch-prep
plan: "03"
subsystem: app-store-assets
tags: [app-store, icon, screenshots, metadata, compliance, cmp-03]
dependency_graph:
  requires: []
  provides: [app-store-submission-assets]
  affects: []
tech_stack:
  added: []
  patterns: [xcrun-simctl-screenshot, single-image-appiconset]
key_files:
  created:
    - TradeSim/Assets.xcassets/AppIcon.appiconset/README.md
    - TradeSim/Scripts/take_screenshots.sh
    - .planning/phases/10-polish-launch-prep/APP_STORE_METADATA.md
  modified:
    - TradeSim/Assets.xcassets/AppIcon.appiconset/Contents.json
decisions:
  - "Primary category: Games > Simulation preferred over Finance to avoid stricter gambling review"
  - "AppIcon Contents.json already had modern single-image format; only added filename field AppIcon-1024.png"
metrics:
  duration: ~5min
  completed: 2026-03-14
  tasks_completed: 2
  files_modified: 4
---

# Phase 10 Plan 03: App Store Assets and Metadata Summary

App Store submission assets ready: AppIcon slot configured for single-image workflow, interactive screenshot capture script targeting iPhone 16 Pro Max (6.9"), and complete metadata document with all fields validated against App Store character limits including CMP-03 odds disclosure and entertainment-only compliance language.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | Configure AppIcon asset catalog and screenshot capture script | 5002268 | Contents.json, README.md, Scripts/take_screenshots.sh |
| 2 | Author complete App Store metadata document | 6c56cf4 | APP_STORE_METADATA.md |

## Key Metadata Field Summary

### App Name
```
TradeSim - Virtual Trading
```
**Character count**: 26 / 30 ✓

### Subtitle
```
Paper Trade Stocks & Crypto
```
**Character count**: 27 / 30 ✓

### Keywords
```
stock,trading,crypto,simulator,investing,game,portfolio,leaderboard,paper trading,virtual
```
**Character count**: 89 / 100 ✓

### Promotional Text
```
Trade stocks, crypto, gold, forex and futures with virtual coins — no real money, no risk. Watch ads to earn spins. Check today's leaderboard rank!
```
**Character count**: 151 / 170 ✓

### Description
**Character count**: 1,492 / 4,000 ✓

**First 252 characters (shown before "Read More")**:
> "Trade real stocks, crypto, gold, forex, and futures at live market prices — using virtual coins only. No real money, no risk. Start with 1,000 virtual coins, earn more by watching rewarded ads or spinning the daily reward wheel."

### Age Rating
12+ — Frequent/Intense Simulated Gambling (spin wheel with probability tiers)

### Primary Category Decision
Games > Simulation selected over Finance > Financial to avoid stricter App Store review scrutiny for gambling mechanics. Finance category risks rejection or reclassification. Entertainment-only framing aligns better with simulation category.

## Odds Disclosure (CMP-03)

Spin wheel probability tiers included in description per compliance requirement:
- 40% = 100 coins
- 35% = 250 coins
- 20% = 500 coins
- 4% = 1,000 coins
- 1% = 5,000 coins (jackpot)

## Screenshot Script

- Location: `/TradeSim/Scripts/take_screenshots.sh`
- Target device: iPhone 16 Pro Max (6.9")
- Expected dimensions: 1320 x 2868 px portrait
- Screens captured: 7 (home, portfolio, markets, trading, leaderboard, spin wheel, tutorial)
- Usage: `chmod +x Scripts/take_screenshots.sh && ./Scripts/take_screenshots.sh` from TradeSim repo root

## Icon Asset Catalog

- Location: `TradeSim/Assets.xcassets/AppIcon.appiconset/`
- Format: Xcode 14+ single-image universal slot
- Expected file: `AppIcon-1024.png` (1024x1024 px, no transparency, no rounded corners)
- README.md placed alongside catalog documenting requirements

## Deviations from Plan

### Auto-fixed Issues

None — plan executed exactly as written.

**Note**: The AppIcon Contents.json already had the correct modern single-image universal format from Xcode project creation. Only the `filename` field (`AppIcon-1024.png`) was missing and was added per the plan specification.

## Self-Check: PASSED

- `/Users/huangkang/TradeSim/TradeSim/Assets.xcassets/AppIcon.appiconset/Contents.json` — FOUND
- `/Users/huangkang/TradeSim/TradeSim/Assets.xcassets/AppIcon.appiconset/README.md` — FOUND
- `/Users/huangkang/TradeSim/Scripts/take_screenshots.sh` — FOUND (executable)
- `/Users/huangkang/.planning/phases/10-polish-launch-prep/APP_STORE_METADATA.md` — FOUND
- Commit 5002268 — FOUND
- Commit 6c56cf4 — FOUND
