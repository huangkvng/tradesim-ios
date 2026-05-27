import Foundation
import SwiftData
import Observation

/// ViewModel for WatchlistView — bridges MarketDataService prices to the watchlist UI
/// and provides add/remove logic for watchlist entries.
///
/// Follows the same actor-to-MainActor 1-second polling bridge pattern as PortfolioViewModel.
@Observable
@MainActor
class WatchlistViewModel {

    // MARK: - Live Market Data State

    /// Live prices from MarketDataService, keyed by asset symbol (e.g. "BTC", "ETH").
    /// Updated every 1 second by startObservingPrices().
    var prices: [String: MarketPrice] = [:]

    // MARK: - Service Dependencies

    private let marketDataService: MarketDataService

    // MARK: - Init

    init(marketDataService: MarketDataService) {
        self.marketDataService = marketDataService
    }

    // MARK: - Live Price Observation

    /// Starts a 1-second polling loop that bridges actor state into @Observable properties.
    /// Uses the same pattern as PortfolioViewModel.startObservingPrices().
    /// Call from WatchlistView's .onAppear.
    func startObservingPrices() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                self.prices = await marketDataService.prices
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    // MARK: - Watchlist Queries

    /// Returns true if the given symbol is already in the watchlist for this owner.
    func isWatched(symbol: String, ownerID: String, items: [WatchlistItem]) -> Bool {
        items.contains { $0.assetSymbol == symbol && $0.ownerID == ownerID }
    }

    // MARK: - Watchlist Mutations

    /// Adds or removes a watchlist entry for the given symbol.
    /// - If an existing WatchlistItem is found: deletes it (un-watch).
    /// - If no existing item: inserts a new WatchlistItem (watch).
    /// Saves the context immediately after the mutation.
    func toggleWatchlist(
        symbol: String,
        assetType: String,
        ownerID: String,
        items: [WatchlistItem],
        context: ModelContext
    ) {
        if let existing = items.first(where: { $0.assetSymbol == symbol && $0.ownerID == ownerID }) {
            context.delete(existing)
        } else {
            context.insert(WatchlistItem(assetSymbol: symbol, assetType: assetType, ownerID: ownerID))
        }
        try? context.save()
    }
}
