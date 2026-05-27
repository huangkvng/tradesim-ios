# STATE: TradeSim Project

**Last Updated**: 2026-03-19T17:28:00Z
**Current Milestone**: Advanced Trading Tools
**Current Phase**: 13-advanced-trading-tools (COMPLETE — 5/5 plans done)
**Current Plan**: 13-05 complete — Human verification: all 15 checks approved, Phase 13 signed off
**Overall Progress**: Phase 13: 5 of 5 plans done — PHASE COMPLETE

---

## Project Reference

**Core Value**: Người dùng trải nghiệm giao dịch thật (lời/lỗ theo thị trường) bằng tiền ảo kiếm từ ads — không rủi ro, nhưng cảm giác thật, động lực quay lại hàng ngày.

**What Success Looks Like**: App ships with 25 v1 requirements across onboarding, monetization, trading, portfolio, leaderboard, and compliance. Users can trade real assets at real prices using virtual coins earned from ads. Retention loop: daily free spin → watch ads → trade → check leaderboard rank → return tomorrow.

**Key Constraints**:
- iOS native only (SwiftUI + Combine + SwiftData)
- Rewarded ads + spin wheel for monetization
- Real-time market data (Alpha Vantage + CoinGecko)
- App Store compliance (no gambling classification, virtual-only, 12+ rating)
- Guest mode (no account required for v1)

**Monetization**: Rewarded ads (Google AdMob); spin wheel with probability tiers (40%→100 coins, 35%→250, 20%→500, 4%→1K, 1%→5K jackpot)

---

## Current Position

| Item | Status |
|------|--------|
| **Milestone** | Advanced Trading Tools |
| **Phase** | 13-advanced-trading-tools (COMPLETE — 5/5 plans done) |
| **Plan** | 13-05 complete |
| **Overall Progress** | Phase 13: 5 of 5 plans done — PHASE COMPLETE |
| **Blocker** | None |

### Session Progress

**This Session**: Phase 13 Plan 13-05 complete — Human verification approved. All 15 end-to-end checks passed in iOS Simulator: limit orders auto-execute, stop loss fills at market price, price alert local push notification fires, all three drawing tools render, drawing mode and crosshair are mutually exclusive, existing trade flow unaffected. Phase 13 COMPLETE (5/5 plans).

Stopped at: Completed 13-05-PLAN.md

Completed tasks (Phase 13 Plan 05):
- Plan 13-05 Task 1: Human verification checkpoint — user approved all checks (no commit, verification only)

Completed tasks (Phase 13 Plan 04):
- Plan 13-04 Task 1: PlaceOrderView + PriceAlertFormView + OrdersAlertsViewModel + pbxproj registration (commit aeeb611)
- Plan 13-04 Task 2: OrdersAlertsView + AssetDetailView wiring (commit dc97639)

Completed tasks (Phase 13 Plan 02):
- Plan 13-02 Task 1: NotificationService + OrderService — UNUserNotificationCenter wrapper, checkOrders with limitBuy/limitSell/stopLoss logic, ordersDidChange notification (commit 3f6ae95)
- Plan 13-02 Task 2: Wire OrderService into TradeSimApp — @State properties, lazy init on onAppear, checkOrders on .active scenePhase, notificationService environment injection (commit adb6a80)

Completed tasks (Phase 12 Plan 04):
- Plan 12-04 Task 1: Human verification — approved 2026-03-18 (all 12 checks passed; Phase 12 complete)

Completed tasks (Phase 12 Plan 03):
- Plan 12-03 Task 1: CandlestickChartView + OHLCVTooltipView + TimeframeSelectorView + IndicatorToggleView + Color+Hex (commit 43f595a)
- Plan 12-03 Task 2: Wire CandlestickChartView into AssetDetailView (commit 769ade5)

Completed tasks (Phase 12 Plan 02):
- Plan 12-02 Task 1: IndicatorEngine struct — all 10 indicator computations (commit 6e6aaa6)
- Plan 12-02 Task 2: PriceHistoryService.fetchOHLCV routing + ChartViewModel (commit 52d207c)

Completed tasks (Phase 12 Plan 01):
- Plan 12-01 Task 1: OHLCVPoint, ChartTimeframe (10 cases), ChartIndicator (11 cases) models (commit fa167ac)
- Plan 12-01 Task 2: TwelveDataService actor + APIKeys.twelveData accessor + Info.plist TWELVE_DATA_API_KEY entry (commit 34c9c2b)

Completed tasks (Phase 8 Plan 04):
- Plan 08-04 Task 1: TransactionHistoryView — filter picker (All/Buy/Sell), section header, upgraded row layout with P&L column (commit 435b29b)
- Plan 08-04 Task 2: HomeView — Markets tab at tag 2, re-numbered subsequent tabs, updated Earn Coins references (commit 1719a38)

Completed tasks (Phase 8 Plan 03):
- Plan 08-03 Task 1: TradeSheetViewModel — TradeStep state machine, TradeReceipt, price lock invariant (commit a55f7f1)
- Plan 08-03 Task 2: TradeSheetView 3-step sheet + AssetDetailView wiring (commit 834bd3d)

Completed tasks (Phase 8 Plan 02):
- Plan 08-02 Task 1: PriceChartView + HoldingCardView components (commit b1bf811)
- Plan 08-02 Task 2: AssetListView + AssetDetailView + AssetItem Hashable (commit c2a3d25)

Completed tasks (Phase 8 Plan 01):
- Plan 08-01 Task 1: ChartPoint model + AssetCatalog (18 assets, 5 classes) (commit f25ad3a)
- Plan 08-01 Task 2: PriceHistoryService actor — CoinGecko/AV routing, 24h cache, mock fallback (commit 26f28d0)

Completed tasks (Phase 7 Plan 03):
- Plan 07-03 Task 1: 5 leaderboard views — LeaderboardView (actor bridge, @Query, pinned row, podium, Hall of Fame), PodiumView, RowView, ProfileCard, HallOfFameView (commit 3daf28b)
- Plan 07-03 Task 2: HomeView — LeaderboardView wired as tab 6 at tag 6 (commit 790239c)

Completed tasks (Phase 10 Plan 04):
- Plan 10-04 Task 1: Human verification — approved 2026-03-14 (all 8 steps passed; Phase 10 complete; TradeSim App Store submission-ready)

Completed tasks (Phase 10 Plan 03):
- Plan 10-03 Task 1: AppIcon Contents.json filename field added; README.md with icon requirements; Scripts/take_screenshots.sh (executable, iPhone 16 Pro Max, 7 screens) (commit 5002268 in TradeSim repo)
- Plan 10-03 Task 2: APP_STORE_METADATA.md authored — all fields within character limits, odds disclosure, entertainment-only disclaimer, Pre-Submission Checklist (commit 6c56cf4)

Completed tasks (Phase 10 Plan 02):
- Plan 10-02 Task 1: TutorialViewModel loading guard for chooseAsset step — isWaitingForMarketData, observeMarketDataReady(), tutorialCompletedCount; TutorialStepView ProgressView; HomeView + SettingsView updated (commit e44a718)
- Plan 10-02 Task 2: 44pt tap target audit (PortfolioView, AssetDetailView, TradeSheetView); PriceStatusBadge added to AssetDetailView (commit 0b29cd4)

Completed tasks (Phase 10 Plan 01):
- Plan 10-01 Task 1: PortfolioView and TransactionHistoryView ContentUnavailableView empty states confirmed (pre-existing correct implementations)
- Plan 10-01 Task 2: WatchlistView label updated to "Watchlist Empty"/star.slash; AssetListView confirmed; dark mode audit passed — 0 hex colors (commit 22dc3d2)

Completed tasks (Phase 9 Plan 04):
- Plan 09-04 Task 1: Human verification — approved 2026-03-14 (all 11 checks passed; Phase 9 complete)

Completed tasks (Phase 9 Plan 03):
- Plan 09-03 Task 1: SettingsView Privacy & Legal section — Privacy Policy (SFSafariViewController), Manage Ad Preferences (GDPR only), SafariView bridge struct (commit d4e3957)
- Plan 09-03 Task 2: DisclaimerBanner moved above TabView in HomeView — visible on all 8 tabs (commit baa38cf)
- Plan 09-03 Task 3: APP-STORE-CHECKLIST.md created — age rating, odds disclosure, pre-submission checklist (commit ea52118)
- Plan 09-03 Task 4: AssetListView CMP-03 cached badge — PriceStatusBadge + isUsingCachedData polling (commit fcb3b14)

Completed tasks (Phase 9 Plan 02):
- Plan 09-02 Task 1: TradeSimApp consent call moved to .task{}; afterOnboarding: true; GoogleMobileAds import removed (commit d5f4385)
- Plan 09-02 Task 2: AdService ownership doc comment; EarnCoinsView canShowAds gate + consent-pending caption + Preview fix (commit d20c4ea)

Completed tasks (Phase 9 Plan 01):
- Plan 09-01 Task 1: UMP SDK 3.0.0 SPM reference in project.pbxproj + NSUserTrackingUsageDescription in Info.plist (commit e988514)
- Plan 09-01 Task 2: ConsentManager.swift + PrivacyInfo.xcprivacy + TradeSimApp.swift consent gate (commit 2387d29)

Completed tasks (Phase 8 Plan 05):
- Plan 08-05 Task 1: Human verification — approved 2026-03-14 (all 14 checks passed; Phase 8 complete)

Completed tasks (Phase 7 Plan 04):
- Plan 07-04 Task 1: Human verification — approved 2026-03-13 (all 12 checks passed)

Completed tasks (Phase 7 Plan 02):
- Plan 07-02 Task 1: LeaderboardService — monthly reset, Hall of Fame snapshot, real-user update, simulated drift (commit 1c1e84b)
- Plan 07-02 Task 2: LeaderboardViewModel — @Observable sort/filter/5-min timer/profile card (commit 184a9bb)

Completed tasks (Phase 7 Plan 01):
- Plan 07-01 Task 1: LeaderboardEntry + HallOfFameEntry SwiftData models + Division enum (commit e244cdf)
- Plan 07-01 Task 2: LeaderboardSeeder service + TradeSimApp schema update (commit d597d2c)

Completed tasks (Phase 6 Plan 04):
- Plan 06-04 Task 1: Human verification — approved 2026-03-08 (all 16 checks passed)

Completed tasks (Phase 6 Plan 03):
- Plan 06-03 Task 1: HoldingDetailView with live P&L, per-asset transactions, watchlist toggle; PortfolioView NavigationLink update (commit 42f7903)
- Plan 06-03 Task 2: WatchlistView + WatchlistRow + WatchlistAddView + HomeView Watchlist tab (commit e21f0a9)

Completed tasks (Phase 6 Plan 02):
- Plan 06-02 Task 1: PortfolioSummaryCard + HoldingRow components + assetType filter bug fix (commit a60fd4e)
- Plan 06-02 Task 2: Upgraded PortfolioView with sort/filter toolbar menus + empty state (commit 3fd7b4c)

Completed tasks (Phase 6 Plan 01):
- Plan 06-01 Task 1: WatchlistItem model + AssetType CaseIterable + TradeSimApp schema (commit fc149c9)
- Plan 06-01 Task 2: PortfolioViewModel sort/filter/summary + WatchlistViewModel (commit d95853c)

Completed tasks (Phase 5 Plan 04):
- Plan 05-04 Task 1: Human verification — approved 2026-03-08 (all 5 test suites passed)

Completed tasks (Phase 5 Plan 03):
- Plan 05-03 Task 1: SettingsView + FreeSpinBannerView (commit 0285d49)
- Plan 05-03 Task 2: HomeView — 5-tab wiring + tutorial overlay + free spin banner + milestone toast (commit 2117cc6)

Completed tasks (Phase 5 Plan 02):
- Plan 05-02 Task 1: ZStack tutorial overlay UI — SpotlightOverlay, TutorialStepView, TutorialOverlayView (commit cb403aa)
- Plan 05-02 Task 2: TradingService first-trade detection — award 100 coins, post notification (commit 9e8d095)

Completed tasks (Phase 5 Plan 01):
- Plan 05-01 Task 1: TutorialViewModel state machine with UserDefaults backing (commit 10303a6)
- Plan 05-01 Task 2: AppRouter launch routing + TradeSimApp environment injection (commit 31721d4)

Completed tasks (Phase 4 Plan 04):
- Plan 04-04 Task 1: Setup — test AdMob unit ID confirmed, app launched in simulator (human-action)
- Plan 04-04 Task 2: Human verification — approved 2026-03-08 (all 8 checks passed)

Completed tasks (Phase 4 Plan 03):
- Plan 04-03 Task 1: SpinResultView (spring scale overlay, AudioServicesPlaySystemSound 1057) + OddsTableView (5-tier compliance table) (commit 2c74fef)
- Plan 04-03 Task 2: EarnCoinsView + AdViewControllerRepresentable + HomeView Tab 4 wiring (commit 344dd46)

Completed tasks (Phase 4 Plan 02):
- Plan 04-02 Task 1: SpinService (@Observable, cumulative probability, SpinRecord persistence, awardCoins) (commit 29f6ae6)
- Plan 04-02 Task 2: SpinWheelView (Canvas 5 segments, interpolatingSpring, pointer counter-rotation, onSpinComplete) (commit e4f7400)

Completed tasks (Phase 3 Plan 06):
- Plan 03-06 Task 1: API key config — human action (Config.xcconfig with real keys, wired to Xcode project)
- Plan 03-06 Task 2: Human verification — approved 2026-03-08 (all 5 checks passed)

Completed tasks (Phase 3 Plan 05):
- Plan 03-05 Task 1: PortfolioViewModel live price bridge + TradingService live lookup (commit 2c2dbca)
- Plan 03-05 Task 2: PriceStatusBadge (CMP-03) + scenePhase lifecycle in TradeSimApp (commit b5894d4)

Completed tasks (Phase 3 Plan 04):
- Plan 03-04 Task 1: MarketDataService.swift — actor with polling loop, provider orchestration, cache fallback (commit 7688a81)

Completed tasks (Phase 3 Plan 03):
- Plan 03-03 Task 1: FinnhubProvider.swift — futures proxy price fetching via Finnhub /quote endpoint (commit 6aa8604)

Completed tasks (Phase 3 Plan 01):
- Plan 03-01 Task 1: MarketPrice Codable + xcconfig + Info.plist + APIKeys.swift + .gitignore (commit c28a3f1)
- Plan 03-01 Task 2: MarketDataProvider protocol + MarketDataError enum + PriceCacheService (commit bc17ffd)

Completed tasks (Phase 2 full history):
- Plan 02-02 Task 1: PortfolioViewModel.swift (commit b974e5b / cbc7f1b)
- Plan 02-02 Task 2: PortfolioView.swift (commit 4bba6c6 / 1c9dbc9)
- Plan 02-03 Task 1: TransactionHistoryView.swift (commit c1b5f9f)
- Plan 02-03 Task 2: HomeView.swift updated to TabView (commit 4a8b632)
- Plan 02-04: Human verification checkpoint — approved

**Next**: Phase 4+ (Monetization, Onboarding, Portfolio UX, Leaderboard, Trading UI — parallelizable after Phase 3 complete).

---

## Roadmap Summary

**Total Phases**: 10
**Total Requirements**: 25 v1 requirements
**Requirement Coverage**: 25/25 (100%)
**Depth**: Comprehensive (8-12 phases range; using 10)

| Milestone | Phases | Goal | Status |
|-----------|--------|------|--------|
| Khởi tạo (Foundation) | 1-3 | Core infrastructure, trading engine, market data | Not started |
| Làm đẹp (Polish/Build) | 4-8 | Full features, UX, monetization, leaderboard | Not started |
| Execution (Optimize/Release) | 9-10 | Compliance, App Store prep, launch polish | Not started |

---

## Requirement Traceability

**Status**: All 25 v1 requirements mapped to exactly one phase (100% coverage).

| Category | Count | Phases | Coverage |
|----------|-------|--------|----------|
| Onboarding (ONB) | 4 | 1, 4, 5 | 100% |
| Ads & Spin (ADS) | 4 | 4 | 100% |
| Trading (TRD) | 5 | 2, 3, 8 | 100% |
| Portfolio (PRT) | 5 | 2, 6 | 100% |
| Leaderboard (LDB) | 4 | 7 | 100% |
| Compliance (CMP) | 3 | 1, 9, 10 | 100% |
| **Total** | **25** | **Phases 1-10** | **100%** |

---

## Key Decisions

| Decision | Rationale | Status |
|----------|-----------|--------|
| 10-phase structure across 3 user milestones | User specified: Khởi tạo → Làm đẹp → Execution; comprehensive depth allows 8-12 phases; 10 phases balance detail with coherence | MADE |
| Phase 1: Establish MVVM + data models first | Foundation must support all downstream phases; data models impact architecture decisions | MADE |
| Phase 2 & 3 sequential (data → market data) | Trading engine must exist before price integration; natural dependency | MADE |
| Phases 4-8 parallelizable after Phase 3 | Monetization, onboarding, portfolio UX, leaderboard, and trading UI are independent features; parallel execution saves weeks | MADE |
| Phase 9 & 10 sequential | Compliance must be established before launch polish; phase 10 depends on phase 9 guardrails | MADE |
| Guest mode in Phase 1/5, cloud sync deferred to v2 | Local-first reduces v1 complexity; cloud sync can be added post-launch without major rework | MADE |
| Leaderboard local-only in v1 | Cloud leaderboard adds backend/sync complexity; local version proves mechanic first | MADE |
| Transaction.type stored as String not enum | Avoids SwiftData schema migration friction when new transaction types are added in future phases | MADE |
| MarketPrice is a plain struct (not @Model) | Price data is transient — never persisted to disk; using @Model would cause accidental persistence of stale prices | MADE |
| User relationships deferred to Phase 2 | Avoids forward-reference complexity; Phase 2 adds ownerID on Holding/Transaction cleanly | MADE |
| GuestUserService as static struct methods | No instance state needed; static methods on struct simpler than class singleton for UserDefaults access | MADE |
| DisclaimerBanner uses Option A layout (VStack outside List) | Simpler than safeAreaInset; guaranteed above-fold without any scroll required; no layout ambiguity | MADE |
| MockHolding struct kept in HomeViewModel.swift | Temporary Phase 1 type; co-locating with its sole consumer avoids creating a file that will be deleted in Phase 2 | MADE |
| @State private var viewModel = HomeViewModel() | Correct ownership pattern for @Observable; @StateObject is for ObservableObject only and is not used anywhere | MADE |
| ownerID: String = "" default value on Holding/Transaction | Empty string default enables automatic SwiftData lightweight migration — no VersionedSchema or migration plan required | MADE |
| TradingService is plain class (not @Observable) | It is a service layer, not a ViewModel; @Observable would be incorrect; context injected via init(context: ModelContext) | MADE |
| sell() reads assetType to local var before context.delete(holding) | Prevents use-after-free on deleted SwiftData managed object when constructing the Transaction record | MADE |
| Double.rounded(to:) private extension scoped to TradingService.swift | Coin balance precision; private scope prevents conflict with future project-wide rounding utilities | MADE |
| PortfolioView uses init(tradingService:) with _viewModel = State(initialValue:) | @State with non-default-constructible value requires custom init; parent injects TradingService, child owns ViewModel | MADE |
| ownerID filter in computed var (.filter{}) not @Query predicate | Dynamic string in #Predicate requires macro interpolation complexity; .filter is simpler and correct for expected data volumes | MADE |
| Error alert on main PortfolioView body, not inside sheets | Single errorMessage binding covers all TradingError cases from both buy and sell sheets | MADE |
| Static DateFormatter on TransactionHistoryView (private static let) | Per-row DateFormatter allocation in SwiftUI List causes list perf degradation; static creates once and reuses across all rows | MADE |
| TradingService lazy-initialized in HomeView.onAppear | @Environment(\.modelContext) is not available at View init time; .onAppear fires after insertion into hierarchy; guard against re-init with if nil check | MADE |
| HomeView TabView with 3 tabs replaces single NavigationStack | Phase 2 success criteria requires Portfolio + History navigable from app; TabView is the correct iOS pattern for 3 peer screens | MADE |
| Phase 2 human verification: all 10 steps passed on first review | No gap closure required; trading engine, persistence, P&L, and UI all correct as built | MADE |
| Phase 3 human verification: all 5 checks passed on first review | Live prices, 5-asset-class coverage, stale-price badge, live-price trades, and lifecycle all confirmed working | MADE |
| MarketPrice conforms to both Identifiable and Codable | Identifiable for SwiftUI list diffing; Codable for PriceCacheService JSON serialization — both needed simultaneously | MADE |
| xcconfig API key injection pattern via Info.plist substitution | NEVER hardcode keys in source; Config.xcconfig gitignored, user fills real values post account setup; requires one manual Xcode step | MADE |
| PriceCacheService uses versioned cache key (tradesim.marketPriceCache.v1) | Bump to v2 if MarketPrice Codable shape changes to prevent JSONDecoder failures on existing user installs | MADE |
| MarketDataError.rateLimited covers both HTTP 429 and Alpha Vantage 200-OK rate limit responses | Alpha Vantage returns 200 OK with a rate limit message in body; single case handles both | MADE |
| FinnhubProvider iterates proxyMapping sequentially (not async parallel) | Finnhub free tier is 60 req/min; only 2 proxies in v1; sequential is safe and avoids 429 bursts | MADE |
| Result dict keys are internal futures symbols (OILFUT, SP500FUT), not ETF tickers (USO, SPY) | Contract with TradingService and all downstream consumers; ETF tickers are an implementation detail of FinnhubProvider only | MADE |
| CoinGeckoProvider fetches all 5 crypto assets in a single /simple/price call | Batch API supports comma-separated IDs; single call is sufficient for 30-second polling loop within 30 req/min Demo limit | MADE |
| AlphaVantageProvider fetches sequentially (not TaskGroup) | Prevents 5 req/min free tier burst; quotaExceeded throws immediately to stop remaining calls; other per-symbol errors log and continue | MADE |
| Alpha Vantage 200-OK quota body checked before Codable decode | Envelope decoded as [String:String] first — "Information"/"Note" key presence means quota hit; real typed decode only if no quota key found | MADE |
| CURRENCY_EXCHANGE_RATE returns no 24h change — dayChangePercent defaults to 0.0 for forex and gold | API limitation; acceptable for v1; can be enriched with a separate historical call in a future phase | MADE |
| FinnhubQuoteResponse defined as private struct in FinnhubProvider.swift | No need to expose Finnhub's wire format outside this provider; private scope prevents accidental cross-module leakage | MADE |
| c == 0 guard silently skips (no error thrown) | Zero is Finnhub's sentinel for 'no data available' (pre-market, weekends, invalid symbol); skipping is correct behavior — not an error condition | MADE |
| MarketDataService uses [any MarketDataProvider] (not bare protocol type) | Swift 6 requires explicit existential syntax; bare protocol as type annotation is a compiler error in Swift 6 strict concurrency | MADE |
| MarketDataService polling Task uses direct actor isolation (not [weak self]) | In a Swift actor, [weak self] in a Task causes optional chaining on every call and risks silently stopping the loop; actor isolation handles memory correctly without weak capture | MADE |
| pollingProviders = [CoinGeckoProvider, FinnhubProvider]; AlphaVantage is onDemandProvider only | Alpha Vantage 25 calls/day limit prohibits use in 30s polling loop; isolated to fetchOnDemand() called once at launch and on explicit user request | MADE |
| PortfolioViewModel marked @MainActor explicitly (not just implied via @Observable) | Needed for unambiguous await calls to MarketDataService actor; Swift 6 strict concurrency requires explicit @MainActor for classes that await actor methods | MADE |
| Actor-to-MainActor bridge uses 1-second polling interval (not 30s) | UI responsiveness requires fast bridge; underlying API refreshes every 30s but ViewModel should reflect new prices immediately when they arrive | MADE |
| PriceStatusBadge placed between summaryCard and holdingsList in VStack (above fold) | CMP-03 requires badge visible without scrolling; VStack placement between fixed card and List guarantees above-fold visibility | MADE |
| MarketDataService singleton owned by TradeSimApp as @State; passed as let through HomeView to PortfolioView | Single instance ownership in App struct; Views receive it as let (no ownership) to prevent duplicate instances and incorrect lifecycle | MADE |
| TradingService.mockPrices marked @available(*, deprecated) instead of deleted | Preserves backward compatibility for any existing unit tests referencing mockPrices; deprecation signals intent without breaking existing code | MADE |
| AdService uses withCheckedContinuation to bridge userDidEarnRewardHandler to async Bool | Only correct pattern for bridging AdMob v12 Obj-C callback to Swift async/await without races | MADE |
| Coins awarded by caller after presentAd() returns true — not inside AdService | Single-responsibility: AdService reports reward earned; game logic (coin award) belongs to caller | MADE |
| DailyAdTracker and DailyFreeSpinTracker are stateless Foundation-only structs | No UI binding needed; static methods on struct simpler than singleton/class for UserDefaults access | MADE |
| AdMob SDK v12 has no GAD-prefix types: MobileAds, RewardedAd, Request, FullScreenContentDelegate | v12 breaking change from v10; all old GADRewardedAd code will not compile | MADE |
| rewardedAdUnitID uses DEBUG/RELEASE #if conditional: DEBUG=test ID, RELEASE=xcconfig | Test ad unit IDs are Google-public and safe to compile; production IDs must never be hardcoded | MADE |
| Canvas (Option A) for SpinWheelView over ZStack-of-shapes | Single draw pass, no SwiftUI layout overhead for 5 segments; precise geometry control via radians | MADE |
| interpolatingSpring(stiffness:20, damping:10) with 2.5s completion delay | Low stiffness gives long deceleration tail matching physical wheel feel; settles cleanly without excessive bounce | MADE |
| Pointer counter-rotates at -rotationAngle with matching spring | ZStack rotationEffect applies to all children; equal negative rotation keeps pointer visually fixed throughout animation | MADE |
| SpinTier.segmentIndex is ground truth for angle mapping | segmentCenter = index * 72 + 36; angle = 1800 + (360 - segmentCenter) + ±10° jitter; winner fixed before angle computed | MADE |
| SpinResultView presented as half-sheet (.fraction(0.5)) not fullscreen overlay | More native iOS pattern; avoids managing custom dismiss gestures; presentationDetents is correct SwiftUI modal approach | MADE |
| awardCoins() called at reward (before spin animation completes) | Coins credited when earned, not after 2.5s animation; feels more satisfying and is logically correct | MADE |
| Static displayTiers array in EarnCoinsView (not from SpinService instance) | SpinWheelView only needs tier labels for rendering; creating ModelContext-dependent service just for display is unnecessary | MADE |
| AdViewControllerRepresentable uses DispatchQueue.main.async for UIViewController binding | Avoids "modifying state during SwiftUI view update" warning; async defers binding assignment to after the update pass | MADE |
| AudioServicesPlaySystemSound(1057) for SpinResultView coin sound | System sound 1057 = payment_success.caf; no AVAudioPlayer overhead; code comment notes 1025 as fallback if 1057 silent on device | MADE |
| Phase 4 human verification approved on first review | All 8 checklist items passed: ad flow, spin animation, celebration overlay, daily cap, free spin, odds table, persistence, crash resilience — no gap closure required | MADE |
| Phase 5 human verification approved on first review | All 5 test suites passed: new install tutorial flow, skip behavior, Settings restart, free spin banner, 100-coin milestone one-time guard — no gap closure required | MADE |
| No @AppStorage inside @Observable (TutorialViewModel) | @AppStorage and @Observable macros conflict — both rewrite stored property accessors. UserDefaults.standard used directly in all @Observable ViewModels. @AppStorage reserved for View structs only | MADE |
| AppRouter is launch-routing only; TutorialViewModel drives live tutorial state | AppRouter.currentRoute determines initial screen at launch. After launch, TutorialViewModel.shouldShowTutorial drives overlay visibility. AppRouter is not a live proxy for tutorial step state | MADE |
| restart() preserves hasCompletedFirstTrade (milestone reward is permanent) | First-trade 100-coin reward cannot be farmed by restarting tutorial. restart() resets step/completed/skipped but not hasCompletedFirstTrade | MADE |
| UIScreen.main.bounds accepted for approximate spotlight positioning | UIScreen.main deprecated in iOS 16+ but acceptable for tutorial-only approximate tab bar CGRect; GeometryReader alternative adds complexity not justified | MADE |
| First-trade milestone block placed after context.save() with flag-first guard order | Database committed before awarding; read flag → set flag → award coins → notify is most defensive order preventing double-award even if award throws | MADE |
| Settings added as 5th tab (tag 4), not replacing existing structure | Plan described a 3-tab structure but existing app had 4 tabs; all tabs preserved and Settings appended to avoid removing functionality | MADE |
| SettingsView hosts its own TutorialOverlayView overlay | Restart Tutorial takes effect immediately without navigating back to HomeView; local showTutorialOverlay state + onChange(tutorialVM.shouldShowTutorial) for dismissal | MADE |
| FreeSpinBanner onSpinNow uses selectedTab=3 for Earn Coins | Plan specified index 2 but existing tab structure has Earn Coins at index 3 (Home=0, Portfolio=1, History=2, EarnCoins=3, Settings=4) | MADE |
| WatchlistItem uses ownerID String matching (no @Relationship) | Consistent with Holding/Transaction pattern; avoids relationship cascade complexity | MADE |
| assetType stored as String on WatchlistItem | Prevents schema migration if AssetType enum gains new cases in future phases | MADE |
| displayedHoldings encapsulates sort+filter in PortfolioViewModel | Keeps View code thin; ViewModel owns display logic per MVVM pattern | MADE |
| SortOrder as nested enum inside PortfolioViewModel | Avoids polluting global namespace; logically owned by PortfolioViewModel | MADE |
| PortfolioSummaryCard placed outside List in VStack | Always visible during scroll and with 0 holdings; summary card is never replaced by empty state | MADE |
| HoldingRow accepts currentPrice as Optional Double | nil renders —— placeholder for price, position value, and P&L; avoids showing 0 for unloaded prices | MADE |
| NavigationLink destination is placeholder text in PortfolioView | HoldingDetailView is Plan 06-03 scope; placeholder prevents compile error | MADE |
| Empty state CTA posts Notification 'navigateToTrading' | PortfolioView has no tab binding; Phase 8 will wire full tab navigation from the notification | MADE |
| HoldingDetailView uses 1s Task polling loop for live price (not watchlistVM.prices delegation) | Matches exact Pitfall 6 mitigation from research; watchlistVM is separate concern; direct polling is simpler and correct | MADE |
| WatchlistAddView created as separate file alongside WatchlistView | Plan implied inline sheet content but full struct definition benefits from file separation; consistent with project pattern of one-type-per-file | MADE |
| Watchlist tab added at tag 5 (after Settings at tag 4) | Preserves existing tab indexes 0-4 including FreeSpinBanner selectedTab=3 reference; appending avoids any breaking change | MADE |
| Phase 6 human verification approved on first review | All 16 checklist items passed: portfolio summary card, holdings list with sort/filter, loading placeholders, empty state, HoldingDetailView with live P&L, transaction history, watchlist add/remove, swipe-to-delete, empty watchlist state, + add sheet, tab bar — no gap closure required | MADE |
| Division tier computed (not stored) on LeaderboardEntry | Computed var from tradeCount prevents stale tier data; avoids SchemaVersion bump if tier thresholds change | MADE |
| LeaderboardSeeder idempotency via UserDefaults flag 'leaderboard_seeded' | Simple boolean flag; no @Query overhead at app launch; safe to call repeatedly on every launch | MADE |
| Guaranteed tier distribution in LeaderboardSeeder (67/67/66) | Pre-bucket then shuffle ensures all three filter tiers are always populated from day one; prevents empty-state in tier-filter UI | MADE |
| UserDefaults date written FIRST in resetIfNeeded (07-02) | Write guard before snapshot work prevents double-fire if resetIfNeeded is called multiple times in same session before context.save() completes | MADE |
| Division filter applied after top-100 slice (07-02) | userRank reflects global standing (before filter); filteredEntries is only the display-scoped list — rank 42 globally stays 42 even when viewing Pro division | MADE |
| LeaderboardView bridges actor prices via 5-second Task polling loop (07-03) | MarketDataService is a Swift actor — synchronous access from View is a compile error; 5-second Task { @MainActor in } loop (same pattern as PortfolioViewModel.startObservingPrices) bridges [String: MarketPrice] to @State [String: Double] | MADE |
| LeaderboardView filters holdings to ownerID == guestID before ViewModel (07-03) | Prevents simulated player holdings from polluting real user portfolio value calculation | MADE |
| Transaction @Query in LeaderboardView for accurate trade count (07-03) | transactions.filter { $0.ownerID == guestID }.count is more accurate than holdings-count proxy; @Query in View struct (not ViewModel) per SwiftData pattern | MADE |
| Phase 7 human verification approved on first review (07-04) | All 12 checks passed: tab navigation, ranked list 200+ entries, top-3 podium, user row pinning, division tier filter, Hall of Fame modal, pull-to-refresh drift, portfolio value sync, crash-free tab switching | MADE |
| PriceHistoryService is an actor (not @Observable class) for Swift 6 strict concurrency | ViewModel bridges via await on @MainActor; same pattern as MarketDataService and LeaderboardService | MADE |
| AssetCatalog is a caseless enum namespace (08-01) | Consistent with APIKeys.swift pattern; prevents accidental instantiation; static-only API | MADE |
| isIndicative flag on ChartPoint drives "Indicative" badge in PriceChartView (08-01) | Gold/futures always indicative; API fallbacks also indicative; single Bool on model avoids separate type | MADE |
| generateMockHistory uses symbol-hash-seeded LCG for deterministic ±2% random walk (08-01) | Same symbol always returns same chart shape across calls; no dependency on system RNG state | MADE |
| AssetItem gained Hashable + Equatable conformances (08-02) | NavigationLink(value:) requires Hashable; auto-synthesized from stored properties (all String or String raw value enum); no behavior change | MADE |
| PriceChartView applies .chartYScale(domain: .automatic(includesZero: false)) | Prevents flat-line rendering on large-value assets (BTC at $45K); without this, the daily range variation is invisible relative to zero baseline | MADE |
| Two .task {} modifiers in AssetDetailView (chart fetch + live price poll) | Swift allows multiple .task modifiers; each runs as an independent structured concurrency task tied to view lifecycle | MADE |
| Wave 3 stub sheet in AssetDetailView uses Text + presentationDetents([.medium]) | 08-03 replaces only sheet content; showTradeSheet state, Buy/Sell buttons, and .sheet modifier remain unchanged | MADE |
| TradeSheetViewModel marked @MainActor (08-03) | Consistent with PortfolioViewModel pattern; required for Swift 6 strict concurrency when awaiting MarketDataService actor methods | MADE |
| stopPolling() called BEFORE lockedPrice capture in confirmTrade() (08-03) | Prevents stale previewPrice from racing with the fresh actor read; ensures TRD-05 price-lock correctness | MADE |
| TradingService created in TradeSheetView.onAppear from modelContext (08-03) | @Environment(\.modelContext) unavailable at View init time; same pattern as HomeView TradingService lazy init | MADE |
| hasInsufficientFunds/canProceedFromQuantity are methods taking User parameter (08-03) | Avoids storing User reference in ViewModel; User is @Query-derived in View and passed at call site | MADE |
| Markets tab uses AssetListView directly (no extra NavigationStack wrapper) (08-04) | AssetListView already owns its NavigationStack internally; double-wrapping causes nested nav bars and broken back-button behavior | MADE |
| TransactionHistoryView filter uses in-memory .filter on myTransactions (not @Query predicate) (08-04) | simpler and correct for expected data volumes; @Query predicate for String matching requires macro interpolation complexity | MADE |
| Earn Coins tab shifted from tag 3 to tag 4 after Markets tab insertion at tag 2 (08-04) | All onSpinNow and homeTab shortcut references updated; FreeSpinBanner selectedTab=3 corrected to selectedTab=4 | MADE |
| Phase 8 human verification approved on first review (08-05) | All 14 checks passed: build, Markets tab, 18-asset list, search, PriceChartView non-flat line, Indicative badge, 3-step trade sheet, price lock invariant, "Updating every 5s" badge, confirmation receipt, HoldingCardView, P&L history, All/Buy/Sell filter, coin balance updates — no gap closure required | MADE |
| UMP SDK handles ATT (IDFA prompt) internally — do NOT add AppTrackingTransparency separately (09-01) | Adding ATT framework alongside UMP causes double ATT prompts; UMP console controls IDFA message display | MADE |
| ConsentManager afterOnboarding gate reads tutorialCompleted OR tutorialSkipped flags (09-01) | Avoids ATT prompt before user sees app value; Phase 5 sets these flags when tutorial completes or user skips | MADE |
| PrivacyInfo.xcprivacy NSPrivacyTracking=true (09-01) | AdMob uses IDFA for cross-app tracking; required for accurate App Store privacy nutrition label | MADE |
| Consent call moved to .task{} with afterOnboarding: true (09-02) | UMP SDK handles EEA geography transparently; .task{} ties lifetime to view lifecycle and is cleaner structured concurrency than Task{} inside .onAppear | MADE |
| GoogleMobileAds import removed from TradeSimApp (09-02) | No direct AdMob types used in App entry point after ConsentManager owns initialization; reduces surface area for accidental start() calls | MADE |
| EarnCoinsView Watch Ad button disabled on !canShowAds before !canWatchAd check (09-02) | Consent gate is checked first; informational caption educates user on why ads are unavailable without showing a confusing empty ad state | MADE |
| DisclaimerBanner moved above TabView (not inside homeTab) (09-03) | CMP-01 requires permanent visibility on every tab; placing inside homeTab made it invisible on Portfolio, Markets, etc.; outer VStack wrapping entire TabView is the correct layout | MADE |
| SafariView UIViewControllerRepresentable defined in SettingsView.swift (not separate file) (09-03) | Only one consumer in the entire app; creating a separate file for a 5-line bridge struct is unnecessary overhead | MADE |
| AssetListView polls isUsingCachedData and cacheTimestamp in same 1-second loop as prices (09-03) | No additional Task or observation mechanism needed; actor isolation makes await calls safe; matches existing pattern in the same method | MADE |
| ContentUnavailableView is the standard empty state for all iOS 17+ data screens (10-01) | Handles dark mode, Dynamic Type, and localization automatically; no custom EmptyStateView needed; three-parameter init for simple cases, trailing closure form for action buttons | MADE |
| TutorialViewModel init requires MarketDataService (10-02) | Loading guard on chooseAsset step checks prices.isEmpty; injection is cleaner than global access; HomeView + SettingsView both have the shared instance available | MADE |
| advance() is @MainActor; marketDataPriceKeys Set<String> bridged on 1-second polling loop (10-02) | Allows hasPrices check synchronously without await inside advance(); consistent with MainActor pattern used by PortfolioViewModel.startObservingPrices | MADE |
| PriceStatusBadge added to AssetDetailView above price chart (10-02) | AssetDetailView was the one missing CMP-03 screen; bridged via same 1-second polling task that already runs for currentPrice — no extra overhead | MADE |
| Primary App Store category: Games > Simulation over Finance > Financial (10-03) | Finance category risks stricter gambling classification scrutiny; Games > Simulation better fits entertainment-only framing with virtual-coin mechanics | MADE |
| AppIcon Contents.json already had single-image universal format; only filename field was added (10-03) | Xcode project creation had already adopted Xcode 14+ format; no full replacement needed — only missing filename field AppIcon-1024.png | MADE |
| TradeSimUITests added as UI test bundle type, not unit test (10-05) | XCTApplicationLaunchMetric only available in UI test targets (com.apple.product-type.bundle.ui-testing); unit test targets cannot launch the app for measurement | MADE |
| PortfolioView @Query sort confirmed sufficient; in-memory ownerID filter preserved (10-05) | @Query has purchaseDate sort (no unsorted table scan); ownerID filter in computed var is the established architecture decision for v1 data volumes | MADE |
| canvasCenter = index * 72° - 90° + 36° replaces segmentCenter in SpinService.spin() (11-01) | SpinWheelView canvas draws each segment starting at i*72° - 90°; old formula ignored the -90° offset producing consistent 90° misalignment between pointer and awarded segment | MADE |
| TwelveDataService always reverses API response (.reversed()) after decode (12-01) | Twelve Data time_series returns values newest-first; IndicatorEngine and chart rendering require chronological ascending order | MADE |
| TwelveDataService cache key is symbol:rawValue (e.g. AAPL:1D) (12-01) | Prevents cross-timeframe collisions when same symbol is fetched at different timeframes in same session | MADE |
| ChartIndicator has 11 cases including vwap (12-01) | Plan done criteria specified count == 11; vwap is a price-chart overlay indicator and correctly included | MADE |
| OHLCVPoint replaces ChartPoint for candlestick rendering; ChartPoint remains for legacy line chart fallback (12-01) | Separate types prevent breaking existing PriceChartView while enabling new CandlestickChartView with full OHLCV data | MADE |
| guard let user = currentUser placed BEFORE spin() in both EarnCoinsView handlers (11-01) | Placing guard after spin() allowed SpinRecord to be persisted without a coin award when @Query hadn't resolved yet at cold start; guard before spin() aborts the entire flow, no SpinRecord created | MADE |
| markFreeSpinUsed() and hasFreeSpinToday = false moved after guard in handleFreeSpin() (11-01) | Free spin should only be consumed when the user record is confirmed present; moving tracker calls after guard prevents consuming the free spin when coin award would silently fail | MADE |
| CandlestickChartView uses single Chart block for price + all overlays (12-03) | Adding a second Chart block for MA/EMA overlays would desync X axes between price and indicators; all marks in one Chart ensures alignment | MADE |
| Oscillator panel shows only first active oscillator (12-03) | Swift Charts does not support multiple Y-axis domains; showing all simultaneously would require complex positioned sub-views not justified for v1 | MADE |
| Color+Hex.swift placed in Views/Extensions/ with double-quoted pbxproj name/path (12-03) | + character in filename breaks old-style plist parser; quoting required; narrowly scoped to Views since only chart components use it | MADE |
| .task(id: chartViewModel.selectedTimeframe) drives automatic chart reload on timeframe change (12-03) | id: parameter causes Swift to cancel + re-run the task whenever selectedTimeframe changes; cleaner than onChange+explicit reload call | MADE |
| Phase 12 human verification approved on first review (12-04) | All 12 checks passed: dark theme candlestick render (stocks + crypto), 10 timeframes, 10 indicators (overlays + oscillator panels), crosshair OHLCV tooltip, no crash on rapid switching, forex/gold/futures load, trade flow unaffected — no gap closure required | MADE |
| String-backed enum pattern for PendingOrder/PriceAlert (13-01) | Never store Swift enums directly as @Model properties on iOS 17 — silent persistence failure risk; computed enum accessors wrap String stored properties | MADE |
| PendingOrder + PriceAlert use implicit lightweight SwiftData migration (13-01) | Adding new @Model classes requires no VersionedSchema or SchemaMigrationPlan per WWDC23 guidance | MADE |
| Canvas overlay in ZStack over CandlestickChartView for drawing tools (13-03) | Avoids modifying Swift Charts internals; transparent overlay captures gestures only when isDrawingMode is true | MADE |
| Normalized CGPoint (0...1) for DrawingAnnotation storage (13-03) | Resolution independent; works across device sizes without recalculation | MADE |
| Drawing annotations are session-transient @State only, not @Model (13-03) | Cleared in loadChart on timeframe change; no SwiftData persistence for v1 per plan specification | MADE |
| Crosshair mutual exclusion: toggleDrawingMode() sets selectedCandle = nil (13-03) | Existing nil-guard in CandlestickChartView suppresses RuleMark/OHLCVTooltipView without restructuring chart | MADE |

---

## Performance Metrics

| Metric | Target | Status |
|--------|--------|--------|
| Phases planned | 10 | ✓ Complete |
| Requirements mapped | 25/25 | ✓ 100% coverage |
| Success criteria per phase | 2-5 | ✓ Average 4.2 per phase |
| Orphaned requirements | 0 | ✓ None |
| Dependency conflicts | 0 | ✓ None |
| Estimated total time (parallel) | 10-12 weeks | — |
| 03-03 duration | ~2 min | 1 task, 1 file created |
| 03-04 duration | ~2 min | 1 task, 1 file created |
| 03-05 duration | ~5 min | 2 tasks, 6 files modified/created |
| 04-01 duration | ~4 min | 2 tasks, 7 files modified/created |
| 04-02 duration | ~2 min | 2 tasks, 2 files created |
| 04-03 duration | ~3 min | 2 tasks, 5 files created/modified |
| 04-04 duration | ~2 min | 2 tasks, 0 files (verification only) |
| 05-01 duration | ~2 min | 2 tasks, 3 files created/modified |
| 05-02 duration | ~2 min | 2 tasks, 4 files created/modified |
| 05-03 duration | ~2 min | 2 tasks, 3 files created/modified |

---
| Phase 05-onboarding-tutorial P04 | ~5min | 1 tasks | 0 files |
| Phase 06-portfolio-ux P01 | ~2min | 2 tasks | 5 files |
| Phase 06-portfolio-ux P02 | 8 | 2 tasks | 4 files |
| Phase 06-portfolio-ux P03 | ~3min | 2 tasks | 6 files |
| Phase 06-portfolio-ux P04 | ~5min | 1 task | 0 files |
| Phase 07-leaderboard-system P01 | ~16min | 2 tasks | 4 files |
| Phase 07-leaderboard-system P02 | ~2min | 2 tasks | 2 files |
| Phase 07-leaderboard-system P02 | 2min | 2 tasks | 2 files |
| Phase 07-leaderboard-system P03 | ~10min | 2 tasks | 6 files |
| Phase 07-leaderboard-system P04 | ~5min | 1 task | 0 files |
| Phase 08-trading-experience P01 | 8 | 2 tasks | 3 files |
| Phase 08-trading-experience P02 | ~3min | 2 tasks | 5 files |
| Phase 08-trading-experience P03 | ~2min | 2 tasks | 3 files |
| Phase 08-trading-experience P03 | 2 | 2 tasks | 3 files |
| Phase 08-trading-experience P04 | ~3min | 2 tasks | 2 files |
| Phase 08-trading-experience P04 | ~3min | 2 tasks | 2 files |
| Phase 08-trading-experience P05 | ~5min | 1 task | 0 files |
| Phase 09-compliance-app-store P01 | 13 | 2 tasks | 5 files |
| Phase 09-compliance-app-store P02 | 5 | 2 tasks | 3 files |
| Phase 09-compliance-app-store P03 | 8min | 4 tasks | 4 files |
| Phase 09-compliance-app-store P03 | 8min | 4 tasks | 4 files |
| Phase 09-compliance-app-store P04 | 5 | 1 tasks | 0 files |
| Phase 10-polish-launch-prep P01 | 8 | 2 tasks | 4 files |
| Phase 10-polish-launch-prep P02 | 6 | 2 tasks | 8 files |
| Phase 10-polish-launch-prep P03 | ~5min | 2 tasks | 4 files |
| Phase 10-polish-launch-prep P05 | 3min | 2 tasks | 2 files |
| Phase 10 P05 | 3min | 2 tasks | 2 files |
| Phase 10-polish-launch-prep P04 | 5min | 1 task | 0 files |
| Phase 10-polish-launch-prep P04 | 5 | 1 tasks | 0 files |
| Phase 11-bug-fixes P01 | 3min | 2 tasks | 2 files |
| Phase 11-bug-fixes P01 | 3 | 2 tasks | 2 files |
| Phase 11-bug-fixes P02 | ~5min | 1 task | 0 files |
| Phase 11-bug-fixes P02 | 5 | 1 tasks | 0 files |
| Phase 12-advanced-charts-indicators P01 | 5min | 2 tasks | 7 files |
| Phase 12-advanced-charts-indicators P02 | 4min | 2 tasks | 3 files |
| Phase 12-advanced-charts-indicators P03 | 15min | 2 tasks | 6 files |
| Phase 12-advanced-charts-indicators P04 | 5min | 1 task | 0 files |
| Phase 13-advanced-trading-tools P01 | 15 | 2 tasks | 4 files |
| Phase 13-advanced-trading-tools P04 | 5 | 2 tasks | 6 files |
| Phase 13-advanced-trading-tools P05 | 5 | 1 tasks | 0 files |

## Accumulated Context

### Architecture Decisions

- **Framework**: SwiftUI + Combine (MVVM) + SwiftData
- **Networking**: URLSession + async/await; no third-party dependencies
- **Data Persistence**: SwiftData primary; Core Data fallback for iOS 16
- **Market Data**: Alpha Vantage (primary) + CoinGecko (crypto fallback)
- **Monetization**: Google Mobile Ads (AdMob) + probability-tiered spin wheel
- **Polling Strategy**: 30-second intervals for market data (not WebSocket to save battery)
- **Leaderboard**: Local-only in v1; cloud sync deferred to v2

### API Strategy

- **Free Tier First**: Alpha Vantage 25 calls/day, CoinGecko unlimited
- **Caching**: Aggressive price caching to stay under API limits
- **Fallback**: Show cached prices with timestamp badge if API fails
- **Cost Control**: Budget alert at $100/month; scale strategy if cost rises

### Risk Mitigation

| Risk | Mitigation | Phase |
|------|-----------|-------|
| App Store gambling classification | Show odds explicitly, label "Entertainment only," virtual-only, age 12+ | 1, 9 |
| API cost explosion | Free tiers first, aggressive caching, budget monitoring | 3 |
| Day-7 retention cliff | Daily free spin (no ad required), coins from trading profit, emergency ads | 4, 5 |
| API outage / single point of failure | 2 providers, cached data with timestamp, graceful error handling | 3 |
| Onboarding churn (50% drop-off) | Interactive tutorial <3 min, free spin immediate, milestone rewards | 5 |

### Open Questions (Resolved)

- **Cloud sync strategy**: Deferred to v2 (Phase 10 post-launch)
- **Leaderboard scope**: Local in v1, cloud-backed in v2
- **Market data API failure mode**: Show stale prices (permissive); block only if data > 1 hour old
- **Asset class priority**: All 5 types in v1 (Crypto, Gold, Stocks, Forex, Futures)
- **Onboarding flow**: 5 interactive steps, <3 minutes completion target

---

## Blockers & Todos

### Active Blockers

None — roadmap complete and ready for user approval.

### Upcoming Todos (Post-Approval)

- [ ] User reviews and approves roadmap (or provides revision feedback)
- [ ] Phase 1 planning begins: identify tasks, create plan breakdown
- [ ] Confirm iOS target version (17+ for SwiftData, or iOS 16 with Core Data fallback)
- [ ] Decide on primary market data provider (Alpha Vantage vs. Polygon.io)
- [ ] Set up Xcode project structure and GitHub repo

---

## Session Continuity

**Session Start**: Roadmap creation initialized
**Files Created**:
- ROADMAP.md (10 phases, 25 requirements, 100% coverage)
- STATE.md (project memory, decisions, context)

**Files Updated**:
- REQUIREMENTS.md (traceability section with phase mappings)

**Handoff**: User approval of roadmap structure; then proceed to `/gsd:plan-phase 1` for Phase 1 detailed planning.

---

## Quick Reference

**Active Phase Goals** (in order):
1. Phase 1: MVVM foundation + data models
2. Phase 2: Trading engine + persistence
3. Phase 3: Market data APIs
4. (Phases 4-8 parallel after Phase 3)
5. Phase 9: Compliance review
6. Phase 10: Launch prep

**Key Timelines**:
- Foundation (Phases 1-3): 4-6 weeks
- Features (Phases 4-8): 6-8 weeks (parallel)
- Launch (Phases 9-10): 2-3 weeks
- **Total**: 10-12 weeks

**Contacts & Resources**:
- iOS APIs: SwiftUI, Combine, SwiftData, URLSession
- Market Data: Alpha Vantage (free tier), CoinGecko (free tier)
- Ads: Google Mobile Ads SDK (AdMob)
- Research: See /Users/huangkang/.planning/research/SUMMARY.md for architecture and pitfall details

---

*State initialized: 2026-03-06*
*Milestone: Khởi tạo (Foundation)*
*Next: Roadmap approval and Phase 1 planning*
