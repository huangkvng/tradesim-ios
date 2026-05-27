# Phase 8: Trading Experience - Research

**Researched:** 2026-03-07
**Domain:** SwiftUI Charts, multi-step sheet flows, live price polling during order preview, price-lock at confirmation, AssetListView, TransactionHistoryView upgrade
**Confidence:** HIGH (Swift Charts — Apple official docs; sheet/navigation patterns — Apple docs; API historical data — verified against live endpoints in Phase 3 research)

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| TRD-01 | User buys assets using coins (all 5 asset classes) | TradingService.buy() already built in Phase 2; Phase 8 builds the complete buy UI flow: AssetListView → AssetDetailView → BuySheet (quantity → preview → confirm) |
| TRD-02 | User sells assets to get coins back (profit/loss at market price) | TradingService.sell() already built in Phase 2; Phase 8 builds SellSheet with same multi-step flow; sell from HoldingDetailView or AssetDetailView |
| TRD-05 | Trades execute at current market price at confirmation time | Price captured at exact moment "Confirm" button is tapped — not at sheet-open time or preview-refresh time; implementation pattern documented below |
</phase_requirements>

---

## Summary

Phase 8 is primarily a UI-composition phase. The underlying trading engine (`TradingService.buy()`, `TradingService.sell()`) and live market data (`MarketDataService`) are already built in Phases 2 and 3. Phase 8 assembles the complete trading interaction: browsing all tradeable assets, viewing an asset's detail page with a price chart, entering a trade through a multi-step sheet flow, and reviewing a trade confirmation screen.

The two hardest technical problems in this phase are (1) building a SwiftUI Charts line chart for 30-day price history without a third-party library, and (2) correctly locking the execution price at the exact moment the user taps "Confirm" — not the price shown in the order preview, which may be seconds stale. Both are solvable with native iOS 17 APIs, but require careful implementation to avoid subtle race conditions.

Alpha Vantage TIME_SERIES_DAILY (free tier: 25 calls/day) can provide 30-day historical data for stocks and forex, but burns the daily quota fast. CoinGecko's `/coins/{id}/market_chart` endpoint provides 30-day crypto history for free. For v1, the practical strategy is: fetch historical data once on `AssetDetailView` appear, cache it in-memory for the session, and fall back to synthetic mock data (linear interpolation between today's price and 30 days ago) if the API quota is exhausted. The mock fallback is acceptable because the chart is for visual context, not for trading decisions.

**Primary recommendation:** Build AssetDetailView as a NavigationStack destination receiving a symbol/assetType. Use `Chart` from Swift Charts for the 30-day line chart with mock data fallback. Build buy/sell as a single multi-step `sheet` with an internal enum-driven state machine (`.quantityInput` → `.orderPreview` → `.confirmation`). Lock price at Confirm tap by capturing `marketDataService.prices[symbol]?.currentPrice` at that exact moment inside the `TradingService.buy()` / `TradingService.sell()` call.

---

## Standard Stack

### Core (all existing — no new dependencies)
| Component | Version | Purpose | Notes |
|-----------|---------|---------|-------|
| Swift Charts | iOS 16+ (built-in) | 30-day price history line chart in AssetDetailView | No SPM package — part of Xcode/iOS SDK; import Charts |
| SwiftUI sheet | iOS 17+ | Multi-step buy/sell flow | Use single .sheet with internal NavigationStack for step progression |
| MarketDataService | Phase 3 | Live price in AssetDetailView + price lock at confirmation | Already built; Phase 8 adds faster polling during order preview |
| TradingService | Phase 2 | Execute buy/sell at locked price | Already built; Phase 8 calls it from the confirmation step |
| SwiftData @Query | iOS 17+ | TransactionHistoryView: all trades newest-first | Already established in Phase 2/6 |

### No new SPM packages required
Phase 8 uses only built-in iOS frameworks. The constraint "no third-party charting libraries" is satisfied by Swift Charts (built-in since iOS 16).

**Installation:**
```
No new packages. Add `import Charts` to AssetDetailView.swift.
```

---

## Architecture Patterns

### Recommended File Structure
```
TradeSim/
├── Views/
│   ├── Trading/
│   │   ├── AssetListView.swift          # NEW: browse all tradeable assets by class
│   │   ├── AssetDetailView.swift        # NEW: price chart + holdings card + buy/sell button
│   │   ├── TradingSheetView.swift       # NEW: multi-step buy/sell sheet (quantity → preview → confirm)
│   │   ├── OrderPreviewView.swift       # NEW: sub-view within TradingSheetView
│   │   ├── TradeConfirmationView.swift  # NEW: post-trade success screen
│   │   └── PriceChartView.swift         # NEW: Swift Charts line chart (30-day)
│   └── Portfolio/
│       └── TransactionHistoryView.swift # UPGRADE: add P&L impact column, asset filter
├── ViewModels/
│   ├── AssetListViewModel.swift         # NEW: all tradeable assets, grouped by AssetType
│   └── AssetDetailViewModel.swift       # NEW: historical price fetch, live price, order state
└── Services/
    └── PriceHistoryService.swift        # NEW: fetch 30-day historical data; mock fallback
```

### Pattern 1: AssetListView — Browsing All 5 Asset Classes

**What:** A static (or nearly static) list of all tradeable assets, grouped by AssetType. Tapping an asset navigates to AssetDetailView.
**When to use:** Entry point for discovering assets to trade (separate from portfolio which shows owned assets).

The asset catalog is a hardcoded in-app list — v1 does not allow arbitrary symbol search. Phase 3 established the specific symbols covered:

| AssetType | Symbols |
|-----------|---------|
| Crypto | BTC, ETH, SOL, BNB, XRP |
| Gold | XAU (Gold), XAG (Silver) |
| Stocks | AAPL, TSLA, GOOGL, MSFT, AMZM |
| Forex | EUR/USD, USD/JPY, GBP/USD |
| Futures | USO (Oil proxy), SPY (S&P500 proxy), UNG (Natural Gas proxy) |

```swift
// AssetListViewModel.swift
struct TradableAsset: Identifiable {
    let id: String        // same as symbol
    let symbol: String
    let name: String
    let assetType: AssetType
}

@Observable
@MainActor
class AssetListViewModel {
    let assets: [TradableAsset] = TradableAsset.catalog  // static list

    func assets(for type: AssetType) -> [TradableAsset] {
        assets.filter { $0.assetType == type }
    }

    var groupedAssets: [(AssetType, [TradableAsset])] {
        AssetType.allCases.map { type in
            (type, assets(for: type))
        }
    }
}
```

```swift
// AssetListView.swift
struct AssetListView: View {
    @State private var viewModel = AssetListViewModel()
    let prices: [String: MarketPrice]   // from PortfolioViewModel or environment

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.groupedAssets, id: \.0) { type, assets in
                    Section(type.rawValue) {
                        ForEach(assets) { asset in
                            NavigationLink {
                                AssetDetailView(asset: asset, prices: prices)
                            } label: {
                                AssetRow(asset: asset, price: prices[asset.symbol])
                            }
                        }
                    }
                }
            }
            .navigationTitle("Markets")
            .searchable(text: $viewModel.searchQuery)  // optional search
        }
    }
}
```

### Pattern 2: AssetDetailView — Price Chart + Holdings Card + Trade Button

**What:** Shows current price, 24h change, 30-day price chart, current holdings (if owned), and a "Buy" / "Sell" button that opens the trading sheet.

```swift
// AssetDetailView.swift
struct AssetDetailView: View {
    let asset: TradableAsset
    let prices: [String: MarketPrice]

    @State private var detailVM: AssetDetailViewModel
    @State private var showTradingSheet = false
    @State private var tradeMode: TradeMode = .buy   // buy or sell

    // Holdings for this asset (from @Query)
    @Query private var holdings: [Holding]

    init(asset: TradableAsset, prices: [String: MarketPrice], ownerID: String) {
        self.asset = asset
        self.prices = prices
        _detailVM = State(wrappedValue: AssetDetailViewModel(asset: asset))
        _holdings = Query(
            filter: #Predicate<Holding> { $0.assetSymbol == asset.symbol && $0.ownerID == ownerID }
        )
    }

    var currentHolding: Holding? { holdings.first }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Current price + 24h change
                PriceHeaderView(asset: asset, marketPrice: prices[asset.symbol])

                // 30-day price chart
                PriceChartView(history: detailVM.priceHistory, currentPrice: prices[asset.symbol]?.currentPrice)

                // Holdings card (shown only if user owns this asset)
                if let holding = currentHolding {
                    HoldingCardView(holding: holding, currentPrice: prices[asset.symbol]?.currentPrice ?? holding.purchasePrice)
                }

                // Buy / Sell buttons
                HStack {
                    Button("Buy") {
                        tradeMode = .buy
                        showTradingSheet = true
                    }
                    .buttonStyle(.borderedProminent)

                    if currentHolding != nil {
                        Button("Sell") {
                            tradeMode = .sell
                            showTradingSheet = true
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding()
            }
        }
        .navigationTitle(asset.name)
        .task { await detailVM.loadPriceHistory() }
        .sheet(isPresented: $showTradingSheet) {
            TradingSheetView(asset: asset, mode: tradeMode, holding: currentHolding)
        }
    }
}
```

### Pattern 3: Multi-Step Trading Sheet (TRD-01, TRD-02, TRD-05)

**What:** A `.sheet` presentation containing an internal state machine that progresses through three steps: quantity input → order preview → trade confirmation.

**Critical design:** The sheet uses a single `NavigationStack` internally with programmatic navigation driven by an enum state. This is simpler than nested sheets and avoids iOS sheet stacking issues.

```swift
// TradingSheetView.swift
enum TradingStep {
    case quantityInput
    case orderPreview(quantity: Double, previewPrice: Double)
    case confirmation(executedTransaction: Transaction)
}

@Observable
@MainActor
class TradingSheetViewModel {
    var step: TradingStep = .quantityInput
    var quantity: String = ""
    var isLoading: Bool = false
    var errorMessage: String? = nil

    // Live price updated every 5 seconds during preview (faster than background 30s)
    var livePrice: Double = 0.0
    private var previewPollingTask: Task<Void, Never>?

    let asset: TradableAsset
    let mode: TradeMode
    let marketDataService: MarketDataService
    let tradingService: TradingService

    func startPreviewPolling() {
        previewPollingTask?.cancel()
        previewPollingTask = Task { @MainActor in
            repeat {
                livePrice = await marketDataService.prices[asset.symbol]?.currentPrice ?? livePrice
                try? await Task.sleep(for: .seconds(5))  // 5s polling during preview
            } while !Task.isCancelled
        }
    }

    func stopPreviewPolling() {
        previewPollingTask?.cancel()
        previewPollingTask = nil
    }

    // CRITICAL: Price lock at confirmation moment (TRD-05)
    func confirmTrade(ownerID: String) async {
        isLoading = true
        defer { isLoading = false }

        // Capture price at THIS exact moment — do NOT use previewPrice from .orderPreview step
        let executionPrice = await marketDataService.prices[asset.symbol]?.currentPrice ?? livePrice
        guard executionPrice > 0 else {
            errorMessage = "Cannot execute: no live price available"
            return
        }

        guard let qty = Double(quantity), qty > 0 else {
            errorMessage = "Invalid quantity"
            return
        }

        do {
            let transaction: Transaction
            if mode == .buy {
                transaction = try tradingService.buy(
                    symbol: asset.symbol,
                    assetType: asset.assetType,
                    quantity: qty,
                    price: executionPrice,  // locked at this moment
                    ownerID: ownerID
                )
            } else {
                transaction = try tradingService.sell(
                    symbol: asset.symbol,
                    quantity: qty,
                    price: executionPrice,  // locked at this moment
                    ownerID: ownerID
                )
            }
            step = .confirmation(executedTransaction: transaction)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
```

```swift
struct TradingSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var vm: TradingSheetViewModel

    var body: some View {
        NavigationStack {
            Group {
                switch vm.step {
                case .quantityInput:
                    QuantityInputView(vm: vm)
                case .orderPreview(let qty, let price):
                    OrderPreviewView(vm: vm, quantity: qty, previewPrice: price)
                        .onAppear { vm.startPreviewPolling() }
                        .onDisappear { vm.stopPreviewPolling() }
                case .confirmation(let tx):
                    TradeConfirmationView(transaction: tx, onDone: { dismiss() })
                }
            }
            .navigationTitle(vm.mode == .buy ? "Buy \(vm.asset.symbol)" : "Sell \(vm.asset.symbol)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if case .confirmation = vm.step { EmptyView() } else {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
    }
}
```

### Pattern 4: Order Preview with Live Price Updating

**What:** During the preview step, the price shown to the user updates every 5 seconds (faster than the background 30s MarketDataService polling). This satisfies "live price visible during order preview" from the success criteria.

**Key principle:** The preview price shown is for UX only — it does NOT become the execution price. The execution price is always captured fresh at Confirm tap.

```swift
// OrderPreviewView.swift
struct OrderPreviewView: View {
    @Bindable var vm: TradingSheetViewModel
    let quantity: Double
    let previewPrice: Double   // initial price when preview opened

    var estimatedTotal: Double {
        vm.livePrice * quantity   // updates as livePrice polls
    }

    var body: some View {
        List {
            Section("Order Details") {
                LabeledContent("Type", value: vm.mode == .buy ? "Market Buy" : "Market Sell")
                LabeledContent("Asset", value: vm.asset.symbol)
                LabeledContent("Quantity", value: String(format: "%.4f", quantity))
                LabeledContent("Live Price") {
                    HStack {
                        Text(String(format: "%.2f", vm.livePrice))
                        Image(systemName: "arrow.clockwise")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                LabeledContent(vm.mode == .buy ? "Estimated Cost" : "Estimated Proceeds",
                               value: String(format: "%.2f coins", estimatedTotal))
                LabeledContent("Fees", value: "No fees")
            }
            Section {
                Text("Execution price will be locked at the live market price when you tap Confirm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        Button("Confirm \(vm.mode == .buy ? "Buy" : "Sell")") {
            Task { await vm.confirmTrade(ownerID: ownerID) }
        }
        .buttonStyle(.borderedProminent)
        .disabled(vm.isLoading)
        .padding()
    }
}
```

### Pattern 5: Swift Charts — 30-Day Price History Line Chart

**What:** A line chart showing historical price over the last 30 days. Uses `Chart` from the built-in Swift Charts framework (iOS 16+). No third-party library.

```swift
// PriceChartView.swift
import Charts

struct PriceDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let price: Double
}

struct PriceChartView: View {
    let history: [PriceDataPoint]   // 30 data points (one per day)
    let currentPrice: Double?

    var body: some View {
        Chart(history) { point in
            LineMark(
                x: .value("Date", point.date),
                y: .value("Price", point.price)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(chartColor)

            AreaMark(
                x: .value("Date", point.date),
                yStart: .value("Min", minPrice),
                yEnd: .value("Price", point.price)
            )
            .foregroundStyle(chartColor.opacity(0.1))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { value in
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing)
        }
        .frame(height: 180)
        .padding(.horizontal)
    }

    private var chartColor: Color {
        guard let first = history.first, let last = history.last else { return .blue }
        return last.price >= first.price ? .green : .red
    }

    private var minPrice: Double {
        history.map(\.price).min() ?? 0
    }
}
```

**Source:** Apple Developer Documentation — Swift Charts `LineMark`, `AreaMark`: https://developer.apple.com/documentation/charts/linemarks

### Pattern 6: Historical Price Data Strategy

**What:** Fetching 30-day price history for the price chart. Strategy depends on asset type and API tier.

**CoinGecko (crypto) — FREE, verified endpoint:**
```
GET https://api.coingecko.com/api/v3/coins/{id}/market_chart?vs_currency=usd&days=30&interval=daily
```
Response: `{ "prices": [[timestamp_ms, price], ...] }` — 30 daily data points.
This is on the free/demo CoinGecko tier. Confirmed available on Demo plan.

**Alpha Vantage TIME_SERIES_DAILY (stocks/forex) — burns quota:**
```
GET https://www.alphavantage.co/query?function=TIME_SERIES_DAILY&symbol={SYMBOL}&outputsize=compact&apikey={KEY}
```
`outputsize=compact` returns last 100 days. **Each call costs 1 of 25 daily API calls.** Strategy: fetch once when AssetDetailView appears, cache in-memory for the session. Do NOT re-fetch on subsequent navigation to the same asset.

**Mock fallback (all asset types):**
When API quota is exhausted or historical data unavailable, generate synthetic 30-day history using linear interpolation with noise:
```swift
// PriceHistoryService.swift
static func mockHistory(currentPrice: Double, days: Int = 30) -> [PriceDataPoint] {
    let now = Date()
    let startPrice = currentPrice * Double.random(in: 0.85...1.15)  // ±15% 30 days ago
    return (0..<days).map { daysAgo in
        let date = Calendar.current.date(byAdding: .day, value: -(days - daysAgo), to: now)!
        let t = Double(daysAgo) / Double(days)
        let interpolated = startPrice + (currentPrice - startPrice) * t
        let noise = interpolated * Double.random(in: -0.02...0.02)  // ±2% daily noise
        return PriceDataPoint(date: date, price: interpolated + noise)
    }
}
```

**Disclosure:** When showing mock history, display a subtle badge: "Chart: indicative data" to maintain transparency consistent with the entertainment-only framing.

**Source (CoinGecko market_chart):** https://docs.coingecko.com/reference/coins-id-market-chart

### Pattern 7: TradeConfirmationView (Success Screen)

**What:** Post-trade confirmation screen showing all order details. Displayed after successful execution.

```swift
// TradeConfirmationView.swift
struct TradeConfirmationView: View {
    let transaction: Transaction
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.green)

            Text(transaction.type == "buy" ? "Order Executed" : "Sale Complete")
                .font(.title2.bold())

            List {
                LabeledContent("Type", value: transaction.type.capitalized)
                LabeledContent("Asset", value: transaction.assetSymbol)
                LabeledContent("Quantity", value: String(format: "%.4f", transaction.quantity))
                LabeledContent("Execution Price", value: String(format: "%.2f", transaction.price))
                LabeledContent("Total", value: String(format: "%.2f coins", transaction.quantity * transaction.price))
                LabeledContent("Fees", value: "No fees")
                LabeledContent("Time", value: transaction.executedAt, format: .dateTime)
                if let pnl = transaction.pnl, transaction.type == "sell" {
                    LabeledContent("P&L") {
                        Text(String(format: "%+.2f", pnl))
                            .foregroundStyle(pnl >= 0 ? .green : .red)
                    }
                }
            }
            .listStyle(.insetGrouped)

            Button("Done") { onDone() }
                .buttonStyle(.borderedProminent)
                .padding()
        }
    }
}
```

### Pattern 8: TransactionHistoryView Upgrade

**What:** The existing Phase 2 TransactionHistoryView gets upgraded with a P&L impact column and better row formatting. Phase 6's `HoldingDetailView` already shows per-asset history; Phase 8 upgrades the global history tab.

```swift
// TransactionHistoryView.swift — upgraded from Phase 2
struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(transaction.assetSymbol).font(.headline)
                    Text(transaction.type.uppercased())
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(transaction.type == "buy" ? Color.blue.opacity(0.15) : Color.orange.opacity(0.15))
                        .foregroundStyle(transaction.type == "buy" ? .blue : .orange)
                        .clipShape(Capsule())
                }
                Text(transaction.executedAt, format: .dateTime.month().day().hour().minute())
                    .font(.caption).foregroundStyle(.secondary)
                Text(String(format: "%.4f @ %.2f", transaction.quantity, transaction.price))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                let total = transaction.quantity * transaction.price
                Text(String(format: "%.0f coins", total))
                    .font(.body)
                if let pnl = transaction.pnl, transaction.type == "sell" {
                    Text(String(format: "%+.2f", pnl))
                        .font(.caption.bold())
                        .foregroundStyle(pnl >= 0 ? .green : .red)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
```

### Anti-Patterns to Avoid

- **Using previewPrice as executionPrice:** The price shown in order preview is for UX only. Always capture a fresh price from `MarketDataService` at Confirm tap. Never re-use the price calculated when the preview step opened.
- **Fetching TIME_SERIES_DAILY on a timer:** Costs 1 of 25 daily Alpha Vantage calls per fetch. Fetch once on `AssetDetailView.task {}`, cache in `AssetDetailViewModel`, do not re-fetch on re-appear.
- **Nested sheets (.sheet inside .sheet):** iOS has stacking limitations with nested sheets. Use a single sheet with internal `NavigationStack` and enum-driven step progression instead.
- **Chart with zero data points:** `Chart([])` renders an empty frame without error but looks broken. Always ensure at least the mock fallback is provided when `priceHistory.isEmpty`.
- **Passing currentPrice as a static Double to TradingSheetView:** Price will be stale by the time user reaches Confirm. TradingSheetView must reference MarketDataService directly (or via PortfolioViewModel) to get a fresh price at confirm time.
- **Selling without checking owned quantity:** TradingService.sell() already guards this (Phase 2), but the sell UI should also show the user their current quantity and disable "Confirm" if requested quantity exceeds owned quantity.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Price history line chart | Custom UIKit canvas drawing | Swift Charts `LineMark` + `AreaMark` | Built-in iOS 16+; handles axis formatting, animations, accessibility; zero maintenance |
| Historical price data (crypto) | Scraping or custom aggregation | CoinGecko `/coins/{id}/market_chart?days=30` | Free, reliable, 30 daily data points in one call |
| Multi-step form navigation in sheet | Multiple .sheet presentations stacked | Single .sheet + NavigationStack + enum state machine | iOS stacking limits; single sheet is simpler and avoids dismissal state bugs |
| Live price refresh in order preview | Combine Timer.publish or NotificationCenter | Task.sleep polling Task inside TradingSheetViewModel | Structured concurrency; cancellable; no RunLoop dependency |
| Trade execution lock | Optimistic locking, timestamps | Capture `marketDataService.prices[symbol]` at exact Confirm button action | Simple, correct; actor isolation ensures serial access to prices dict |

**Key insight:** This phase requires zero new network infrastructure and zero third-party libraries. Everything is UI composition over the Phase 2-3 foundation.

---

## Common Pitfalls

### Pitfall 1: Price Lock Race Condition
**What goes wrong:** `confirmTrade()` uses the `previewPrice` stored in the `.orderPreview` enum case, which was captured when the user advanced from quantity input. By the time they tap Confirm (potentially minutes later), this price is stale. The trade executes at a price the user no longer sees.
**Why it happens:** Developer stores price in the navigation state rather than fetching fresh at confirmation.
**How to avoid:** In `TradingSheetViewModel.confirmTrade()`, always do `let executionPrice = await marketDataService.prices[asset.symbol]?.currentPrice`. The Phase 3 MarketDataService actor ensures serial access — this is safe.
**Warning signs:** Test with a simulated price change between preview and confirm; if execution price equals preview price from 30s ago, the bug is present.

### Pitfall 2: Alpha Vantage Quota Exhausted by Chart Fetches
**What goes wrong:** User browses 3 stock assets in AssetDetailView. Each visit fetches TIME_SERIES_DAILY. After 8 visits (25 calls / 3 chart + 5 live price = varies), Alpha Vantage returns the `"Information"` quota error as a 200 OK JSON body. Chart shows empty.
**Why it happens:** Historical fetch is triggered on every AssetDetailView appear without caching.
**How to avoid:** Cache `[String: [PriceDataPoint]]` in-memory in `AssetDetailViewModel` or a shared `PriceHistoryService`. Fetch only if cache is empty or older than 24 hours. Fall back to mock data when `"Information"` key is detected in response.
**Warning signs:** Chart goes blank mid-session; API response contains `"Information": "Thank you for using Alpha Vantage..."`.

### Pitfall 3: Swift Charts Empty State Crash/Blank
**What goes wrong:** `Chart(history)` where `history = []` renders nothing but no error is thrown. User sees empty grey box.
**Why it happens:** Chart requires at least 1 data point to draw anything. During async load, history is empty until the fetch completes.
**How to avoid:** Show a `ProgressView` while `detailVM.isLoadingHistory == true`. Once loading completes, provide at minimum the mock fallback — never pass empty `history` to `PriceChartView`.

### Pitfall 4: Sell Quantity Validation Missing in UI
**What goes wrong:** User types a sell quantity greater than their holding. `TradingService.sell()` throws an error, but the error surfaces only after tapping Confirm — bad UX.
**Why it happens:** Validation is only at the service layer.
**How to avoid:** In `QuantityInputView` for sell mode, show the owned quantity and disable "Preview Order" if `Double(quantity) ?? 0 > holding.quantity`. Surface the error inline before the user reaches the preview step.

### Pitfall 5: Nested Sheet Presentation Bug
**What goes wrong:** Developer uses `.sheet { .sheet { } }` for the multi-step flow. On iOS 16/17 with multiple presented sheets, dismissing inner sheet sometimes dismisses both. State gets corrupted.
**Why it happens:** SwiftUI sheet stacking behavior changed across OS versions; nested sheets are officially supported but fragile.
**How to avoid:** Use a single `.sheet(isPresented:)` containing a `NavigationStack` with enum-driven view switching. `NavigationStack` handles back navigation internally; `dismiss()` only closes the single outer sheet when done.

### Pitfall 6: Live Price Not Visible During Preview (Requirement Violation)
**What goes wrong:** Order preview shows price from when preview was opened (static). The success criterion requires "live price visible during order preview."
**Why it happens:** `TradingSheetViewModel.livePrice` is set once at preview entry and not polled.
**How to avoid:** Call `vm.startPreviewPolling()` in `.onAppear` of `OrderPreviewView`. Poll every 5 seconds (not 30s) — the user is actively deciding to trade, so stale price here causes real UX damage. Cancel polling in `.onDisappear`.

### Pitfall 7: CoinGecko Historical Data Timestamp Format
**What goes wrong:** CoinGecko `/market_chart` returns timestamps as milliseconds since epoch (Unix ms), not seconds. `Date(timeIntervalSince1970:)` with a millisecond value produces dates ~50 years in the future.
**Why it happens:** CoinGecko uses ms timestamps; Swift `Date(timeIntervalSince1970:)` expects seconds.
**How to avoid:**
```swift
// Correct: divide by 1000
let date = Date(timeIntervalSince1970: timestampMs / 1000.0)
```
Always divide CoinGecko timestamps by 1000 before constructing `Date`.

---

## Code Examples

### Swift Charts line chart with real data (verified API pattern)
```swift
// Source: Apple Developer Documentation — Swift Charts
// https://developer.apple.com/documentation/charts
import Charts

Chart(history) { point in
    LineMark(
        x: .value("Date", point.date, unit: .day),
        y: .value("Price", point.price)
    )
    .interpolationMethod(.catmullRom)
}
.chartYScale(domain: .automatic(includesZero: false))  // don't force Y axis to start at 0
.frame(height: 180)
```

**Critical:** `.chartYScale(domain: .automatic(includesZero: false))` — without this, a chart of prices between $80K-$90K (BTC) will show as a flat line because the Y axis starts at 0.

### CoinGecko 30-day market chart fetch (verified endpoint format)
```swift
// Source: CoinGecko API v3 — https://docs.coingecko.com/reference/coins-id-market-chart
func fetchCryptoHistory(coinGeckoID: String, apiKey: String) async throws -> [PriceDataPoint] {
    var components = URLComponents(string: "https://api.coingecko.com/api/v3/coins/\(coinGeckoID)/market_chart")!
    components.queryItems = [
        URLQueryItem(name: "vs_currency", value: "usd"),
        URLQueryItem(name: "days", value: "30"),
        URLQueryItem(name: "interval", value: "daily"),
        URLQueryItem(name: "x_cg_demo_api_key", value: apiKey)
    ]
    let (data, _) = try await URLSession.shared.data(from: components.url!)

    struct Response: Codable {
        let prices: [[Double]]  // [[timestamp_ms, price], ...]
    }
    let decoded = try JSONDecoder().decode(Response.self, from: data)
    return decoded.prices.map { pair in
        PriceDataPoint(
            date: Date(timeIntervalSince1970: pair[0] / 1000.0),  // ms → seconds
            price: pair[1]
        )
    }
}
```

### Alpha Vantage TIME_SERIES_DAILY (30-day historical for stocks)
```swift
// Source: Alpha Vantage Documentation — https://www.alphavantage.co/documentation/
func fetchStockHistory(symbol: String, apiKey: String) async throws -> [PriceDataPoint] {
    var components = URLComponents(string: "https://www.alphavantage.co/query")!
    components.queryItems = [
        URLQueryItem(name: "function", value: "TIME_SERIES_DAILY"),
        URLQueryItem(name: "symbol", value: symbol),
        URLQueryItem(name: "outputsize", value: "compact"),  // last 100 days
        URLQueryItem(name: "apikey", value: apiKey)
    ]
    let (data, _) = try await URLSession.shared.data(from: components.url!)

    // Check for rate limit (200 OK with "Information" key)
    if let envelope = try? JSONDecoder().decode([String: String].self, from: data),
       envelope["Information"] != nil || envelope["Note"] != nil {
        throw MarketDataError.rateLimited  // caller uses mock fallback
    }

    struct DailyResponse: Codable {
        let timeSeries: [String: DayData]
        enum CodingKeys: String, CodingKey {
            case timeSeries = "Time Series (Daily)"
        }
    }
    struct DayData: Codable {
        let close: String
        enum CodingKeys: String, CodingKey { case close = "4. close" }
    }

    let decoded = try JSONDecoder().decode(DailyResponse.self, from: data)
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"

    return decoded.timeSeries.compactMap { dateStr, day -> PriceDataPoint? in
        guard let date = formatter.date(from: dateStr),
              let price = Double(day.close) else { return nil }
        return PriceDataPoint(date: date, price: price)
    }
    .sorted { $0.date < $1.date }
    .suffix(30)  // last 30 days only
    .map { $0 }
}
```

### Price lock at confirmation (TRD-05 — verified pattern)
```swift
// In TradingSheetViewModel.confirmTrade()
// Price is captured at the exact moment of this function call — NOT from stored preview state
let executionPrice = await marketDataService.prices[asset.symbol]?.currentPrice ?? livePrice
let transaction = try tradingService.buy(
    symbol: asset.symbol,
    assetType: asset.assetType,
    quantity: parsedQuantity,
    price: executionPrice,  // fresh price from actor at this instant
    ownerID: ownerID
)
```

---

## State of the Art

| Old Approach | Current Approach | Impact |
|--------------|------------------|--------|
| Third-party charts (Charts.swift, DGCharts) | Swift Charts (built-in iOS 16+) | Zero dependency; native animations; accessibility built in |
| Multiple nested .sheet presentations | Single .sheet + NavigationStack + enum state | Avoids iOS sheet stacking bugs; simpler dismissal |
| Static price in order preview | 5-second polling task during preview | User sees live movement during decision — increases confidence in execution price |
| Execution at preview price | Price captured at Confirm tap | Accurate market-price execution per TRD-05 |

**Deprecated/outdated:**
- `Charts` SPM package (DGCharts/danielgindi): Do not use — project constraint prohibits third-party charting. Swift Charts covers all v1 needs.
- `NavigationView` in sheet: Use `NavigationStack`. Already established.

---

## Open Questions

1. **Alpha Vantage historical data for Forex (TIME_SERIES_DAILY for EURUSD)**
   - What we know: Alpha Vantage's `TIME_SERIES_DAILY` works for stock symbols. Forex historical data uses `FX_DAILY` function instead.
   - What's unclear: Whether `FX_DAILY` is on the free tier and whether it also counts toward the 25 calls/day.
   - Recommendation: Use `FX_DAILY` endpoint for forex historical. If it hits quota, fall back to mock history immediately. `FX_DAILY` format: `function=FX_DAILY&from_symbol=EUR&to_symbol=USD`. Treat as untested until Phase 8 implementation — the mock fallback makes this non-blocking.

2. **Gold and Futures historical data**
   - What we know: Alpha Vantage does not have a dedicated gold TIME_SERIES. The `CURRENCY_EXCHANGE_RATE` endpoint used in Phase 3 gives only the current price. Finnhub quote endpoint also only gives current price.
   - What's unclear: Whether there's a free source for 30-day XAU/USD daily closes.
   - Recommendation: Use mock history for Gold and Futures in v1. The chart for these asset types shows "indicative data" badge. Given the entertainment-only framing, this is acceptable and explicitly noted in architecture constraints.

3. **AssetDetailView's "Add to Watchlist" integration with Phase 6**
   - What we know: Phase 6 built `WatchlistViewModel.toggleWatchlist()` and the watchlist model. Phase 6 noted that non-owned assets' watchlist button was deferred to Phase 8's AssetDetailView.
   - What's unclear: Exact wiring — whether AssetDetailView receives a WatchlistViewModel or queries watchlist state itself.
   - Recommendation: AssetDetailView should include a `@Query` for `WatchlistItem` filtered by `symbol + ownerID` (the same compound predicate pattern from Phase 6), and a toolbar button to toggle watchlist membership. This completes the Phase 6 open question without requiring a separate WatchlistViewModel instance in AssetDetailView.

4. **TransactionHistoryView tab placement**
   - What we know: Phase 2 built a TransactionHistoryView as part of the 3-tab navigation. Phase 8 upgrades it significantly.
   - What's unclear: Whether the upgraded history view stays as its own tab or becomes accessible from AssetDetailView and PortfolioView.
   - Recommendation: Keep the global history tab from Phase 2; upgrade it in place. The per-asset history in HoldingDetailView (Phase 6) is separate. The global tab shows ALL trades; the HoldingDetailView shows per-asset trades.

---

## Sources

### Primary (HIGH confidence)
- Apple Developer Documentation — Swift Charts (LineMark, AreaMark, chartYScale): https://developer.apple.com/documentation/charts
- CoinGecko API v3 — `/coins/{id}/market_chart` endpoint: https://docs.coingecko.com/reference/coins-id-market-chart
- Alpha Vantage Documentation — TIME_SERIES_DAILY: https://www.alphavantage.co/documentation/#daily
- Phase 2 Research (02-RESEARCH.md) — TradingService.buy()/sell() signatures, price lock pattern, ownerID conventions
- Phase 3 Research (03-RESEARCH.md) — MarketDataService actor, live prices dict, Alpha Vantage rate limit detection (`"Information"` key), CoinGecko ID mapping
- Phase 6 Research (06-RESEARCH.md) — HoldingDetailView patterns, @Query compound predicate, WatchlistViewModel.toggleWatchlist()

### Secondary (MEDIUM confidence)
- SwiftUI single-sheet + NavigationStack enum pattern: Community-established pattern for multi-step flows; consistent with Apple's recommended NavigationStack usage; not from a single authoritative Apple doc but verified as correct approach across multiple WWDC sessions
- Alpha Vantage FX_DAILY endpoint for forex history: Documented at alphavantage.co/documentation/#fx-daily; not verified via live call — treat as MEDIUM until tested in implementation
- 5-second polling during order preview: Engineering judgment — faster than background 30s for active-user context; no official guideline; consistent with polling pattern from Phase 3

### Tertiary (LOW confidence)
- Alpha Vantage gold (XAU) 30-day historical data via any free endpoint: No confirmed free-tier source found. Mock fallback is the safe implementation path for v1.
- CoinGecko `interval=daily` parameter returning exactly 30 points for `days=30`: CoinGecko documentation states daily interval; exact count per request may vary. Verified format but not verified exact count in live response for this endpoint variant.

---

## Metadata

**Confidence breakdown:**
- Swift Charts (core charting): HIGH — Apple official documentation, built-in iOS 16+ framework
- Multi-step sheet pattern: HIGH — established SwiftUI pattern consistent with Navigation docs
- Price lock at confirmation (TRD-05): HIGH — directly follows from Phase 3 actor isolation pattern; no new mechanism needed
- CoinGecko 30-day history: MEDIUM-HIGH — endpoint documented and format confirmed from Phase 3 research; `market_chart` variant not directly tested with live call
- Alpha Vantage TIME_SERIES_DAILY: MEDIUM — documented API; free tier confirmed; 25 calls/day constraint means quota management is critical
- Gold/Futures historical data: LOW — no free source confirmed; mock fallback is the v1 path

**Research date:** 2026-03-07
**Valid until:** 2026-06-07 (90 days — Swift Charts stable since iOS 16; CoinGecko/Alpha Vantage free tier limits are subject to change)
