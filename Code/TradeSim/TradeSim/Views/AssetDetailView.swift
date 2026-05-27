import SwiftUI
import SwiftData

/// Asset detail screen — shows price header, candlestick chart, optional holdings card,
/// and Buy/Sell buttons. Sell is disabled when the user has no position.
///
/// Architecture notes:
/// - ChartViewModel is a @State instance that owns OHLCV loading and chart state.
/// - .task(id: chartViewModel.selectedTimeframe) reloads chart when timeframe changes.
/// - MarketDataService provides the live current price and 24h change percent.
/// - @Query with a custom init filters Holding by ownerID + assetSymbol.
struct AssetDetailView: View {

    // MARK: - Parameters

    let asset: AssetItem
    let marketDataService: MarketDataService

    // MARK: - State

    @State private var chartViewModel = ChartViewModel()
    @State private var showTradeSheet = false
    @State private var tradeSide: TradeSide = .buy
    @State private var showPlaceOrder = false
    @State private var showPriceAlert = false
    @State private var showOrdersAlerts = false
    @State private var currentPrice: Double = 0
    @State private var dayChangePercent: Double = 0
    @State private var isUsingCachedData: Bool = false
    @State private var cacheTimestamp: Date? = nil

    // MARK: - Guest Identity

    private let guestID: String = GuestUserService.getOrCreateGuestID()

    // MARK: - Dynamic Query — Holding for this user + symbol

    @Query private var holdings: [Holding]

    // MARK: - Init

    init(asset: AssetItem, marketDataService: MarketDataService) {
        self.asset = asset
        self.marketDataService = marketDataService
        let symbol = asset.symbol
        let ownerID = GuestUserService.getOrCreateGuestID()
        _holdings = Query(
            filter: #Predicate<Holding> { $0.ownerID == ownerID && $0.assetSymbol == symbol },
            sort: \Holding.purchaseDate,
            order: .reverse
        )
    }

    // MARK: - Computed Properties

    private var userHolding: Holding? {
        holdings.first
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // MARK: Header — price + 24h change
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(asset.symbol)
                            .font(.title2)
                            .bold()
                        Text(asset.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(currentPrice, specifier: "%.2f")")
                            .font(.title3)
                            .bold()
                        Text("\(dayChangePercent >= 0 ? "+" : "")\(dayChangePercent, specifier: "%.2f")%")
                            .font(.subheadline)
                            .foregroundStyle(dayChangePercent >= 0 ? .green : .red)
                    }
                }

                // MARK: CMP-03 Cached Data Badge
                PriceStatusBadge(isUsingCached: isUsingCachedData, timestamp: cacheTimestamp)

                // MARK: Candlestick Chart + Drawing Overlay
                ZStack(alignment: .topLeading) {
                    CandlestickChartView(viewModel: chartViewModel)

                    if chartViewModel.isDrawingMode {
                        ChartDrawingOverlayView(
                            annotations: $chartViewModel.drawingAnnotations,
                            activeTool: chartViewModel.activeTool,
                            onClear: { chartViewModel.clearDrawingAnnotations() }
                        )
                    }
                }

                // MARK: Holdings Card (only when user owns this asset)
                if let holding = userHolding {
                    HoldingCardView(holding: holding, currentPrice: currentPrice)
                }

                // MARK: Buy / Sell Buttons
                HStack(spacing: 12) {
                    Button("Buy") {
                        tradeSide = .buy
                        showTradeSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())

                    Button("Sell") {
                        tradeSide = .sell
                        showTradeSheet = true
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                    .disabled(userHolding == nil)
                }
            }
            .padding()
        }
        .navigationTitle(asset.symbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Leading: Place Order / Set Alert menu
            ToolbarItem(placement: .navigationBarLeading) {
                Menu {
                    Button("Place Limit Order") { showPlaceOrder = true }
                    Button("Set Price Alert") { showPriceAlert = true }
                } label: {
                    Image(systemName: "plus.circle")
                }
            }

            ToolbarItemGroup(placement: .navigationBarTrailing) {
                // Orders & Alerts panel button
                Button {
                    showOrdersAlerts = true
                } label: {
                    Image(systemName: "list.bullet.clipboard")
                }
                .accessibilityLabel("Orders & Alerts")

                // Drawing mode toggle
                Button {
                    chartViewModel.toggleDrawingMode()
                } label: {
                    Image(systemName: chartViewModel.isDrawingMode ? "pencil.slash" : "pencil")
                        .foregroundStyle(chartViewModel.isDrawingMode ? .yellow : .primary)
                }
                .accessibilityLabel(chartViewModel.isDrawingMode ? "Exit Drawing Mode" : "Enter Drawing Mode")

                // Tool picker (only visible in drawing mode)
                if chartViewModel.isDrawingMode {
                    Menu {
                        ForEach(DrawingTool.allCases) { tool in
                            Button(tool.rawValue) {
                                chartViewModel.activeTool = tool
                            }
                        }
                    } label: {
                        Text(chartViewModel.activeTool.rawValue)
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
            }
        }
        .task(id: chartViewModel.selectedTimeframe) {
            // Fetch OHLCV chart data; cancels and re-runs whenever selectedTimeframe changes
            await chartViewModel.loadChart(for: asset)
        }
        .task {
            // Bridge live price and cache status from MarketDataService actor to @State (1-second polling)
            while !Task.isCancelled {
                let price = await marketDataService.prices[asset.symbol]
                currentPrice = price?.currentPrice ?? 0
                dayChangePercent = price?.dayChangePercent ?? 0
                isUsingCachedData = await marketDataService.isUsingCachedData
                cacheTimestamp = await marketDataService.cacheTimestamp
                try? await Task.sleep(for: .seconds(1))
            }
        }
        .sheet(isPresented: $showTradeSheet) {
            TradeSheetView(asset: asset, side: tradeSide, marketDataService: marketDataService)
        }
        .sheet(isPresented: $showPlaceOrder) {
            PlaceOrderView(asset: asset, currentPrice: currentPrice)
        }
        .sheet(isPresented: $showPriceAlert) {
            PriceAlertFormView(asset: asset, currentPrice: currentPrice)
        }
        .sheet(isPresented: $showOrdersAlerts) {
            OrdersAlertsView(asset: asset)
        }
    }
}

#Preview {
    let asset = AssetItem(symbol: "BTC", name: "Bitcoin", assetType: .crypto)
    NavigationStack {
        AssetDetailView(asset: asset, marketDataService: MarketDataService())
    }
}
