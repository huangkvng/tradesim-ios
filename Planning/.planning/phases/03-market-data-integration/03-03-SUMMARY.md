---
phase: 03-market-data-integration
plan: "03"
subsystem: market-data
tags: [finnhub, futures, etf-proxy, market-data-provider, swift]
dependency_graph:
  requires:
    - 03-01  # MarketPrice, APIKeys, MarketDataProvider protocol, MarketDataError
  provides:
    - FinnhubProvider (Futures asset class price fetching)
  affects:
    - MarketDataService (Phase 3 Plan 04 — aggregates all providers)
    - TradingService (Phase 8 — asset listings use OILFUT, SP500FUT symbol keys)
tech_stack:
  added: []
  patterns:
    - URLComponents for safe URL construction with query items
    - Sequential async/await fetching for rate-limit safety
    - ETF proxy pattern for unavailable futures data on free tiers
key_files:
  created:
    - TradeSim/Services/Providers/FinnhubProvider.swift
  modified: []
decisions:
  - "Sequential iteration over proxyMapping (not async parallel): Finnhub free tier is 60 req/min; only 2 proxies in v1, so sequential is safe and avoids 429 bursts"
  - "Internal symbol keys (OILFUT, SP500FUT) used as result dict keys, not ETF tickers: contract with TradingService and all downstream consumers"
  - "FinnhubQuoteResponse defined private in same file: no need to expose Finnhub's wire format outside this provider"
  - "c == 0 guard silently skips: zero is Finnhub's sentinel for 'no data available'; skipping is correct — no error thrown"
metrics:
  duration_seconds: 111
  completed_date: "2026-03-08"
  tasks_completed: 1
  tasks_total: 1
  files_created: 1
  files_modified: 0
---

# Phase 03 Plan 03: FinnhubProvider — Futures Proxy Prices Summary

**One-liner:** FinnhubProvider fetches indicative futures prices via commodity ETF proxies (USO/SPY) from Finnhub's stock quote endpoint, keyed by internal OILFUT/SP500FUT symbols.

---

## What Was Built

`TradeSim/Services/Providers/FinnhubProvider.swift` — the MarketDataProvider adapter for the Futures asset class.

**Key design choices:**
- True futures data is unavailable on any free API tier; v1 uses ETF proxies (USO for WTI crude, SPY for S&P 500 futures) from Finnhub's `/api/v1/quote` stock endpoint
- Provider iterates proxies sequentially (safe for Finnhub's 60 req/min free tier)
- HTTP 429 → `MarketDataError.rateLimited`; non-2xx → `MarketDataError.httpError(code)`
- Finnhub returns `c == 0` when no data is available (pre-market, weekends, invalid symbols); these are silently skipped rather than stored as zero prices
- Result dictionary keyed by internal futures symbol (`OILFUT`, `SP500FUT`), not ETF ticker — this contract is documented in a file-level comment for downstream consumers
- API key injected via `APIKeys.finnhub` (xcconfig → Info.plist pattern from Plan 03-01); no hardcoded secrets

---

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | FinnhubProvider — futures proxy prices via commodity ETFs | 6aa8604 | TradeSim/Services/Providers/FinnhubProvider.swift |

---

## Verification Results

- `grep "FinnhubProvider"` → `final class FinnhubProvider: MarketDataProvider` (conforms to protocol)
- `grep "APIKeys.finnhub"` → key read from APIKeys enum, not hardcoded
- `grep "quote.c > 0"` → zero-price guard present
- `swiftc -typecheck` with all dependencies → clean (no errors, no warnings)
- `xcodebuild` not available on this machine (no Xcode installed); swiftc type-check used as equivalent verification

---

## Deviations from Plan

None — plan executed exactly as written.

---

## Self-Check: PASSED

- [x] `TradeSim/Services/Providers/FinnhubProvider.swift` — created and verified
- [x] Commit `6aa8604` exists in git log
- [x] proxyMapping covers OILFUT→USO and SP500FUT→SPY
- [x] HTTP 429 → rateLimited implemented
- [x] Zero-price guard (`quote.c > 0`) implemented
- [x] futuresSymbol (not etfSymbol) used as result dict key
- [x] APIKeys.finnhub used (no hardcoded key)
- [x] Type-checks clean with swiftc
