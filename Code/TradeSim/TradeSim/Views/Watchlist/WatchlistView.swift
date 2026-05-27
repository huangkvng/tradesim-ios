import SwiftUI
import SwiftData

/// Watchlist tab — shows watched assets with live prices, empty state with CTA,
/// + button to add non-owned assets (entry point 3 of 3), and swipe-to-delete.
///
/// Architecture notes:
/// - @Query with dynamic ownerID predicate fetches only this guest's watchlist items.
/// - WatchlistViewModel bridges MarketDataService prices to UI via 1-second polling.
/// - Empty state uses ContentUnavailableView per user decision (instruction + visual CTA hint).
struct WatchlistView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var context

    // MARK: - Properties

    let ownerID: String
    let marketDataService: MarketDataService

    // MARK: - State

    @State private var watchlistVM: WatchlistViewModel
    @State private var showAddSheet = false

    // MARK: - Dynamic Query

    @Query private var watchlistItems: [WatchlistItem]

    // MARK: - Init

    init(ownerID: String, marketDataService: MarketDataService) {
        self.ownerID = ownerID
        self.marketDataService = marketDataService
        _watchlistVM = State(initialValue: WatchlistViewModel(marketDataService: marketDataService))
        _watchlistItems = Query(
            filter: #Predicate<WatchlistItem> { $0.ownerID == ownerID },
            sort: \WatchlistItem.addedDate,
            order: .reverse
        )
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if watchlistItems.isEmpty {
                    emptyState
                } else {
                    watchlistList
                }
            }
            .navigationTitle("Watchlist")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                WatchlistAddView(
                    ownerID: ownerID,
                    existingItems: watchlistItems,
                    watchlistVM: watchlistVM
                )
            }
            .onAppear {
                watchlistVM.startObservingPrices()
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Watchlist Empty", systemImage: "star.slash")
        } description: {
            Text("Tap the star on any asset to track its price here.")
        }
    }

    // MARK: - Watchlist List

    private var watchlistList: some View {
        List {
            ForEach(watchlistItems) { item in
                WatchlistRow(item: item, price: watchlistVM.prices[item.assetSymbol])
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            context.delete(item)
                            try? context.save()
                        } label: {
                            Label("Remove", systemImage: "trash")
                        }
                    }
            }
        }
        .listStyle(.plain)
    }
}
