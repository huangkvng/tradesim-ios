import Foundation

/// Persists the last-known price dictionary to UserDefaults as JSON.
/// Used as offline fallback when all providers fail.
/// MarketPrice must be Codable for this to work — verified in Phase 3 Plan 01.
final class PriceCacheService {
    private static let pricesKey = "tradesim.marketPriceCache.v1"

    struct CachedPrices: Codable {
        let prices: [String: MarketPrice]
        let timestamp: Date
    }

    func save(prices: [String: MarketPrice], timestamp: Date) {
        let cached = CachedPrices(prices: prices, timestamp: timestamp)
        guard let data = try? JSONEncoder().encode(cached) else { return }
        UserDefaults.standard.set(data, forKey: Self.pricesKey)
    }

    func load() -> CachedPrices? {
        guard let data = UserDefaults.standard.data(forKey: Self.pricesKey) else { return nil }
        return try? JSONDecoder().decode(CachedPrices.self, from: data)
    }

    /// Returns true if the cached data is younger than maxAge seconds.
    func isFresh(maxAge: TimeInterval = 3600) -> Bool {
        guard let cached = load() else { return false }
        return Date().timeIntervalSince(cached.timestamp) < maxAge
    }

    func clear() {
        UserDefaults.standard.removeObject(forKey: Self.pricesKey)
    }
}
