import Foundation

/// All market data API adapters conform to this protocol.
/// MarketDataService calls fetchPrices() on each provider and merges results.
protocol MarketDataProvider {
    /// Returns a dictionary of symbol → MarketPrice for all symbols this provider covers.
    /// On failure, throws MarketDataError. MarketDataService handles the fallback to cache.
    func fetchPrices() async throws -> [String: MarketPrice]
}
