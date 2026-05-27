# Phase 6: Portfolio UX - Context

**Gathered:** 2026-03-09
**Status:** Ready for planning

<domain>
## Phase Boundary

Comprehensive portfolio view with sortable/filterable holdings list, portfolio summary card, watchlist tab, and per-holding detail view with transaction history. New capabilities (price charts, search, analytics) belong in other phases.

</domain>

<decisions>
## Implementation Decisions

### Holdings list presentation
- Compact rows (not rich cards) — fits more on screen, consistent with trading app conventions
- Each row shows: asset symbol/name, current price, total position value (qty × price), P&L ($ and %), and quantity owned
- No sparklines — numbers only, fast and clean
- Sort and Filter controls appear as toolbar menu buttons (icons that open menus), not a pinned header bar

### P&L display style
- P&L shown as both dollar and percentage: e.g. `+$12.40 (3.2%)`
- Color only to indicate direction — green for gains, red for losses — no arrows or badge pills
- Portfolio Summary Card primary metric: **total portfolio value** (cash + all assets) — the net worth number
- HoldingDetailView shows **unrealized P&L only** (open position performance, no realized P&L from closed trades)

### Watchlist design
- Minimal rows: symbol, current price, 24h change as percentage only (e.g. `+2.4%`)
- Users can add assets to watchlist from **three places**: HoldingDetailView (owned assets toggle), trading/search screen, and from inside WatchlistView itself (search/add button)
- Tab bar label: **"Watchlist"**

### Empty states
- Empty Portfolio tab: illustration + "No holdings yet" message + "Start Trading" CTA that navigates to the trading tab
- Empty Watchlist tab: instruction message explaining how to add assets (from trading screen or holdings) + visual CTA hint
- Portfolio Summary Card is **always visible** even with no holdings — shows cash balance with all other metrics as $0.00 / 0.00%
- Prices still loading: show `——` placeholder for price and P&L values (no spinner, no blank jump)

### Claude's Discretion
- Exact illustration asset or SF Symbol used for empty states
- Typography weights and spacing details
- Exact layout of the PortfolioSummaryCard (2×2 grid vs horizontal scroll vs stacked)

</decisions>

<specifics>
## Specific Ideas

- The `——` loading placeholder follows standard iOS brokerage app conventions (Robinhood, Webull style)
- Watchlist "add from inside WatchlistView" should be a clear `+` button or search affordance, not buried in a menu

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope.

</deferred>

---

*Phase: 06-portfolio-ux*
*Context gathered: 2026-03-09*
