---
phase: 02-core-data-portfolio-engine
plan: "01"
subsystem: database
tags: [swiftdata, modelcontext, trading-engine, swift, ios]

# Dependency graph
requires:
  - phase: 01-project-setup-architecture
    provides: Holding, Transaction, User @Model classes; AssetType enum; SwiftData container setup

provides:
  - Holding @Model with ownerID: String for guest user filtering
  - Transaction @Model with ownerID: String for guest user filtering
  - TradingService class with buy/sell/totalPortfolioValue logic
  - TradingError enum (4 cases) for descriptive error handling
  - TradingService.mockPrices static dict for Phase 2 price data

affects:
  - 02-02-portfolio-viewmodel
  - 02-03-transaction-history
  - 03-market-data
  - 08-trading-experience

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Service layer pattern: TradingService takes ModelContext via init injection; not @Observable"
    - "FetchDescriptor + #Predicate for ownerID-scoped queries on SwiftData models"
    - "Weighted-average buy price: newAvg = (oldQty * oldPrice + newQty * newPrice) / (oldQty + newQty)"
    - "ownerID: String = '' default value enables automatic SwiftData lightweight migration (no VersionedSchema needed)"

key-files:
  created:
    - TradeSim/Services/TradingService.swift
  modified:
    - TradeSim/Models/Holding.swift
    - TradeSim/Models/Transaction.swift
    - TradeSim.xcodeproj/project.pbxproj

key-decisions:
  - "ownerID added with default empty string to allow SwiftData automatic lightweight migration — no VersionedSchema required"
  - "TradingService is a plain class (not @Observable) — it is a service layer, not a ViewModel; @Observable would be incorrect here"
  - "Double rounded(to:) private extension added in TradingService.swift for coin balance precision — avoids floating-point display drift"
  - "sell() captures holding.assetType before context.delete(holding) to avoid use-after-free on deleted model"

patterns-established:
  - "Service injection: TradingService(context: modelContext) called from View environment"
  - "Error throwing: all TradingService mutations throw TradingError with descriptive associated values"
  - "Full sell = context.delete(holding); partial sell = holding.quantity -= quantity"
  - "Every mutation ends with try context.save() before returning"

requirements-completed: [TRD-01, TRD-02, TRD-05]

# Metrics
duration: 2min
completed: 2026-03-08
---

# Phase 2 Plan 01: Core Data & Portfolio Engine — Schema + TradingService Summary

**SwiftData schema evolved with ownerID on Holding/Transaction; TradingService implemented with weighted-average buy, P&L-tracked sell, and 4-case TradingError enum**

## Performance

- **Duration:** 2 min
- **Started:** 2026-03-08T04:59:33Z
- **Completed:** 2026-03-08T05:01:41Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- Added `ownerID: String = ""` to both Holding and Transaction @Model classes; automatic SwiftData lightweight migration — no schema versioning required
- Created TradingService with `buy()` (weighted-average pricing, balance validation, atomic persist), `sell()` (P&L calculation, delete-on-zero-qty, atomic persist), and `totalPortfolioValue()`
- TradingError enum with 4 descriptive cases covering all failure modes
- mockPrices static dict (BTC/ETH/AAPL/XAUUSD/EURUSD) as Phase 3 API placeholder
- Registered TradingService.swift in Xcode project.pbxproj Services group and Sources build phase

## Task Commits

Each task was committed atomically:

1. **Task 1: Evolve Holding and Transaction models with ownerID** - `60e6198` (feat)
2. **Task 2: Implement TradingService with buy/sell logic** - `679d35e` (feat)

## Files Created/Modified
- `TradeSim/Models/Holding.swift` - Added `var ownerID: String = ""` stored property and updated init
- `TradeSim/Models/Transaction.swift` - Added `var ownerID: String = ""` stored property and updated init
- `TradeSim/Services/TradingService.swift` - New file: TradingService class, TradingError enum, mockPrices
- `TradeSim.xcodeproj/project.pbxproj` - Added TradingService.swift to Services group and Sources build phase

## Decisions Made
- ownerID default value `""` rather than a non-empty sentinel: empty string is the correct SwiftData default for automatic migration; non-empty values would break FetchDescriptor predicates for uninitialized records
- `sell()` reads `holding.assetType` into a local `let assetType` before calling `context.delete(holding)` — avoids accessing a deleted SwiftData managed object when constructing the Transaction
- Private `Double.rounded(to:)` extension scoped to TradingService.swift; not exported to prevent conflicts with future project-wide rounding utilities

## Deviations from Plan

None — plan executed exactly as written.

## Issues Encountered
- Xcode is not installed on the executor machine; `xcodebuild` build verification was skipped. Manual code review confirms correct Swift syntax, proper SwiftData API usage (FetchDescriptor, #Predicate, context.insert/delete/save), and adherence to all plan-specified patterns. Build verification should be run by the developer locally before merging to main.

## User Setup Required

None — no external service configuration required.

## Next Phase Readiness
- Holding and Transaction models now carry ownerID — ready for @Query(filter: #Predicate) in Phase 2 Plan 02 PortfolioViewModel
- TradingService is ready to be injected from the SwiftUI environment in Phase 2 Plan 03 trade UI wiring
- mockPrices in TradingService is the Phase 3 replacement target — no other changes needed at that boundary
- One concern: without a local Xcode build, compilation errors would not surface until the developer opens Xcode. All changes follow documented SwiftData patterns and the same code style used in Phase 1.

## Self-Check: PASSED

- FOUND: `/Users/huangkang/TradeSim/TradeSim/Models/Holding.swift`
- FOUND: `/Users/huangkang/TradeSim/TradeSim/Models/Transaction.swift`
- FOUND: `/Users/huangkang/TradeSim/TradeSim/Services/TradingService.swift`
- FOUND: `/Users/huangkang/.planning/phases/02-core-data-portfolio-engine/02-01-SUMMARY.md`
- FOUND commit: `60e6198`
- FOUND commit: `679d35e`

---
*Phase: 02-core-data-portfolio-engine*
*Completed: 2026-03-08*
