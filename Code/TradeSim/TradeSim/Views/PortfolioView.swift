import SwiftUI
import SwiftData

/// Displays the user's active holdings with P&L per asset, an always-visible PortfolioSummaryCard,
/// sort/filter toolbar menus, and a NavigationLink to detail per holding.
///
/// Architecture notes:
/// - @Query lives here (not in ViewModel) — @Query requires a View struct context.
/// - viewModel.holdings is kept fresh via .onAppear and .onChange(of: myHoldings).
/// - Sort/filter state is owned by PortfolioViewModel; displayedHoldings drives the list.
/// - TradingService and MarketDataService are injected by the parent (HomeView/TradeSimApp).
struct PortfolioView: View {

    // MARK: - Environment & Queries

    @Query(sort: \Holding.purchaseDate, order: .reverse) private var allHoldings: [Holding]
    @Query private var users: [User]
    @Query private var allWatchlistItems: [WatchlistItem]

    // MARK: - ViewModel (injected with services from parent via init)

    @State private var viewModel: PortfolioViewModel
    @State private var watchlistVM: WatchlistViewModel

    // MARK: - Guest Identity

    private let guestID: String
    private let marketDataService: MarketDataService

    // MARK: - Init

    /// Parent (HomeView/TradeSimApp) creates services and injects them here.
    /// Using custom init to properly initialize the @State wrapper with a non-default value.
    init(tradingService: TradingService, marketDataService: MarketDataService) {
        _viewModel = State(initialValue: PortfolioViewModel(
            tradingService: tradingService,
            marketDataService: marketDataService
        ))
        _watchlistVM = State(initialValue: WatchlistViewModel(marketDataService: marketDataService))
        self.marketDataService = marketDataService
        guestID = GuestUserService.getOrCreateGuestID()
    }

    // MARK: - Filtered Data

    private var myHoldings: [Holding] {
        allHoldings.filter { $0.ownerID == guestID }
    }

    private var myWatchlistItems: [WatchlistItem] {
        allWatchlistItems.filter { $0.ownerID == guestID }
    }

    private var currentUser: User? {
        users.first(where: { $0.guestID == guestID })
    }

    private var coinBalance: Double {
        currentUser?.coinBalance ?? 0
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Summary card — always visible even with 0 holdings
                PortfolioSummaryCard(viewModel: viewModel, coinBalance: coinBalance)

                // PriceStatusBadge — visible above fold when using stale cached prices
                PriceStatusBadge(
                    isUsingCached: viewModel.isUsingCachedPrices,
                    timestamp: viewModel.cacheTimestamp
                )
                .padding(.horizontal)
                .padding(.top, 4)

                // Holdings list or empty state
                if myHoldings.isEmpty {
                    emptyState
                } else {
                    holdingsList
                }
            }
            .navigationTitle("Portfolio")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        // Filter menu — by asset type
                        Menu {
                            Button("All") { viewModel.selectedAssetType = nil }
                            ForEach(AssetType.allCases, id: \.self) { type in
                                Button(type.displayName) { viewModel.selectedAssetType = type }
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal.decrease.circle")
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Filter by asset type")

                        // Sort menu — gainers/losers/default
                        Menu {
                            Button("Gainers First") { viewModel.sortOrder = .gainersFirst }
                            Button("Losers First") { viewModel.sortOrder = .losersFirst }
                            Button("Default") { viewModel.sortOrder = .none }
                        } label: {
                            Image(systemName: "arrow.up.arrow.down")
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Sort holdings")

                        // Buy button
                        Button("Buy") {
                            viewModel.isShowingBuySheet = true
                        }
                        .fontWeight(.semibold)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                }
            }
            // Buy sheet
            .sheet(isPresented: $viewModel.isShowingBuySheet) {
                buySheet
            }
            // Sell sheet — triggers when selectedHolding is set
            .sheet(isPresented: $viewModel.isShowingSellSheet) {
                if let holding = viewModel.selectedHolding {
                    sellSheet(for: holding)
                }
            }
            // Error alert
            .alert("Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK") { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            // Feed holdings to ViewModel for sort/filter/summary computed properties
            .onAppear {
                viewModel.startObservingPrices()
                viewModel.holdings = myHoldings
            }
            .onChange(of: myHoldings) { _, newValue in
                viewModel.holdings = newValue
            }
        }
    }

    // MARK: - Holdings List

    private var holdingsList: some View {
        List(viewModel.displayedHoldings) { holding in
            NavigationLink(destination: HoldingDetailView(
                holding: holding,
                ownerID: guestID,
                marketDataService: marketDataService,
                watchlistItems: myWatchlistItems,
                watchlistVM: watchlistVM
            )) {
                HoldingRow(
                    holding: holding,
                    currentPrice: viewModel.prices[holding.assetSymbol]?.currentPrice,
                    pnl: viewModel.pnlForHolding(holding),
                    pnlPercent: viewModel.pnlPercentForHolding(holding)
                )
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Empty State (PRT-01)

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Holdings Yet", systemImage: "chart.pie.fill")
        } description: {
            Text("Buy your first asset to start building your portfolio.")
        } actions: {
            Button("Browse Markets") {
                NotificationCenter.default.post(name: Notification.Name("navigateToMarkets"), object: nil)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Buy Sheet

    private var buySheet: some View {
        NavigationStack {
            Form {
                Section("Asset") {
                    Picker("Symbol", selection: $viewModel.buySymbol) {
                        ForEach(["BTC", "ETH", "AAPL", "XAUUSD", "EURUSD"], id: \.self) { sym in
                            Text(sym).tag(sym)
                        }
                    }
                }

                Section("Quantity") {
                    TextField("e.g. 0.01", text: $viewModel.buyQuantity)
                        .keyboardType(.decimalPad)
                }

                Section("Preview") {
                    let qty = Double(viewModel.buyQuantity) ?? 0
                    let price = viewModel.currentPrice(for: viewModel.buySymbol, fallback: 1.0)
                    let cost = qty * price
                    HStack {
                        Text("Cost")
                        Spacer()
                        Text("\(Int(cost)) coins")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Price")
                        Spacer()
                        Text("\(price, specifier: "%.2f") coins")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Buy \(viewModel.buySymbol)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.isShowingBuySheet = false
                        viewModel.buyQuantity = ""
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm Buy") {
                        viewModel.executeBuy(ownerID: guestID)
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Sell Sheet

    private func sellSheet(for holding: Holding) -> some View {
        let currentPrice = viewModel.currentPrice(for: holding.assetSymbol, fallback: holding.purchasePrice)

        return NavigationStack {
            Form {
                Section("Holding") {
                    HStack {
                        Text("Symbol")
                        Spacer()
                        Text(holding.assetSymbol)
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Available")
                        Spacer()
                        Text("\(holding.quantity, specifier: "%.4f")")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Quantity to Sell") {
                    TextField("e.g. 0.005", text: $viewModel.sellQuantity)
                        .keyboardType(.decimalPad)
                }

                Section("Preview") {
                    let qty = Double(viewModel.sellQuantity) ?? 0
                    let proceeds = qty * currentPrice
                    HStack {
                        Text("Proceeds")
                        Spacer()
                        Text("\(Int(proceeds)) coins")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Price")
                        Spacer()
                        Text("\(currentPrice, specifier: "%.2f") coins")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Sell \(holding.assetSymbol)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.isShowingSellSheet = false
                        viewModel.selectedHolding = nil
                        viewModel.sellQuantity = ""
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm Sell") {
                        viewModel.executeSell(holding: holding, ownerID: guestID)
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(.red)
                }
            }
        }
    }
}
