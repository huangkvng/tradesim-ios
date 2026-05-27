---
phase: 03-market-data-integration
plan: 02
subsystem: api
tags: [swift, coingecko, alphavantage, urlsession, async-await, codable, market-data]

# Dependency graph
requires:
  - phase: 03-market-data-integration/03-01
    provides: MarketDataProvider protocol, MarketDataError enum, APIKeys enum, MarketPrice struct with Codable

provides:
  - CoinGeckoProvider: single-call crypto fetcher for BTC, ETH, SOL, BNB, XRP via /simple/price
  - AlphaVantageProvider: sequential stock+forex+gold fetcher for AAPL, TSLA, EURUSD, USDJPY, XAUUSD
  - Alpha Vantage 200-OK quota detection (Information/Note key check before Codable decode)
  - Static geckoIDToSymbol mapping (CoinGecko IDs → trading symbols)
  - Sequential fetch strategy for AlphaVantage (respects 5 req/min free tier)

affects:
  - 03-05 (MarketDataService actor injects both providers; controls AlphaVantage call cadence to stay within 25 calls/day)
  - 03-03 (FinnhubProvider follows same MarketDataProvider contract established here)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Single-call batch fetch for CoinGecko (all symbols in one /simple/price request)
    - Sequential per-symbol fetch for AlphaVantage (prevents 5 req/min burst)
    - 200-OK rate-limit body detection: decode [String:String] and check Information/Note key before real decode
    - Static symbol mapping dict (geckoIDToSymbol) with derived inverse via map+Dictionary(uniqueKeysWithValues:)
    - quotaExceeded propagates immediately (stop fetching); other errors log and continue

key-files:
  created:
    - TradeSim/Services/Providers/CoinGeckoProvider.swift
    - TradeSim/Services/Providers/AlphaVantageProvider.swift
  modified: []

key-decisions:
  - "CoinGeckoProvider fetches all 5 crypto assets in a single /simple/price call — batch API supports comma-separated IDs"
  - "AlphaVantageProvider fetches sequentially (not TaskGroup) to respect 5 req/min free tier rate limit"
  - "Alpha Vantage 200-OK quota body checked BEFORE Codable decode — envelope decode [String:String] is the correct detection order"
  - "quotaExceeded propagates immediately to stop remaining fetch calls; other per-symbol errors are logged and skipped"
  - "CURRENCY_EXCHANGE_RATE does not return 24h change — dayChangePercent set to 0.0 for forex and gold assets"
  - "Private Codable structs scoped to their file — not shared across providers to avoid naming collisions"

patterns-established:
  - "Provider pattern: batch where API supports it (CoinGecko), sequential where rate limited (AlphaVantage)"
  - "Quota guard: always check for rate-limit 200-OK body before attempting typed Codable decode"
  - "Error escalation: quotaExceeded = throw immediately; other errors = log + skip + continue"

requirements-completed:
  - TRD-03
  - TRD-04

# Metrics
duration: 2min
completed: 2026-03-08
---

# Phase 3 Plan 02: CoinGecko + Alpha Vantage Provider Adapters Summary

**CoinGeckoProvider (single-call batch for 5 crypto assets) and AlphaVantageProvider (sequential fetch for stocks/forex/gold with 200-OK quota detection) both conforming to MarketDataProvider**

## Performance

- **Duration:** 2 min
- **Started:** 2026-03-08T11:33:38Z
- **Completed:** 2026-03-08T11:35:08Z
- **Tasks:** 2
- **Files modified:** 2 (both created)

## Accomplishments

- CoinGeckoProvider fetches BTC, ETH, SOL, BNB, XRP in a single /simple/price call using geckoIDToSymbol mapping; HTTP 429 maps to MarketDataError.rateLimited
- AlphaVantageProvider fetches AAPL, TSLA (GLOBAL_QUOTE), EURUSD, USDJPY, XAUUSD (CURRENCY_EXCHANGE_RATE) sequentially to respect free tier rate limits
- Critical Alpha Vantage 200-OK quota detection: envelope decoded as [String:String] and checked for "Information"/"Note" key before attempting typed Codable decode — throws quotaExceeded immediately to stop further API calls

## Task Commits

Each task was committed atomically:

1. **Task 1: CoinGeckoProvider — crypto prices for BTC, ETH, SOL, BNB, XRP** - `f6d196b` (feat)
2. **Task 2: AlphaVantageProvider — stocks, forex, and gold** - `20d63dd` (feat)

## Files Created/Modified

- `TradeSim/Services/Providers/CoinGeckoProvider.swift` - Batch crypto fetcher with geckoIDToSymbol mapping, HTTP 429 detection, CoinGeckoData Codable struct
- `TradeSim/Services/Providers/AlphaVantageProvider.swift` - Sequential stock/forex/gold fetcher with quota guard, GLOBAL_QUOTE and CURRENCY_EXCHANGE_RATE support, changePercent "%" stripping

## Decisions Made

- CoinGecko batch fetch: all 5 assets in one call (API supports comma-separated IDs in `ids` param) — designed for 30-second polling loop
- AlphaVantage sequential fetch: avoids 5/min burst rate limit that a TaskGroup parallel approach would trigger
- quotaExceeded throws immediately and propagates up — MarketDataService (Plan 05) should fall back to PriceCacheService and not retry until next day
- CURRENCY_EXCHANGE_RATE does not provide 24h change data — dayChangePercent defaults to 0.0 for forex and gold
- Private Codable response structs defined in each file's local scope — no cross-file sharing to avoid naming collisions

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Xcode is not installed on this machine (planning environment only). Build verification via `xcodebuild` was not possible. All Swift files follow established project patterns and syntax. Build verification should be done on the development machine after adding files to the Xcode project.

## User Setup Required

Both providers require API keys configured via Config.xcconfig (established in Plan 01):

- `COINGECKO_API_KEY`: CoinGecko Demo API key — coingecko.com/en/api → "Get Demo API Key" (free, requires account). Needed for reliable 30-second polling (30 req/min Demo limit vs. 5-15/min public throttle).
- `ALPHA_VANTAGE_API_KEY`: Alpha Vantage free key — alphavantage.co/support/#api-key (instant delivery via email).

See Plan 01 SUMMARY for Xcode xcconfig configuration steps.

## Next Phase Readiness

- Plan 03 (FinnhubProvider) can be executed in parallel — same MarketDataProvider contract
- Plan 05 (MarketDataService actor) can now inject CoinGeckoProvider into the 30-second polling loop and AlphaVantageProvider for on-demand calls only
- Both providers use `init(apiKey: String = APIKeys.X)` signature — MarketDataService can instantiate without arguments

---
*Phase: 03-market-data-integration*
*Completed: 2026-03-08*

## Self-Check: PASSED

- FOUND: TradeSim/Services/Providers/CoinGeckoProvider.swift
- FOUND: TradeSim/Services/Providers/AlphaVantageProvider.swift
- FOUND: .planning/phases/03-market-data-integration/03-02-SUMMARY.md
- FOUND commit f6d196b (Task 1: CoinGeckoProvider)
- FOUND commit 20d63dd (Task 2: AlphaVantageProvider)
- VERIFIED: No hardcoded API keys in provider files
- VERIFIED: "Information" quota guard present in AlphaVantageProvider.swift (2 occurrences — one per endpoint)
- VERIFIED: Both providers use init(apiKey: String = APIKeys.X) signature
- VERIFIED: class CoinGeckoProvider: MarketDataProvider and final class AlphaVantageProvider: MarketDataProvider
