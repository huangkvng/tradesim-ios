import SwiftUI
import SwiftData

/// Sheet for adding non-owned assets to the watchlist.
/// Shows all known tradeable symbols with toggle/add buttons.
/// Entry point 3 of 3 for the watchlist feature.
struct WatchlistAddView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - Properties

    let ownerID: String
    let existingItems: [WatchlistItem]
    let watchlistVM: WatchlistViewModel

    // MARK: - Known Symbols

    private let knownSymbols: [(symbol: String, assetType: String)] = [
        ("BTC", "Crypto"),
        ("ETH", "Crypto"),
        ("SOL", "Crypto"),
        ("BNB", "Crypto"),
        ("XRP", "Crypto"),
        ("AAPL", "Stock"),
        ("XAUUSD", "Gold"),
        ("EURUSD", "Forex"),
        ("GBPUSD", "Forex"),
        ("OILFUT", "Futures"),
        ("SP500FUT", "Futures")
    ]

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List(knownSymbols, id: \.symbol) { entry in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.symbol)
                            .font(.headline)
                        Text(entry.assetType)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    let isWatched = watchlistVM.isWatched(
                        symbol: entry.symbol,
                        ownerID: ownerID,
                        items: existingItems
                    )
                    Button {
                        watchlistVM.toggleWatchlist(
                            symbol: entry.symbol,
                            assetType: entry.assetType,
                            ownerID: ownerID,
                            items: existingItems,
                            context: modelContext
                        )
                    } label: {
                        Image(systemName: isWatched ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(isWatched ? .blue : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Add to Watchlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
