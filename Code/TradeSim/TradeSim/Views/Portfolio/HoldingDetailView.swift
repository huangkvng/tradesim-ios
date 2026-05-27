import SwiftUI
import SwiftData

/// Per-holding detail view — shows position summary with live price, unrealized P&L,
/// per-asset transaction history (newest first), and a watchlist toggle button.
///
/// Architecture notes:
/// - currentPrice is polled every 1 second from marketDataService to avoid frozen price (Pitfall 6).
/// - @Query with dynamic predicate filters transactions by ownerID + assetSymbol.
/// - watchlistVM is injected from PortfolioView to avoid creating a second service instance.
struct HoldingDetailView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext

    // MARK: - Input Properties

    let holding: Holding
    let ownerID: String
    let marketDataService: MarketDataService
    let watchlistItems: [WatchlistItem]
    let watchlistVM: WatchlistViewModel

    // MARK: - Live Price State

    @State private var currentPrice: Double
    @State private var priceLoaded: Bool = false

    // MARK: - Dynamic Query

    @Query private var transactions: [Transaction]

    // MARK: - Static Formatter (prevents per-row allocation in List)

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    // MARK: - Init

    init(
        holding: Holding,
        ownerID: String,
        marketDataService: MarketDataService,
        watchlistItems: [WatchlistItem],
        watchlistVM: WatchlistViewModel
    ) {
        self.holding = holding
        self.ownerID = ownerID
        self.marketDataService = marketDataService
        self.watchlistItems = watchlistItems
        self.watchlistVM = watchlistVM
        _currentPrice = State(initialValue: holding.purchasePrice)
        // Dynamic @Query: filter by ownerID AND assetSymbol, sorted by executedAt descending
        let symbol = holding.assetSymbol
        _transactions = Query(
            filter: #Predicate<Transaction> { tx in
                tx.ownerID == ownerID && tx.assetSymbol == symbol
            },
            sort: \Transaction.executedAt,
            order: .reverse
        )
    }

    // MARK: - Computed P&L

    private var unrealizedPnL: Double {
        (currentPrice - holding.purchasePrice) * holding.quantity
    }

    private var unrealizedPnLPercent: Double {
        guard holding.purchasePrice > 0 else { return 0 }
        return ((currentPrice - holding.purchasePrice) / holding.purchasePrice) * 100
    }

    // MARK: - Body

    var body: some View {
        List {
            positionSection
            transactionHistorySection
        }
        .navigationTitle(holding.assetSymbol)
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            startPricePolling()
        }
    }

    // MARK: - Position Section

    private var positionSection: some View {
        Section("Position") {
            LabeledContent("Symbol", value: holding.assetSymbol)

            LabeledContent("Quantity", value: String(format: "%.4f", holding.quantity))

            LabeledContent("Entry Price", value: String(format: "%.2f coins", holding.purchasePrice))

            LabeledContent("Current Price") {
                if priceLoaded {
                    Text(String(format: "%.2f coins", currentPrice))
                } else {
                    Text("——")
                        .foregroundStyle(.secondary)
                }
            }

            LabeledContent("Unrealized P&L") {
                Text(String(format: "%+.2f coins (%+.1f%%)", unrealizedPnL, unrealizedPnLPercent))
                    .foregroundStyle(unrealizedPnL >= 0 ? .green : .red)
            }

            watchlistToggleButton
        }
    }

    // MARK: - Watchlist Toggle Button

    private var watchlistToggleButton: some View {
        let isWatched = watchlistVM.isWatched(
            symbol: holding.assetSymbol,
            ownerID: ownerID,
            items: watchlistItems
        )
        return Button {
            watchlistVM.toggleWatchlist(
                symbol: holding.assetSymbol,
                assetType: holding.assetType.rawValue,
                ownerID: ownerID,
                items: watchlistItems,
                context: modelContext
            )
        } label: {
            Label(
                isWatched ? "Remove from Watchlist" : "Add to Watchlist",
                systemImage: isWatched ? "bookmark.fill" : "bookmark"
            )
        }
    }

    // MARK: - Transaction History Section

    private var transactionHistorySection: some View {
        Section("Transaction History") {
            if transactions.isEmpty {
                Text("No transactions yet")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(transactions) { tx in
                    inlineTransactionRow(tx)
                }
            }
        }
    }

    // MARK: - Inline Transaction Row

    private func inlineTransactionRow(_ tx: Transaction) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(tx.type.uppercased())
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(tx.type == "buy" ? .blue : .orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            (tx.type == "buy" ? Color.blue : Color.orange).opacity(0.12)
                        )
                        .clipShape(Capsule())
                    Text(tx.assetSymbol)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                Text(Self.dateFormatter.string(from: tx.executedAt))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.4f", tx.quantity))
                    .font(.subheadline)
                Text(String(format: "@ %.2f", tx.pricePerUnit))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Price Polling

    private func startPricePolling() {
        Task { @MainActor in
            while !Task.isCancelled {
                let latestPrices = await marketDataService.prices
                if let marketPrice = latestPrices[holding.assetSymbol] {
                    currentPrice = marketPrice.currentPrice
                    priceLoaded = true
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}
