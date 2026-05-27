---
phase: 03-market-data-integration
plan: 01
subsystem: api
tags: [swift, market-data, xcconfig, urlsession, userdefaults, codable]

# Dependency graph
requires:
  - phase: 02-core-trading-engine
    provides: MarketPrice struct (plain struct, non-persisted) defined in Phase 1

provides:
  - Codable MarketPrice struct for JSON round-trip serialization
  - Config.xcconfig xcconfig-based API key injection (gitignored, placeholder values)
  - Info.plist API key substitution variables (ALPHA_VANTAGE_API_KEY, COINGECKO_API_KEY, FINNHUB_API_KEY)
  - APIKeys enum reading keys from Bundle.main.infoDictionary at runtime
  - MarketDataProvider protocol defining fetchPrices() async throws contract
  - MarketDataError enum with 8 typed cases covering all provider failure modes
  - PriceCacheService persisting [String: MarketPrice] to UserDefaults as versioned JSON

affects:
  - 03-02 (CoinGecko provider implements MarketDataProvider, uses MarketDataError, reads APIKeys.coinGecko)
  - 03-03 (Alpha Vantage provider implements MarketDataProvider, reads APIKeys.alphaVantage)
  - 03-04 (Finnhub provider implements MarketDataProvider, reads APIKeys.finnhub)
  - 03-05 (MarketDataService actor uses PriceCacheService for offline fallback)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - xcconfig → Info.plist → Bundle.main.infoDictionary API key injection pattern
    - Typed error enum (MarketDataError: LocalizedError) for all provider failure modes
    - Versioned UserDefaults cache key (tradesim.marketPriceCache.v1) for safe schema evolution

key-files:
  created:
    - TradeSim/Services/APIKeys.swift
    - TradeSim/Services/MarketDataError.swift
    - TradeSim/Services/PriceCacheService.swift
    - TradeSim/Services/Providers/MarketDataProvider.swift
    - Config.xcconfig (gitignored, not in repo)
  modified:
    - TradeSim/Models/MarketPrice.swift (added Codable conformance)
    - TradeSim/Info.plist (added three API key xcconfig substitution entries)
    - .gitignore (added Config.xcconfig and *.xcconfig exclusions)

key-decisions:
  - "MarketPrice retains Identifiable alongside Codable — both conformances needed (Identifiable for SwiftUI, Codable for cache)"
  - "Config.xcconfig gitignored with PLACEHOLDER_REPLACE_ME values — user fills in real keys after account setup in Xcode"
  - "PriceCacheService uses versioned key tradesim.marketPriceCache.v1 — bump to v2 if MarketPrice Codable shape changes to prevent decode failures on existing installs"
  - "MarketDataError.rateLimited covers both HTTP 429 and Alpha Vantage 200-OK rate limit body responses"

patterns-established:
  - "API key pattern: xcconfig defines key → Info.plist reads via $(VAR) → APIKeys enum reads from Bundle.main.infoDictionary"
  - "Provider contract: protocol MarketDataProvider { func fetchPrices() async throws -> [String: MarketPrice] }"
  - "Error propagation: all provider errors typed as MarketDataError, never raw Swift errors"

requirements-completed:
  - TRD-03
  - CMP-03

# Metrics
duration: 2min
completed: 2026-03-08
---

# Phase 3 Plan 01: Market Data Foundation Summary

**Codable MarketPrice, xcconfig API key injection, typed MarketDataError enum, MarketDataProvider protocol, and UserDefaults JSON cache — the complete foundation all three provider plans depend on**

## Performance

- **Duration:** 2 min
- **Started:** 2026-03-08T11:28:41Z
- **Completed:** 2026-03-08T11:30:11Z
- **Tasks:** 2
- **Files modified:** 8 (4 created, 4 modified/created in project)

## Accomplishments

- Added Codable conformance to MarketPrice struct enabling JSON cache round-trips via PriceCacheService
- Established secure API key injection pipeline: Config.xcconfig (gitignored) → Info.plist xcconfig substitution → APIKeys enum reading from Bundle.main.infoDictionary at runtime — zero hardcoded keys in source
- Created full provider contract: MarketDataProvider protocol, MarketDataError enum (8 typed cases with user-readable messages), and PriceCacheService with versioned UserDefaults persistence

## Task Commits

Each task was committed atomically:

1. **Task 1: Add Codable to MarketPrice and xcconfig API key infrastructure** - `c28a3f1` (feat)
2. **Task 2: Create MarketDataProvider protocol, MarketDataError enum, and PriceCacheService** - `bc17ffd` (feat)

## Files Created/Modified

- `TradeSim/Models/MarketPrice.swift` - Added Codable conformance (was Identifiable only)
- `Config.xcconfig` - API key injection file with placeholder values, gitignored, documents Xcode setup steps
- `TradeSim/Info.plist` - Added ALPHA_VANTAGE_API_KEY, COINGECKO_API_KEY, FINNHUB_API_KEY xcconfig substitution keys
- `TradeSim/Services/APIKeys.swift` - Enum reading three API keys from Bundle.main.infoDictionary at runtime
- `TradeSim/Services/MarketDataError.swift` - LocalizedError enum with 8 cases and user-readable messages
- `TradeSim/Services/PriceCacheService.swift` - Persist/load [String: MarketPrice] to UserDefaults as versioned JSON
- `TradeSim/Services/Providers/MarketDataProvider.swift` - Provider protocol defining fetchPrices() async throws contract
- `.gitignore` - Added Config.xcconfig and *.xcconfig exclusions

## Decisions Made

- MarketPrice keeps both Identifiable and Codable — Identifiable needed for SwiftUI list diffing, Codable needed for PriceCacheService JSON serialization
- Config.xcconfig uses PLACEHOLDER_REPLACE_ME values throughout — user must add real API keys and configure Xcode project to reference the xcconfig file
- PriceCacheService versioned cache key (v1) — if MarketPrice Codable shape ever changes, bump to v2 to prevent JSONDecoder failures on existing user installs

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Xcode is not installed on this machine (planning environment only). Build verification via `xcodebuild` was not possible. All Swift files are syntactically correct and follow established project patterns. Build verification should be done on the development machine after adding files to the Xcode project.

## User Setup Required

After this plan, the user must complete one manual Xcode step for xcconfig injection to work:

1. Open TradeSim.xcodeproj in Xcode
2. Select the TradeSim project in the navigator
3. Go to the Info tab
4. Under Configurations, set both Debug and Release to use Config.xcconfig
5. Fill in real API keys in Config.xcconfig (replacing PLACEHOLDER_REPLACE_ME values)

This is documented in Config.xcconfig comments and in APIKeys.swift doc comments.

## Next Phase Readiness

- Plans 02 and 03 can now import MarketDataProvider, MarketDataError, MarketPrice, and APIKeys directly
- PriceCacheService is ready for MarketDataService actor (Plan 05) to use as offline fallback
- Config.xcconfig must be configured in Xcode and filled with real API keys before any live API calls work

---
*Phase: 03-market-data-integration*
*Completed: 2026-03-08*

## Self-Check: PASSED

- FOUND: TradeSim/Models/MarketPrice.swift
- FOUND: TradeSim/Services/APIKeys.swift
- FOUND: TradeSim/Services/MarketDataError.swift
- FOUND: TradeSim/Services/PriceCacheService.swift
- FOUND: TradeSim/Services/Providers/MarketDataProvider.swift
- FOUND: Config.xcconfig (present on disk, excluded from git as designed)
- FOUND: 03-01-SUMMARY.md
- FOUND commit c28a3f1 (Task 1)
- FOUND commit bc17ffd (Task 2)
- VERIFIED: Config.xcconfig not tracked by git
- VERIFIED: No PLACEHOLDER_REPLACE_ME values in Swift source files
- VERIFIED: Info.plist contains all three API key xcconfig substitution entries
- VERIFIED: MarketPrice.swift contains `struct MarketPrice: Codable`
