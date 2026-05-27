---
phase: 06-portfolio-ux
verified: 2026-03-08T00:00:00Z
status: human_needed
score: 11/11 must-haves verified
human_verification:
  - test: "Portfolio tab — PortfolioSummaryCard visible with 0 holdings"
    expected: "Card shows Total Portfolio, cash balance, Invested 0, Net P&L 0.00 coins (0.0%)"
    why_human: "Always-visible placement above empty state cannot be confirmed programmatically"
  - test: "Compact HoldingRow shows —— placeholder before prices load"
    expected: "Price, position value, and P&L columns all show —— (not 0, not blank) on first render"
    why_human: "Race condition timing between price fetch and first render requires live observation"
  - test: "Sort menu reorders holdings correctly"
    expected: "Gainers First places highest unrealized P&L holding at top; Losers First reverses it"
    why_human: "Live sorting behavior requires a populated portfolio and visual inspection"
  - test: "Filter menu hides other asset types"
    expected: "Selecting 'Crypto' shows only crypto holdings; 'All' restores full list"
    why_human: "Filter correctness requires holdings of multiple asset types to be present"
  - test: "NavigationLink from HoldingRow navigates to real HoldingDetailView"
    expected: "Tapping a row opens Position + Transaction History sections with symbol as title"
    why_human: "Navigation destination requires runtime confirmation, not just grep"
  - test: "HoldingDetailView live price polling"
    expected: "Current Price updates within ~1 second of opening, not frozen at entry price"
    why_human: "Live update behaviour requires timing observation in the simulator"
  - test: "Watchlist toggle in HoldingDetailView round-trips correctly"
    expected: "Tap 'Add to Watchlist' — item appears in Watchlist tab; tap 'Remove from Watchlist' — item disappears"
    why_human: "SwiftData round-trip and cross-tab reactivity must be confirmed at runtime"
  - test: "WatchlistView swipe-to-delete"
    expected: "Swipe left on a watchlist row shows 'Remove' action; confirming deletes the row"
    why_human: "Swipe gesture UI requires device/simulator interaction"
  - test: "WatchlistView + button opens WatchlistAddView sheet"
    expected: "Sheet lists all 11 known symbols with bookmark toggle buttons; Done dismisses sheet"
    why_human: "Sheet presentation and dismiss behaviour requires runtime confirmation"
  - test: "Watchlist tab visible in tab bar"
    expected: "A 'Watchlist' tab with bookmark icon appears as the 6th tab in HomeView"
    why_human: "Tab bar rendering must be visually confirmed in the simulator"
---

# Phase 6: Portfolio UX Verification Report

**Phase Goal:** Provide comprehensive portfolio view with all holdings, watchlist, and P&L visualization.
**Verified:** 2026-03-08
**Status:** human_needed — all automated checks pass; 10 items require simulator confirmation
**Re-verification:** No — initial verification

---

## Goal Achievement

### Observable Truths

| #  | Truth | Status | Evidence |
|----|-------|--------|----------|
| 1  | PortfolioViewModel exposes sortedHoldings (as displayedHoldings) with sort/filter logic | VERIFIED | `displayedHoldings` in PortfolioViewModel.swift:128, sorts by `pnlForHolding`, filters by `selectedAssetType` |
| 2  | PortfolioViewModel exposes totalPortfolioValue, netPnL, portfolioReturnPercent, totalInvested, totalAssetsValue | VERIFIED | PortfolioViewModel.swift:97–122, all five computed properties present with correct formulas |
| 3  | WatchlistItem @Model exists and is registered in TradeSimApp ModelContainer schema | VERIFIED | WatchlistItem.swift:8 `@Model class WatchlistItem`; TradeSimApp.swift:20 `WatchlistItem.self` in schema array |
| 4  | WatchlistViewModel exposes prices dict and toggleWatchlist/isWatched methods | VERIFIED | WatchlistViewModel.swift:17 (prices), :47 (isWatched), :57 (toggleWatchlist) |
| 5  | AssetType conforms to CaseIterable for filter Picker | VERIFIED | AssetType.swift:5 `enum AssetType: String, Codable, CaseIterable` |
| 6  | Portfolio tab shows compact HoldingRow with symbol, asset type, price, position value, P&L ($ and %), quantity | VERIFIED | HoldingRow.swift:16–71, all fields rendered; —— placeholder when `currentPrice == nil` |
| 7  | P&L uses color only (green/red), no arrows or badge pills | VERIFIED | HoldingRow.swift:61 `.foregroundStyle(pnl >= 0 ? .green : .red)`, no arrows/pills anywhere |
| 8  | Sort and filter controls are toolbar menu buttons | VERIFIED | PortfolioView.swift:87–115, two `Menu` items in `.toolbar` with correct icons |
| 9  | PortfolioSummaryCard always visible; NavigationLink rows use HoldingDetailView (not placeholder) | VERIFIED | PortfolioView.swift:68 `PortfolioSummaryCard(...)` outside List; :150 `HoldingDetailView(...)` as NavigationLink destination |
| 10 | WatchlistView with @Query items, swipe-to-delete, empty state, + add button | VERIFIED | WatchlistView.swift:29 `@Query`, :94 `.swipeActions`, :81 `ContentUnavailableView`, :57–64 + button |
| 11 | Watchlist tab wired in HomeView at tag 5 | VERIFIED | HomeView.swift:92–96 `WatchlistView(ownerID: guestID, marketDataService: marketDataService).tag(5)` |

**Score:** 11/11 truths verified (automated)

---

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `TradeSim/TradeSim/Models/WatchlistItem.swift` | SwiftData @Model for watchlist persistence | VERIFIED | `@Model class WatchlistItem` with 4 stored properties + ownerID-based init |
| `TradeSim/TradeSim/Models/AssetType.swift` | CaseIterable enum | VERIFIED | `String, Codable, CaseIterable` with `displayName` computed property |
| `TradeSim/TradeSim/ViewModels/PortfolioViewModel.swift` | Sort/filter computed properties + summary card formulas | VERIFIED | `displayedHoldings`, `sortOrder`, `selectedAssetType`, `totalInvested`, `totalAssetsValue`, `netPnL`, `portfolioReturnPercent` all present |
| `TradeSim/TradeSim/ViewModels/WatchlistViewModel.swift` | Watchlist price lookup and add/remove logic | VERIFIED | `prices`, `startObservingPrices()`, `isWatched()`, `toggleWatchlist()` all present |
| `TradeSim/TradeSim/Views/Portfolio/PortfolioSummaryCard.swift` | Always-visible summary card | VERIFIED | `struct PortfolioSummaryCard` with total portfolio value as primary metric, Net P&L with color |
| `TradeSim/TradeSim/Views/Portfolio/HoldingRow.swift` | Compact holding row with —— placeholder | VERIFIED | `struct HoldingRow` with optional `currentPrice`, color-only P&L, no arrows/pills |
| `TradeSim/TradeSim/Views/Portfolio/HoldingDetailView.swift` | Per-holding detail with P&L + transactions + watchlist toggle | VERIFIED | Live price polling, unrealized P&L ($+%), dynamic `@Query` transactions, `watchlistToggleButton` |
| `TradeSim/TradeSim/Views/Watchlist/WatchlistView.swift` | Watchlist tab with live prices | VERIFIED | `@Query WatchlistItem`, `startObservingPrices()`, empty state, + add button, swipe-to-delete |
| `TradeSim/TradeSim/Views/Watchlist/WatchlistRow.swift` | Minimal row with symbol, price, 24h change % | VERIFIED | Optional price with —— fallback; `dayChangePercent` with green/red color |
| `TradeSim/TradeSim/Views/Watchlist/WatchlistAddView.swift` | Add-non-owned-assets sheet (entry point 3) | VERIFIED | 11 hardcoded symbols with `toggleWatchlist` buttons; Done dismiss |
| `TradeSim/TradeSim/App/TradeSimApp.swift` | WatchlistItem registered in ModelContainer | VERIFIED | `WatchlistItem.self` in schema array at line 20 |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `TradeSimApp.swift` | `WatchlistItem.self` | modelContainer schema array | WIRED | Line 20: `WatchlistItem.self` present in schema |
| `WatchlistViewModel.swift` | `MarketDataService` | init injection + `startObservingPrices()` | WIRED | `private let marketDataService` + `self.prices = await marketDataService.prices` |
| `PortfolioView.swift` | `PortfolioViewModel.displayedHoldings` | `.onAppear`/`.onChange` to feed `viewModel.holdings` | WIRED | Lines 136–142: `viewModel.holdings = myHoldings` in both hooks |
| `PortfolioView.swift` | `PortfolioSummaryCard` | always at top of VStack above List/emptyState | WIRED | Line 68: `PortfolioSummaryCard(viewModel: viewModel, coinBalance: coinBalance)` |
| `PortfolioView.swift` (NavigationLink) | `HoldingDetailView` | row tap | WIRED | Lines 150–163: `NavigationLink(destination: HoldingDetailView(...))` with real parameters |
| `HoldingDetailView.swift` | `WatchlistViewModel.toggleWatchlist` | watchlist toggle button | WIRED | Line 131: `watchlistVM.toggleWatchlist(...)` in button action |
| `HomeView.swift` | `WatchlistView` | TabView tag 5 | WIRED | Lines 92–96: `WatchlistView(ownerID:marketDataService:).tag(5)` |
| `WatchlistView.swift` | `WatchlistViewModel.prices` | WatchlistRow price lookup | WIRED | Line 93: `WatchlistRow(item: item, price: watchlistVM.prices[item.assetSymbol])` |

---

### Requirements Coverage

| Requirement | Source Plans | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| PRT-01 | 06-01, 06-02, 06-04 | User views holdings list with symbol, quantity, price, value, P&L | SATISFIED | `HoldingRow` renders all fields; `displayedHoldings` drives list; empty state with "No holdings yet" + CTA |
| PRT-02 | 06-01, 06-02, 06-03, 06-04 | User views P&L per holding and total portfolio P&L at live prices | SATISFIED | `pnlForHolding` + `pnlPercentForHolding` in ViewModel; `HoldingDetailView` shows unrealized P&L with green/red |
| PRT-03 | 06-01, 06-02, 06-04 | User views total portfolio value (cash + assets) with return % | SATISFIED | `PortfolioSummaryCard` shows `totalAssetsValue + coinBalance` as primary metric; `portfolioReturnPercent` computed |
| PRT-04 | 06-03, 06-04 | User views per-asset transaction history | SATISFIED | `HoldingDetailView` dynamic `@Query` filtered by `ownerID + assetSymbol`, sorted `.reverse` by `executedAt` |
| PRT-05 | 06-01, 06-03, 06-04 | User adds assets to watchlist to track price without buying | SATISFIED | `WatchlistItem` model + `WatchlistViewModel.toggleWatchlist`; 3 entry points: HoldingDetailView toggle (wired), WatchlistView + button (wired), trading screen (deferred to Phase 8) |

All 5 requirements (PRT-01 through PRT-05) are satisfied by implementation evidence. No orphaned requirements detected.

---

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `TradeSimApp.swift` | 39 | `// TODO: Phase 9 — add UMP consent flow` | Info | No impact on Phase 6 goal; belongs to Phase 9 scope |

No blockers. No stubs. No empty implementations found in any Phase 6 file.

---

### Human Verification Required

The following items require running the app in the iPhone 16 simulator. All can be tested in one session.

#### 1. PortfolioSummaryCard visible with 0 holdings

**Test:** Open Portfolio tab with a fresh guest account (no holdings).
**Expected:** PortfolioSummaryCard is visible at the top showing "Total Portfolio", cash balance, Invested 0, Net P&L "+0.00 coins (+0.0%)".
**Why human:** Always-visible placement above the empty state is a visual/layout concern that cannot be confirmed by static analysis.

#### 2. Loading placeholder —— behavior

**Test:** Open Portfolio tab immediately after launch, before the first price fetch completes.
**Expected:** HoldingRow shows —— in price, position value, and P&L columns (not 0, not blank).
**Why human:** Timing race between price fetch and first render must be observed live.

#### 3. Sort behavior (Gainers First / Losers First)

**Test:** With 2+ holdings of different P&L, tap Sort icon → "Gainers First", then "Losers First".
**Expected:** List reorders: highest unrealized P&L first in Gainers; lowest first in Losers.
**Why human:** Sorting correctness requires a populated portfolio with visible P&L differences.

#### 4. Filter behavior by asset type

**Test:** With holdings of 2+ asset types, tap Filter → select one type → select "All".
**Expected:** Only filtered type is visible; "All" restores the full list.
**Why human:** Filter correctness requires mixed holdings to be present.

#### 5. NavigationLink to real HoldingDetailView

**Test:** Tap any holding row.
**Expected:** Navigation to a view with title = asset symbol, "Position" section with Entry Price, Current Price, Quantity, Unrealized P&L, and a "Transaction History" section.
**Why human:** Navigation destination must be confirmed at runtime.

#### 6. HoldingDetailView live price update

**Test:** Open HoldingDetailView for a holding, wait ~2 seconds.
**Expected:** Current Price updates (shows live market price, not stuck at entry price). "——" shown before first price arrives.
**Why human:** Price polling is a time-dependent behavior requiring observation.

#### 7. Watchlist add/remove round-trip

**Test:** In HoldingDetailView tap "Add to Watchlist". Switch to Watchlist tab.
**Expected:** The asset appears in Watchlist with symbol + price + 24h change %. Return to HoldingDetailView — button now reads "Remove from Watchlist". Tap it — item disappears from Watchlist tab.
**Why human:** Cross-tab SwiftData reactivity requires runtime confirmation.

#### 8. Swipe-to-delete in WatchlistView

**Test:** With at least one watchlist item, swipe left on a row.
**Expected:** Red "Remove" action appears; tapping it deletes the row; list updates immediately.
**Why human:** Swipe gesture requires device/simulator interaction.

#### 9. WatchlistAddView sheet via + button

**Test:** On Watchlist tab, tap the + button in the toolbar.
**Expected:** Sheet slides up showing all 11 known symbols (BTC, ETH, SOL, BNB, XRP, AAPL, XAUUSD, EURUSD, GBPUSD, OILFUT, SP500FUT) with bookmark toggle buttons. Tapping a bookmark adds it to the watchlist. "Done" dismisses the sheet.
**Why human:** Sheet presentation, toggle state, and dismiss require runtime interaction.

#### 10. Watchlist tab visible in tab bar

**Test:** Launch app and inspect the tab bar.
**Expected:** Six tabs appear: Home, Portfolio, History, Earn Coins, Settings, Watchlist. The Watchlist tab shows a bookmark icon.
**Why human:** Tab bar rendering must be visually confirmed.

---

### Implementation Notes

- Plan 01 truth described `sortedHoldings` but the delivered property is `displayedHoldings` — this is intentional and covers both sort and filter in one computed property. No discrepancy with the goal.
- `Holding.assetType` is typed `AssetType` (enum), so `displayedHoldings` filter `$0.assetType == type` is a valid enum equality comparison.
- Entry point 2 of 3 for watchlist (trading screen "Add to Watchlist") is intentionally deferred to Phase 8 per plan design decision. This is documented in the plan and does not block PRT-05 — the two implemented entry points (HoldingDetailView + WatchlistAddView sheet) fully satisfy the requirement.
- The "Start Trading" CTA in empty state posts a `"navigateToTrading"` notification but HomeView does not register an observer for it. This is noted in a code comment as a Phase 8 improvement. The button renders and posts correctly; navigation is a non-blocking enhancement.

---

_Verified: 2026-03-08_
_Verifier: Claude (gsd-verifier)_
