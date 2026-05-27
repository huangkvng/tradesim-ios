import Foundation

/// Transient price snapshot for a single asset.
/// This is intentionally a plain struct (NOT @Model) — market prices are never persisted;
/// they are fetched live and cached in UserDefaults via PriceCacheService (JSON).
struct MarketPrice: Codable, Identifiable {
    /// Using `symbol` as the stable identifier for SwiftUI list diffing
    var id: String { symbol }

    var symbol: String
    var currentPrice: Double
    var dayChangePercent: Double
    var timestamp: Date
}
