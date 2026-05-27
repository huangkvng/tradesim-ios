---
phase: 01-project-setup-architecture
plan: 01
subsystem: infra
tags: [swift, swiftdata, swiftui, ios, xcode, modelcontainer, userdefaults]

# Dependency graph
requires: []
provides:
  - SwiftData @Model classes: User, Holding, Transaction, SpinRecord
  - Plain struct MarketPrice (transient, never persisted)
  - AssetType enum (String+Codable, 5 cases: crypto/gold/stock/forex/futures)
  - TradeSimApp @main entry point with ModelContainer wiring
  - AppConstants namespace (startingCoinBalance, guestIDUserDefaultsKey, disclaimerText, maxDailyAds)
  - GuestUserService: stable UUID via UserDefaults (ONB-04)
  - Xcode project with iOS 17.0 deployment target, bundle ID com.tradesim.app
affects: [02-core-data-portfolio-engine, 03-market-data-integration, 04-monetization-loop, 05-onboarding-tutorial, 06-portfolio-ux, 07-leaderboard-system, 08-trading-experience]

# Tech tracking
tech-stack:
  added: [SwiftUI, SwiftData, Foundation, URLSession (future phases)]
  patterns: [MVVM, caseless enum namespace for constants, static-method service structs, UserDefaults for guest identity]

key-files:
  created:
    - TradeSim/App/TradeSimApp.swift
    - TradeSim/App/AppConstants.swift
    - TradeSim/Models/AssetType.swift
    - TradeSim/Models/User.swift
    - TradeSim/Models/Holding.swift
    - TradeSim/Models/Transaction.swift
    - TradeSim/Models/SpinRecord.swift
    - TradeSim/Models/MarketPrice.swift
    - TradeSim/Services/GuestUserService.swift
    - TradeSim/Views/HomeView.swift
    - TradeSim.xcodeproj/project.pbxproj
  modified: []

key-decisions:
  - "Transaction.type stored as String not enum — avoids SwiftData schema migration when new transaction types added"
  - "MarketPrice is a plain struct (no @Model) — transient price data, never persisted, lives in memory only"
  - "AssetType is String+Codable — stable across schema migrations when new asset classes added"
  - "GuestUserService uses static methods on struct — no instance state needed, simpler than class singleton"
  - "ModelContainer built with fatalError on failure — acceptable for Phase 1, Phase 2 adds graceful handling"
  - "User relationships (to Holding/Transaction) deferred to Phase 2 — avoids forward-reference issues in schema"

patterns-established:
  - "Caseless enum as namespace: enum AppConstants { static let ... } — no instances, import-free constants"
  - "@Model classes use final class — required for SwiftData observation"
  - "Services are structs with static methods when no instance state is required"
  - "No @StateObject/@Published/@ObservableObject anywhere — Phase 1 uses @State; ViewModels added in Plan 02 with @Observable"

requirements-completed: [ONB-04]

# Metrics
duration: 3min
completed: 2026-03-08
---

# Phase 1 Plan 01: Project Setup & Architecture Summary

**SwiftData ModelContainer with 4 @Model classes (User/Holding/Transaction/SpinRecord), AssetType enum, AppConstants namespace, and UserDefaults-backed GuestUserService establishing guest-mode UUID identity for iOS 17.0 target**

## Performance

- **Duration:** 3 min
- **Started:** 2026-03-08T04:11:56Z
- **Completed:** 2026-03-08T04:15:23Z
- **Tasks:** 3
- **Files modified:** 10 (9 Swift files + 1 Xcode project file)

## Accomplishments

- Created complete Xcode project at `/Users/huangkang/TradeSim/` with iOS 17.0 deployment target, bundle ID `com.tradesim.app`, no third-party dependencies
- Defined all 4 @Model classes (User, Holding, Transaction, SpinRecord) and 1 struct (MarketPrice) with correct field types following SwiftData pitfall guidance from research phase
- Implemented GuestUserService fulfilling ONB-04: UUID generated once at first launch, persisted in UserDefaults, returned identically on all subsequent launches

## Task Commits

Each task was committed atomically:

1. **Task 1: Create Xcode project structure and app entry point** - `98b9551` (feat)
2. **Task 2: Define all data models and AssetType enum** - `b948fca` (feat)
3. **Task 3: Implement GuestUserService for ONB-04 guest mode** - `5132210` (feat)
4. **Project infrastructure (xcodeproj, assets, Info.plist)** - `48a17fd` (chore)

## Files Created/Modified

- `TradeSim/App/TradeSimApp.swift` - @main entry, ModelContainer with Schema([User, Holding, Transaction, SpinRecord]), GuestUserService.getOrCreateGuestID() called in .onAppear
- `TradeSim/App/AppConstants.swift` - caseless enum namespace: startingCoinBalance (1000.0), guestIDUserDefaultsKey, disclaimerText, maxDailyAds (10)
- `TradeSim/Models/AssetType.swift` - String+Codable enum with 5 cases + displayName computed property
- `TradeSim/Models/User.swift` - @Model final class: guestID, coinBalance (default 1000.0), createdAt
- `TradeSim/Models/Holding.swift` - @Model final class: id (UUID), assetSymbol, assetType, quantity, purchasePrice, purchaseDate
- `TradeSim/Models/Transaction.swift` - @Model final class: id, type (String), assetSymbol, assetType, quantity, pricePerUnit, executedAt, pnl
- `TradeSim/Models/SpinRecord.swift` - @Model final class: id, date, coinsAwarded, source (String)
- `TradeSim/Models/MarketPrice.swift` - plain struct (NOT @Model): symbol, currentPrice, dayChangePercent, timestamp; Identifiable via symbol
- `TradeSim/Services/GuestUserService.swift` - static methods: getOrCreateGuestID(), currentGuestID(), clearGuestID()
- `TradeSim/Views/HomeView.swift` - placeholder view with disclaimerText; full implementation in Plan 02
- `TradeSim.xcodeproj/project.pbxproj` - all 9 Swift sources registered, iOS 17.0 target, com.tradesim.app bundle

## Decisions Made

- **Transaction.type as String:** Using `"buy"/"sell"` string literals instead of an enum avoids SwiftData schema migration friction when adding new transaction types (e.g., "dividend", "split") in future phases.
- **MarketPrice as struct:** Price data is transient — fetched from API and displayed but never stored to disk. Making it a plain struct (not @Model) keeps the storage schema clean and avoids accidental persistence of stale prices.
- **User relationships deferred:** Relationships between User and Holding/Transaction will be added in Phase 2 with explicit ownerID fields. This avoids forward-declaration complexity in Phase 1 and keeps the schema minimal.
- **GuestUserService as static struct:** No instance state needed; static methods on a struct are the simplest correct pattern. No singleton, no dependency injection required for UserDefaults access.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Added placeholder HomeView.swift**
- **Found during:** Task 1 (TradeSimApp.swift references HomeView)
- **Issue:** TradeSimApp.swift's WindowGroup body references `HomeView()` which must exist for the project to compile. Plan doesn't create HomeView until Plan 02.
- **Fix:** Created `TradeSim/Views/HomeView.swift` with a minimal placeholder displaying the app name and disclaimer text. Full HomeView (with ViewModel wiring) will be implemented in Plan 02 as specified.
- **Files modified:** TradeSim/Views/HomeView.swift
- **Verification:** File exists with correct SwiftUI View conformance; no @StateObject, @ObservableObject, or NavigationView used
- **Committed in:** 48a17fd (infrastructure commit)

---

**Total deviations:** 1 auto-fixed (Rule 2 — missing critical for compilation)
**Impact on plan:** Minimal — placeholder HomeView matches Plan 02's stated starting point. No scope creep, no architectural changes.

## Issues Encountered

- Xcode is not installed on this machine, so `xcodebuild` compilation could not be verified locally. The project.pbxproj was constructed manually with correct Xcode 15.3 format. Build verification must be confirmed when Xcode is available (Plan 03 human checkpoint covers this).
- No `xcodegen` available, so the Xcode project file was written directly. The format matches Xcode 15.3 / objectVersion 60.

## User Setup Required

None — no external service configuration required for this plan. API keys and AdMob setup are handled in later phases.

## Next Phase Readiness

- All SwiftData model shapes are defined and registered in ModelContainer — Phase 2 can add relationships and trading logic immediately
- AppConstants provides the single source of truth for starting balance (1000.0) — TradingService in Phase 2 uses this
- GuestUserService is functional — Phase 5 Onboarding tutorial builds directly on top of it
- No ObservableObject/StateObject/Published/NavigationView anywhere — MVVM pattern clean for Phase 1 Plan 02 HomeViewModel

---
*Phase: 01-project-setup-architecture*
*Completed: 2026-03-08*
