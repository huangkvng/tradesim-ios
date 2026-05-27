# ROADMAP: TradeSim

**Project**: TradeSim — iOS Virtual Stock Market Game
**Created**: 2026-03-06
**Depth**: Comprehensive (10 phases across 3 milestones)
**v1 Coverage**: 25/25 requirements mapped
**Milestone Structure**: Khởi tạo (Foundation) → Làm đẹp (Polish/Build) → Execution (Optimize/Release)

---

## Phases

### Milestone 1: Khởi tạo (Foundation)

- [x] **Phase 1: Project Setup & Architecture** - Establish project structure, data models, and MVVM foundation
- [x] **Phase 2: Core Data & Portfolio Engine** - SwiftData persistence, trading logic, P&L calculation (completed 2026-03-08)
- [x] **Phase 3: Market Data Integration** - Real-time price fetching, caching, fallback handling (Alpha Vantage + CoinGecko) (completed 2026-03-08)

### Milestone 2: Làm đẹp (Polish/Build)

- [x] **Phase 4: Monetization Loop** - AdMob integration, spin wheel service, probability engine, daily ad cap (completed 2026-03-08)
- [x] **Phase 5: Onboarding & Tutorial** - Interactive onboarding flow, guest mode, first free spin, <3 min setup (completed 2026-03-08)
- [x] **Phase 6: Portfolio UX** - Portfolio view, holdings display, P&L visualization, watchlist feature (completed 2026-03-09)
- [x] **Phase 7: Leaderboard System** - Local leaderboard, ranking engine, monthly reset, division tiers (Rookie/Pro/Expert) (completed 2026-03-13)
- [x] **Phase 8: Trading Experience** - Asset detail view, trade confirmation UI, transaction history, real-time order execution (completed 2026-03-14)

### Milestone 3: Execution (Optimize/Release)

- [x] **Phase 9: Compliance & App Store** - Disclaimer UI, privacy policy, AdMob consent flow (GDPR/CCPA), odds transparency, App Store guidelines review (completed 2026-03-14)
- [x] **Phase 10: Polish & Launch Prep** - Performance optimization, edge case handling, UI refinement, App Store submission, launch readiness testing (completed 2026-03-14)

### Milestone 4: Pro Trading Features

- [x] **Phase 11: Bug Fixes** - Fix spin wheel segment alignment bug and coin balance not updating after spin (completed 2026-03-18)
- [x] **Phase 12: Advanced Charts & Indicators** - Twelve Data API integration, candlestick charts, 10 timeframes (1H/4H/1D/1W/1M/3M/1Y/5Y/ALL/YTD), 10 toggleable indicators, TradingView dark theme (completed 2026-03-18)
- [x] **Phase 13: Advanced Trading Tools** - Limit orders, stop loss (auto-execute background), push notification price alerts, crosshair tooltip, drawing tools (trendline, S/R, Fibonacci) (completed 2026-03-19)

---

## Phase Details

### Phase 1: Project Setup & Architecture

**Goal**: Establish a stable MVVM foundation with core data models and architectural guardrails for v1 requirements.

**Depends on**: Nothing (first phase)

**Requirements**: ONB-04, CMP-01

**Success Criteria**:
  1. App compiles and runs on iOS 17+ with mock data visible in HomeView
  2. MVVM project structure established with ViewModels, Services, Models, and Views folders
  3. Data models defined and documented (Holding, Transaction, MarketPrice, User, SpinRecord)
  4. Disclaimer "For entertainment only — not financial advice" prominently displayed on home screen

**Plans**: 3 plans

Plans:
- [x] 01-01-PLAN.md — Xcode project scaffold, SwiftData models (User, Holding, Transaction, SpinRecord, MarketPrice), GuestUserService
- [x] 01-02-PLAN.md — HomeViewModel (@Observable, mock data) and HomeView with DisclaimerBanner above fold
- [x] 01-03-PLAN.md — Human verification: app runs, disclaimer visible, MVVM structure confirmed

---

### Phase 2: Core Data & Portfolio Engine

**Goal**: Implement persistent data layer and trading engine so users can execute buy/sell orders with accurate P&L tracking.

**Depends on**: Phase 1

**Requirements**: TRD-01, TRD-02, TRD-05, PRT-01, PRT-02, PRT-03, PRT-04

**Success Criteria**:
  1. User can buy assets using virtual coins; transaction is persisted and reflected in portfolio
  2. User can sell assets; new coin balance = old balance + (sell price × quantity) and trade executes at market price
  3. User can see holdings list with quantity, purchase price, current price, and P&L (gain/loss amount) for each asset
  4. User can see total portfolio value (coin balance + sum of asset values at current prices)
  5. User can view complete transaction history with timestamps and execution prices

**Plans**: 4 plans

Plans:
- [x] 02-01-PLAN.md — Schema evolution (ownerID on Holding/Transaction) + TradingService with buy/sell logic
- [x] 02-02-PLAN.md — PortfolioViewModel + PortfolioView (holdings list, P&L display, total value, buy/sell sheets)
- [x] 02-03-PLAN.md — TransactionHistoryView + HomeView TabView wiring (3-tab navigation)
- [x] 02-04-PLAN.md — Human checkpoint: end-to-end buy/sell flow, persistence verification

---

### Phase 3: Market Data Integration

**Goal**: Integrate real-time market data APIs and implement reliable price polling with fallback handling.

**Depends on**: Phase 2

**Requirements**: TRD-03, TRD-04, CMP-03

**Success Criteria**:
  1. App fetches live prices for all 5 asset classes (Crypto from CoinGecko, Stocks/Forex/Gold from Alpha Vantage, Futures from alternate source) at least every 30 seconds
  2. Portfolio P&L updates automatically as prices change (user sees live gains/losses)
  3. Trades execute at current market price; user sees confirmation with execution price and timestamp
  4. If API fails, app displays cached prices with badge "Using cached prices from [timestamp]" and does not crash
  5. App gracefully handles API rate limits and network errors with retry logic and user-friendly error messages

**Plans**: 6 plans

Plans:
- [x] 03-01-PLAN.md — MarketPrice Codable + xcconfig API key infrastructure + MarketDataProvider protocol + PriceCacheService + MarketDataError
- [x] 03-02-PLAN.md — CoinGeckoProvider (crypto: BTC/ETH/SOL/BNB/XRP) + AlphaVantageProvider (stocks/forex/gold; on-demand only)
- [x] 03-03-PLAN.md — FinnhubProvider (futures proxy: OILFUT→USO, SP500FUT→SPY)
- [x] 03-04-PLAN.md — MarketDataService actor (30s polling loop, provider orchestration, cache fallback, isUsingCachedData)
- [x] 03-05-PLAN.md — Wire PortfolioViewModel + TradingService to live prices + PriceStatusBadge + scenePhase lifecycle
- [x] 03-06-PLAN.md — Human checkpoint: live prices visible, stale badge works, trades at live price

---

### Phase 4: Monetization Loop

**Goal**: Implement rewarded ads and spin wheel to drive daily user engagement and revenue.

**Depends on**: Phase 2

**Requirements**: ADS-01, ADS-02, ADS-03, ADS-04, ONB-01

**Success Criteria**:
  1. User taps "Watch Ad" button and after watching rewarded ad, receives 1 spin ticket
  2. Spin wheel displays probability tiers (40%→100 coins, 35%→250, 20%→500, 4%→1,000, 1%→5,000) and spins with smooth animation
  3. Spin results are awarded immediately with visual celebration (coins appear, balance updates, sound effect)
  4. Daily ad limit is enforced: app shows "10/10 ads watched today" after 10 ads and blocks further ads until reset at midnight
  5. New users receive 1 free spin immediately on app launch (no ad required) to unblock first trade
  6. Odds table is visible in-app (in help/info section) showing exact percentages for App Store compliance

**Plans**: 4/4 complete

| Plan | Name | Status |
|------|------|--------|
| 04-01 | AdMob SDK Infrastructure | COMPLETE (2026-03-08) |
| 04-02 | Spin Wheel Service | COMPLETE (2026-03-08) |
| 04-03 | Coin Reward UI | COMPLETE (2026-03-08) |
| 04-04 | Monetization Integration | COMPLETE (2026-03-08) |

---

### Phase 5: Onboarding & Tutorial

**Goal**: Reduce friction and enable users to execute first trade within 3 minutes of app launch.

**Depends on**: Phase 4

**Requirements**: ONB-02, ONB-03, ONB-04

**Success Criteria**:
  1. New user sees interactive tutorial: "Welcome" → "Earn coins" → "Choose asset" → "Place trade" → "Check portfolio" (5 steps, <3 minutes)
  2. Tutorial is skippable at any step; user can return to tutorial from settings
  3. User receives free daily spin at app launch (persists across sessions); login shows "Your free spin is ready"
  4. Guest mode works immediately with local UUID (no account creation); user can play and trade without any signup
  5. Tutorial milestone rewards are shown (1 free spin at start, bonus 100 coins after first trade) to drive engagement

**Plans**: 4 plans

Plans:
- [x] 05-01-PLAN.md — TutorialViewModel (state machine, UserDefaults) + AppRouter (launch routing) + TradeSimApp wiring
- [x] 05-02-PLAN.md — TutorialOverlayView (ZStack, 5 steps, spotlight) + TradingService first-trade detection (100-coin reward)
- [x] 05-03-PLAN.md — SettingsView (4th tab, Restart Tutorial) + HomeView wiring (tutorial overlay, free spin banner, milestone toast)
- [ ] 05-04-PLAN.md — Human checkpoint: new install flow, skip, re-entry from settings, free spin banner, 100-coin reward

---

### Phase 6: Portfolio UX

**Goal**: Provide comprehensive portfolio view with all holdings, watchlist, and P&L visualization.

**Depends on**: Phase 3

**Requirements**: PRT-01, PRT-02, PRT-03, PRT-04, PRT-05

**Success Criteria**:
  1. Portfolio tab shows list of all holdings with asset name, quantity, current price, total value, and P&L
  2. User can add any asset to watchlist without purchasing (watchlist visible in separate tab showing price, 24h change)
  3. Holdings are sortable by P&L (gainers/losers first) and filterable by asset class
  4. Portfolio summary card displays: cash balance, total assets value, net P&L, and portfolio return % (gains/(total invested))
  5. Each holding shows entry price, current price, quantity, and precise P&L calculation; user can tap to see full transaction history for that asset

**Plans**: 4 plans

Plans:
- [ ] 06-01-PLAN.md — WatchlistItem @Model + AssetType CaseIterable + PortfolioViewModel sort/filter/summary + WatchlistViewModel
- [ ] 06-02-PLAN.md — PortfolioSummaryCard + HoldingRow + upgraded PortfolioView with toolbar sort/filter menus
- [ ] 06-03-PLAN.md — HoldingDetailView (unrealized P&L, per-asset transactions, watchlist toggle) + WatchlistView + HomeView Watchlist tab
- [ ] 06-04-PLAN.md — Human checkpoint: 16-step end-to-end portfolio UX verification

---

### Phase 7: Leaderboard System

**Goal**: Create competitive ranking to drive daily retention and social comparison.

**Depends on**: Phase 6

**Requirements**: LDB-01, LDB-02, LDB-03, LDB-04

**Success Criteria**:
  1. Leaderboard displays top 100 players ranked by total portfolio value (cash + asset values); user's rank is prominently shown
  2. Three division tiers visible: Rookie (<10 trades), Pro (10-50 trades), Expert (50+); users filtered by tier
  3. Leaderboard resets monthly on the 1st; previous month's "Hall of Fame" (all-time top 10) is preserved in separate all-time board
  4. User profile card shows rank, division, total trades, portfolio value, and best/worst performing asset
  5. Leaderboard updates every 5 minutes; user can manually refresh for latest rankings

**Plans**: 4 plans

Plans:
- [x] 07-01-PLAN.md — LeaderboardEntry + HallOfFameEntry @Models + LeaderboardSeeder (200 simulated players) + TradeSimApp schema
- [x] 07-02-PLAN.md — LeaderboardService (user entry upsert, monthly reset, price drift) + LeaderboardViewModel (ranking, filter, timer, profile card)
- [x] 07-03-PLAN.md — LeaderboardView (podium + list + pinned user rank + division filter) + UserProfileCardView + HallOfFameView + HomeView tab wiring
- [x] 07-04-PLAN.md — Human checkpoint: end-to-end leaderboard verification (all 12 checks approved 2026-03-13)

---

### Phase 8: Trading Experience

**Goal**: Complete trading interaction with confirmation UI, market-realistic order execution, and full trade history.

**Depends on**: Phase 3

**Requirements**: TRD-01, TRD-02, TRD-05

**Success Criteria**:
  1. Asset detail view shows: current price, 24h change (%), price chart (last 30 days if available), and holdings if owned
  2. Buy/sell flow: user enters quantity → sees order preview (total cost/proceeds, execution price, fees if any) → confirms → trade executes immediately at market price
  3. Trade confirmation screen shows: order type, asset, quantity, execution price, fees, new balance, and timestamp
  4. Transaction history tab shows all past trades (chronological, newest first) with timestamp, asset, quantity, price, P&L impact
  5. Trades execute at current market price at confirmation time (not delayed); user sees real-time price movement during order preview

**Plans**: 5 plans

Plans:
- [x] 08-01-PLAN.md — ChartPoint model + AssetCatalog (18 assets, 5 asset classes) + PriceHistoryService actor (CoinGecko/AV routing, 24h cache, mock fallback)
- [x] 08-02-PLAN.md — PriceChartView (Swift Charts, non-flat y-axis) + HoldingCardView + AssetListView (5 sections, search) + AssetDetailView
- [x] 08-03-PLAN.md — TradeSheetViewModel (TradeStep state machine, price lock, TradeReceipt) + TradeSheetView 3-step sheet + AssetDetailView wiring
- [x] 08-04-PLAN.md — TransactionHistoryView upgrade (All/Buy/Sell filter picker, P&L column, section header) + HomeView Markets tab at tag 2
- [x] 08-05-PLAN.md — Human checkpoint: end-to-end trading flow verification (all 14 checks approved 2026-03-14)

---

### Phase 9: Compliance & App Store

**Goal**: Meet App Store guidelines and regulatory requirements for financial simulation + rewarded ads.

**Depends on**: Phase 4, Phase 7

**Requirements**: CMP-01, CMP-02, CMP-03

**Success Criteria**:
  1. App displays prominent disclaimer on splash screen and home: "For entertainment only — not financial advice. No real money involved."
  2. Privacy Policy is in-app (Settings tab) and covers: guest mode data (local UUID), optional cloud sync plan, GDPR/CCPA rights, and ad consent
  3. AdMob consent flow integrates Google Consent SDK; users see privacy consent on first launch before any ads shown
  4. Odds table for spin wheel is visible (in Help section) with exact percentages; App Store description explicitly lists probabilities
  5. Age rating set to 12+ (no prohibited content); financial simulation classification provided to App Store; all compliance flags addressed before submission

**Plans**: TBD

---

### Phase 10: Polish & Launch Prep

**Goal**: Finalize UI/UX, fix edge cases, optimize performance, and prepare for App Store submission.

**Depends on**: Phase 9

**Requirements**: CMP-03, ONB-02

**Success Criteria**:
  1. App launches in < 2 seconds; portfolio view renders with 100+ holdings in < 500ms; leaderboard loads in < 1 second
  2. All screens handle edge cases: no network gracefully, API timeouts show cached data with badge, empty states have helpful messaging
  3. UI polish complete: colors consistent, fonts readable, buttons accessible (minimum 44pt tap target), dark mode fully supported
  4. Tutorial has been tested with 3+ users; completion rate > 80%; feedback incorporated (timing, clarity, pacing)
  5. All required App Store assets ready: app icons (all sizes), screenshots (all devices), app description, keywords, and metadata

**Plans**: 4 plans

Plans:
- [ ] 10-01-PLAN.md — ContentUnavailableView empty states (Portfolio, TransactionHistory, Watchlist, Markets) + dark mode hex color audit
- [ ] 10-02-PLAN.md — Tutorial step 3 loading guard + @AppStorage completion tracking + 44pt accessibility audit + CMP-03 PriceStatusBadge grep verification
- [ ] 10-03-PLAN.md — AppIcon asset catalog (single 1024x1024 slot) + screenshot capture script + App Store metadata document
- [ ] 10-04-PLAN.md — Human checkpoint: end-to-end launch readiness verification (7 steps)

---

---

### Phase 11: Bug Fixes

**Goal**: Fix spin wheel segment alignment and coin balance not updating after spin.

**Depends on**: Phase 10

**Requirements**: ADS-01, ADS-02

**Success Criteria**:
  1. Spin wheel arrow always points to the correct winning segment — no misalignment between visual result and reward
  2. Coin balance increases immediately after spin animation completes, matching the displayed reward amount
  3. Rewards are consistent: the segment the arrow lands on always matches coins awarded

**Plans**: 2 plans

Plans:
- [ ] 11-01-PLAN.md — Fix SpinService rotation angle formula (-90° canvas offset) + EarnCoinsView nil-user guard before spin
- [ ] 11-02-PLAN.md — Human checkpoint: spin wheel alignment and coin balance verification (3 spins)

---

### Phase 12: Advanced Charts & Indicators

**Goal**: Upgrade asset detail view with professional candlestick charts, 10 toggleable indicators, and 10 timeframes powered by Twelve Data API.

**Depends on**: Phase 11

**Requirements**: TRD-03, TRD-04

**Success Criteria**:
  1. Asset detail view shows candlestick chart (OHLCV) in TradingView dark theme
  2. User can switch between 10 timeframes: 1H, 4H, 1D, 1W, 1M, 3M, 1Y, 5Y, ALL, YTD
  3. User can toggle on/off any of 10 indicators: MA(20/50/200), EMA, RSI, MACD, Bollinger Bands, Volume, Stochastic, ATR, VWAP
  4. Twelve Data API provides OHLCV data for stocks/forex/gold/futures; CoinGecko for crypto
  5. Crosshair tooltip shows OHLCV values when user touches the chart

**Plans**: 4 plans

Plans:
- [x] 12-01-PLAN.md — OHLCVPoint model + ChartTimeframe/ChartIndicator enums + APIKeys.twelveData + TwelveDataService actor (OHLCV fetch, 1h cache, mock fallback)
- [x] 12-02-PLAN.md — IndicatorEngine (10 indicators, pure Swift) + PriceHistoryService fetchOHLCV routing + ChartViewModel @Observable @MainActor
- [x] 12-03-PLAN.md — CandlestickChartView (RectangleMark + chartXSelection) + TimeframeSelectorView + IndicatorToggleView + OHLCVTooltipView + AssetDetailView wiring
- [x] 12-04-PLAN.md — Human checkpoint: 12-step candlestick chart and indicators verification

---

### Phase 13: Advanced Trading Tools

**Goal**: Add professional order types and drawing tools for a full paper trading experience.

**Depends on**: Phase 12

**Requirements**: TRD-01, TRD-02, TRD-05

**Success Criteria**:
  1. User can place limit buy/sell orders at a target price; order auto-executes in background when price is reached
  2. User can place stop loss orders; triggers automatically when price drops below threshold
  3. User can set price alerts; push notification fires when asset crosses target price
  4. User can draw on chart: trendlines, horizontal support/resistance lines, Fibonacci retracement levels
  5. Active orders and alerts are visible in a dedicated "Orders & Alerts" panel per asset

**Plans**: 5 plans

Plans:
- [x] 13-01-PLAN.md — PendingOrder + PriceAlert SwiftData models + TradeSimApp schema registration
- [x] 13-02-PLAN.md — OrderService (auto-execute) + NotificationService (local push) + TradeSimApp wiring
- [x] 13-03-PLAN.md — ChartDrawingOverlayView (Canvas, trendline/S-R/Fibonacci) + ChartViewModel drawing state
- [x] 13-04-PLAN.md — PlaceOrderView + PriceAlertFormView + OrdersAlertsView + AssetDetailView wiring
- [x] 13-05-PLAN.md — Human checkpoint: 15-step end-to-end advanced trading tools verification (approved 2026-03-19)

---

## Progress Tracking

| Phase | Goal | Requirements | Plans Complete | Status | Completed |
|-------|------|--------------|-----------------|--------|-----------|
| 1 | Project Setup & Architecture | ONB-04, CMP-01 | 3/3 | Complete | 2026-03-08 |
| 2 | Core Data & Portfolio Engine | TRD-01, TRD-02, TRD-05, PRT-01, PRT-02, PRT-03, PRT-04 | 4/4 | Complete | 2026-03-08 |
| 3 | Market Data Integration | TRD-03, TRD-04, CMP-03 | 6/6 | Complete | 2026-03-08 |
| 4 | Monetization Loop | ADS-01, ADS-02, ADS-03, ADS-04, ONB-01 | 4/4 | Complete | 2026-03-08 |
| 5 | 4/4 | Complete   | 2026-03-08 | Planned | — |
| 6 | 4/4 | Complete   | 2026-03-09 | Not started | — |
| 7 | Leaderboard System | LDB-01, LDB-02, LDB-03, LDB-04 | 4/4 | Complete | 2026-03-13 |
| 8 | 4/5 | In Progress|  | Not started | — |
| 9 | 4/4 | Complete   | 2026-03-14 | Not started | — |
| 10 | 5/5 | Complete    | 2026-03-14 | Planned | — |
| 11 | 2/2 | Complete    | 2026-03-19 | Planned | — |
| 12 | Advanced Charts & Indicators | Complete    | 2026-03-19 | Planned | — |

---

## Requirement Mapping

### Coverage Summary

| Requirement Category | Count | Phases |
|---------------------|-------|--------|
| Onboarding (ONB) | 4 | 1, 4, 5 |
| Ads & Spin (ADS) | 4 | 4 |
| Trading (TRD) | 5 | 2, 3, 8 |
| Portfolio (PRT) | 5 | 2, 6 |
| Leaderboard (LDB) | 4 | 7 |
| Compliance (CMP) | 3 | 1, 9, 10 |
| **Total** | **25** | **100% mapped** |

### Detailed Mapping

| Requirement | Phase | Purpose |
|-------------|-------|---------|
| ONB-01 | 4 | Free first spin in monetization phase |
| ONB-02 | 5 | Interactive tutorial in onboarding |
| ONB-03 | 5 | Daily free spin in onboarding |
| ONB-04 | 1, 5 | Guest mode established in setup, completed in onboarding |
| ADS-01 | 4 | Rewarded ads in monetization |
| ADS-02 | 4 | Spin wheel probability in monetization |
| ADS-03 | 4, 9 | Odds display in monetization, compliance verification in phase 9 |
| ADS-04 | 4 | Daily ad cap in monetization |
| TRD-01 | 2 | Buy orders in core trading |
| TRD-02 | 2, 8 | Sell orders in core, UI in trading experience |
| TRD-03 | 3 | Market data API integration |
| TRD-04 | 3 | 5 asset classes in market data |
| TRD-05 | 2, 8 | Order execution in core and trading UI |
| PRT-01 | 6 | Holdings view in portfolio UX |
| PRT-02 | 6 | P&L display in portfolio UX |
| PRT-03 | 6 | Total portfolio value in portfolio UX |
| PRT-04 | 6 | Transaction history in portfolio UX |
| PRT-05 | 6 | Watchlist in portfolio UX |
| LDB-01 | 7 | Leaderboard ranking |
| LDB-02 | 7 | User rank display |
| LDB-03 | 7 | Monthly reset + all-time board |
| LDB-04 | 7 | Division tiers (Rookie/Pro/Expert) |
| CMP-01 | 1, 9 | Disclaimer established in setup, verified in compliance |
| CMP-02 | 9 | Privacy policy + AdMob consent |
| CMP-03 | 3, 10 | API error handling in market data, final compliance in launch prep |

---

## Milestone Breakdown

### Milestone 1: Khởi tạo (Foundation)
**Phases 1–3 | Goals: Core infrastructure, data models, trading engine, market data integration**

Establish the technical foundation: MVVM architecture, SwiftData persistence, trading logic, and real-time price fetching. Users can execute trades with accurate P&L tracking. APIs integrated with fallback handling. This milestone is sequential (each phase depends on the previous).

- Phase 1: Project scaffolding, data models, architectural guardrails
- Phase 2: Trading logic (buy/sell), portfolio calculations, persistence
- Phase 3: Market data APIs, price polling, caching, error handling

### Milestone 2: Làm đẹp (Polish/Build)
**Phases 4–8 | Goals: Full feature rollout, UX refinement, competitive features**

Build complete feature set: monetization loop (ads + spin wheel), onboarding tutorial, portfolio UX, leaderboard, and refined trading experience. Phases 4–8 can execute in parallel after foundation is complete. Each phase is independent feature work.

- Phase 4: AdMob + spin wheel (parallel OK)
- Phase 5: Onboarding tutorial (parallel OK)
- Phase 6: Portfolio views (depends on Phase 3 for live prices)
- Phase 7: Leaderboard system (parallel OK)
- Phase 8: Trading experience UI (depends on Phase 3 for live prices)

### Milestone 3: Execution (Optimize/Release)
**Phases 9–10 | Goals: Compliance, App Store readiness, launch polish**

Final compliance review, App Store guidelines compliance, performance optimization, and launch preparation. Sequential: Phase 9 establishes compliance requirements, Phase 10 polishes and prepares for submission.

- Phase 9: Disclaimers, privacy policy, AdMob consent, odds transparency, App Store classification
- Phase 10: Performance optimization, edge case handling, UI refinement, App Store submission prep

---

## Dependencies & Parallelization

**Foundation Chain** (Sequential):
Phase 1 → Phase 2 → Phase 3

**Feature Parallelization** (After Phase 3):
- Phase 4, 5, 7 can run in parallel (independent features)
- Phase 6 depends on Phase 3 (needs live prices)
- Phase 8 depends on Phase 3 (needs live prices)

**Compliance Sequential** (After Phase 8):
Phase 9 → Phase 10

**Recommended Execution Order**:
1. Phase 1, 2, 3 (sequential foundation)
2. Phase 4, 5, 7 (parallel), Phase 6, 8 (parallel, after Phase 3)
3. Phase 9, 10 (sequential compliance)

**Estimated Timeline**: 10–12 weeks (with parallel execution in Milestone 2)

---

*Roadmap created: 2026-03-06*
*Milestone structure: Khởi tạo → Làm đẹp → Execution*
*Depth: Comprehensive (10 phases)*
