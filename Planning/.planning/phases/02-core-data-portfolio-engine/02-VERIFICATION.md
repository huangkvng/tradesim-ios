---
phase: 02-core-data-portfolio-engine
verified: 2026-03-08T00:00:00Z
status: passed
score: 14/14 must-haves verified
re_verification: false
human_verification:
  - test: "Run full buy/sell flow on simulator (10-step script)"
    expected: "All 10 steps pass: buy deducts coins, sell restores coins, persistence survives force-quit, error alert on insufficient funds, disclaimer visible"
    why_human: "Simulator interaction, persistence across restart, and visual P&L cannot be verified programmatically"
    result: "APPROVED — human confirmed all 10 steps passed on iPhone 16 simulator (iOS 18), recorded in 02-04-SUMMARY.md (completed 2026-03-08)"
---

# Phase 2: Core Data & Portfolio Engine — Verification Report

**Phase Goal:** SwiftData persistence, trading logic, P&L calculation — full buy/sell trading engine with portfolio and transaction history UI, data persists across restarts.
**Verified:** 2026-03-08
**Status:** PASSED
**Re-verification:** No — initial verification

---

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | TradingService.buy() deducts coins, creates/averages Holding, persists Transaction via SwiftData | VERIFIED | `TradingService.swift` lines 62-121: validates balance, deducts `user.coinBalance`, fetches existing Holding for weighted-average or inserts new one, inserts Transaction, calls `context.save()` |
| 2 | TradingService.sell() validates quantity, returns coins, deletes Holding if fully sold, persists Transaction with P&L | VERIFIED | Lines 130-189: fetches holding, guards qty, calculates proceeds + pnl, credits balance, calls `context.delete(holding)` when `remainingQty == 0`, inserts Transaction, calls `context.save()` |
| 3 | Holding and Transaction models carry ownerID: String with default value of "" | VERIFIED | `Holding.swift` line 14: `var ownerID: String = ""`; `Transaction.swift` line 17: `var ownerID: String = ""` — both with default enabling lightweight SwiftData migration |
| 4 | TradingError enum with 4 cases covering all failure modes | VERIFIED | `TradingService.swift` lines 6-24: `insufficientFunds`, `holdingNotFound`, `insufficientHoldings`, `userNotFound` — all with `LocalizedError` descriptions |
| 5 | PortfolioViewModel is @Observable with executeBuy() and executeSell() wired to TradingService | VERIFIED | `PortfolioViewModel.swift` line 8: `@Observable`; lines 66-93: `executeBuy` calls `tradingService.buy()`; lines 98-122: `executeSell` calls `tradingService.sell()` |
| 6 | PortfolioView uses @Query for holdings, shows summary card with total value, buy/sell sheets, P&L per row | VERIFIED | `PortfolioView.swift` line 13: `@Query(sort: \Holding.purchaseDate, order: .reverse)`; lines 95-129: summary card; lines 199-243: buy sheet; lines 248-303: sell sheet; lines 145-176: holding row with P&L color |
| 7 | TransactionHistoryView uses @Query on Transaction sorted by executedAt descending, ownerID filtered, shows P&L on sell rows | VERIFIED | `TransactionHistoryView.swift` lines 13-14: `@Query(sort: \Transaction.executedAt, order: .reverse)`; line 37: `filter { $0.ownerID == guestID }`; lines 140-165: P&L line for non-buy rows |
| 8 | HomeView uses TabView with 3 tabs: Home (house.fill), Portfolio (chart.bar.fill), History (clock.fill) | VERIFIED | `HomeView.swift` lines 39-60: `TabView(selection: $selectedTab)` with all 3 tabs; `PortfolioView` on tab 1; `TransactionHistoryView` on tab 2 |
| 9 | DisclaimerBanner (CMP-01) visible above the fold on Home tab | VERIFIED | `HomeView.swift` lines 75-76: `DisclaimerBanner()` placed outside `ScrollView` inside Home tab VStack — non-scrollable, always visible |
| 10 | PortfolioView receives TradingService injected from HomeView via modelContext | VERIFIED | `HomeView.swift` lines 63-65: creates `TradingService(context: context)` in `.onAppear`; line 124: `PortfolioView(tradingService: tradingService)` |
| 11 | Empty states displayed in PortfolioView and TransactionHistoryView | VERIFIED | `PortfolioView.swift` lines 180-195: empty state overlay; `TransactionHistoryView.swift` lines 57-71: "No trades yet" empty state |
| 12 | Weighted-average purchase price applied when buying same symbol twice | VERIFIED | `TradingService.swift` lines 87-92: `newQty = existing.quantity + quantity`; `newAvgPrice = (existing.purchasePrice × existing.quantity + price × quantity) / newQty` |
| 13 | totalPortfolioValue = coinBalance + sum(qty × mockPrice) for all holdings | VERIFIED | `TradingService.swift` lines 195-205: `holdings.reduce(0.0) { sum, h in sum + (h.quantity * (prices[h.assetSymbol] ?? h.purchasePrice)) } + coinBalance` |
| 14 | Data persists across app restarts (SwiftData) | HUMAN-VERIFIED | 02-04 human checkpoint: "SwiftData persistence confirmed across force-quit and relaunch — holdings, balance, and history all restored" |

**Score:** 14/14 truths verified (13 programmatic + 1 human-verified)

---

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `TradeSim/Models/Holding.swift` | @Model with ownerID: String = "" | VERIFIED | 31 lines; `@Model final class Holding`; `ownerID: String = ""`; init accepts ownerID parameter |
| `TradeSim/Models/Transaction.swift` | @Model with ownerID: String = "" | VERIFIED | 38 lines; `@Model final class Transaction`; `ownerID: String = ""`; init accepts ownerID parameter |
| `TradeSim/Services/TradingService.swift` | buy(), sell(), totalPortfolioValue(), TradingError, mockPrices | VERIFIED | 217 lines; all 3 methods implemented; TradingError enum with 4 cases; mockPrices with BTC/ETH/AAPL/XAUUSD/EURUSD |
| `TradeSim/ViewModels/PortfolioViewModel.swift` | @Observable class with executeBuy/executeSell | VERIFIED | 136 lines; `@Observable`; `executeBuy(ownerID:)` and `executeSell(holding:ownerID:)` fully implemented; TradingService injected via init |
| `TradeSim/Views/PortfolioView.swift` | @Query holdings, summary card, buy/sell sheets, P&L display | VERIFIED | 304 lines; `@Query` in View struct; summary card; holdingsList with color-coded P&L; buySheet with Picker + TextField; sellSheet with TextField + proceeds preview |
| `TradeSim/Views/TransactionHistoryView.swift` | @Query transactions, formatted rows, empty state, P&L on sell | VERIFIED | 166 lines; `@Query` sorted by `executedAt`; `TransactionRowView` with type/symbol/qty/price/timestamp; P&L line for sell rows; empty state |
| `TradeSim/Views/HomeView.swift` | TabView 3 tabs, TradingService injection, DisclaimerBanner | VERIFIED | 135 lines; `TabView(selection: $selectedTab)` with Home/Portfolio/History; `DisclaimerBanner()` above scroll area; TradingService created in `.onAppear` and passed to `PortfolioView` |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `TradingService.buy()` | `ModelContext.insert(holding)` | `context.insert + context.save()` | WIRED | Lines 102, 115, 118 in TradingService.swift |
| `TradingService.sell()` | `ModelContext.delete(holding)` | `context.delete (when qty reaches 0)` | WIRED | Line 167 in TradingService.swift |
| `TradingService` | `ModelContext` | `init(context: ModelContext)` | WIRED | Line 34 in TradingService.swift |
| `PortfolioView` | `TradingService.buy()` | `viewModel.executeBuy()` called from "Confirm Buy" button | WIRED | `PortfolioView.swift` line 238: `viewModel.executeBuy(ownerID: guestID)`; `PortfolioViewModel.swift` line 78: `tradingService.buy(...)` |
| `PortfolioView` | `holdings (SwiftData @Query)` | `@Query(sort: \Holding.purchaseDate)` | WIRED | Line 13 of PortfolioView.swift; filtered by ownerID line 36 |
| `PortfolioViewModel` | `TradingService` | `init(tradingService: TradingService)` | WIRED | Lines 29-35 of PortfolioViewModel.swift |
| `TransactionHistoryView` | `Transaction (SwiftData)` | `@Query(sort: \Transaction.executedAt, order: .reverse)` | WIRED | Lines 13-14 of TransactionHistoryView.swift |
| `HomeView` | `PortfolioView` | `TabView tab — `if let tradingService { PortfolioView(...) }`` | WIRED | Lines 122-129 of HomeView.swift |
| `HomeView` | `TransactionHistoryView` | `TabView tab — `TransactionHistoryView(guestID: guestID)`` | WIRED | Line 55 of HomeView.swift |
| `Buy action in PortfolioView` | `SwiftData ModelContext` | `TradingService.buy() + context.save()` | WIRED | Full chain: button → executeBuy → tradingService.buy() → context.insert → context.save() |

---

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| TRD-01 | 02-01, 02-04 | Buy assets: deduct coins, create/update holding | SATISFIED | `TradingService.buy()` fully implemented; weighted-average averaging; `context.save()` persists |
| TRD-02 | 02-01, 02-04 | Sell assets: return coins, remove/reduce holding | SATISFIED | `TradingService.sell()` fully implemented; `context.delete` on full sell; balance credited |
| TRD-03 | — | (Not in any plan's requirements field; verify in REQUIREMENTS.md) | NOT IN PLANS | TRD-03 not declared in any 02-xx plan — see note below |
| TRD-05 | 02-01, 02-04 | P&L calculation on sell; error handling | SATISFIED | `pnl = (price - holding.purchasePrice) × quantity`; TradingError enum with 4 cases; insufficient funds guard |
| PRT-01 | 02-02, 02-04 | Holdings list: symbol, qty, purchase price, current price, P&L | SATISFIED | `holdingRow()` in PortfolioView shows all fields with green/red P&L |
| PRT-02 | 02-02, 02-04 | Total portfolio value computed and displayed | SATISFIED | Summary card in PortfolioView displays `totalPortfolioValue(holdings:coinBalance:)` |
| PRT-03 | 02-02, 02-04 | Empty state when no holdings | SATISFIED | `emptyState` view shown when `myHoldings.isEmpty` |
| PRT-04 | 02-03, 02-04 | Transaction history in reverse chronological order with timestamps and P&L | SATISFIED | `@Query(sort: \Transaction.executedAt, order: .reverse)`; `TransactionRowView` with timestamp and P&L |

**Note on TRD-03:** The phase requirement IDs listed in the verification request include TRD-03, but no plan in this phase declares TRD-03 in its `requirements:` frontmatter (plans declare TRD-01, TRD-02, TRD-05, PRT-01-04). TRD-03 was not verified as part of this phase. If TRD-03 maps to a specific requirement in REQUIREMENTS.md, it should be confirmed as either covered by a future phase plan or added to this phase's scope.

---

### Anti-Patterns Found

| File | Pattern | Severity | Impact |
|------|---------|----------|--------|
| `TradeSim/ViewModels/HomeViewModel.swift` | `MockHolding` struct + `TODO: Phase 2 — replace with @Query` (line 34) | INFO | Dead code — `HomeViewModel` and `MockHolding` are not referenced anywhere in `HomeView.swift` or any other Phase 2 file. Phase 2 correctly uses SwiftData `@Query` directly. The file is a Phase 1 orphan left in place. No behavioral impact. |
| `TradeSim/Services/TradingService.swift` | `// MARK: - Mock Prices (Phase 2 placeholder — replaced by live API in Phase 3)` | INFO | Intentional placeholder. `mockPrices` is the designed Phase 2 behavior. Phase 3 replaces it. Not a defect. |

No blocker or warning-level anti-patterns found.

---

### Human Verification Required

#### 1. Full Buy/Sell Flow on Simulator

**Test:** Follow the 10-step script defined in 02-04-PLAN.md (buy BTC, verify balance deduction, verify history, buy again to test averaging, sell partial, sell full, check total value, restart app, test insufficient funds error, verify disclaimer)
**Expected:** All 10 steps pass without crash or data loss
**Why human:** Simulator interaction, persistence across force-quit/relaunch, and visual P&L display cannot be verified statically

**Result:** APPROVED — confirmed by human reviewer on 2026-03-08. Documented in `02-04-SUMMARY.md`: "All 10 verification steps passed without gap closure — no issues found during human review." Specific confirmations:
- Buy creates holding and deducts balance
- Two buys of same asset merge with weighted average (single row, not two)
- Sell reduces or deletes holding; balance restored
- P&L displayed per holding (green/red)
- Total value = coinBalance + sum(qty × mockPrice)
- Transaction history shows all trades in reverse order with timestamps
- Data persists across force-quit and relaunch
- Insufficient funds shown as alert (not crash)
- DisclaimerBanner visible on Home tab (CMP-01 not regressed)

---

### Gaps Summary

No gaps. All 14 must-haves are verified. The codebase fully delivers the phase goal: a working buy/sell trading engine with SwiftData persistence, P&L calculation, portfolio holdings UI, transaction history UI, and 3-tab navigation. Human simulator verification (Wave 3 checkpoint) was completed and approved on 2026-03-08.

The only informational finding is `HomeViewModel.swift` which is dead code from Phase 1 — it is not imported or used anywhere in Phase 2 code and has no behavioral impact.

---

_Verified: 2026-03-08_
_Verifier: Claude (gsd-verifier)_
