import Foundation

/// A single tradeable asset with identity, display name, and asset class.
/// Conforms to Hashable and Equatable to support NavigationLink(value:) in AssetListView.
struct AssetItem: Identifiable, Hashable, Equatable {
    /// id matches symbol for direct keyed lookup.
    var id: String { symbol }
    let symbol: String
    let name: String
    let assetType: AssetType
}

/// Caseless namespace providing the full static catalog of tradeable assets across all 5 asset classes.
/// AssetCatalog.all.count == 18 (5 crypto + 5 stocks + 5 forex + 1 gold + 2 futures).
enum AssetCatalog {
    // MARK: - Crypto (5)
    static let crypto: [AssetItem] = [
        AssetItem(symbol: "BTC",  name: "Bitcoin",   assetType: .crypto),
        AssetItem(symbol: "ETH",  name: "Ethereum",  assetType: .crypto),
        AssetItem(symbol: "SOL",  name: "Solana",    assetType: .crypto),
        AssetItem(symbol: "BNB",  name: "BNB",       assetType: .crypto),
        AssetItem(symbol: "XRP",  name: "XRP",       assetType: .crypto)
    ]

    // MARK: - Stocks (5)
    static let stocks: [AssetItem] = [
        AssetItem(symbol: "AAPL",  name: "Apple",     assetType: .stock),
        AssetItem(symbol: "TSLA",  name: "Tesla",     assetType: .stock),
        AssetItem(symbol: "MSFT",  name: "Microsoft", assetType: .stock),
        AssetItem(symbol: "GOOGL", name: "Alphabet",  assetType: .stock),
        AssetItem(symbol: "AMZN",  name: "Amazon",    assetType: .stock)
    ]

    // MARK: - Forex (5)
    static let forex: [AssetItem] = [
        AssetItem(symbol: "EURUSD", name: "Euro / USD",      assetType: .forex),
        AssetItem(symbol: "USDJPY", name: "USD / Yen",       assetType: .forex),
        AssetItem(symbol: "GBPUSD", name: "GBP / USD",       assetType: .forex),
        AssetItem(symbol: "AUDUSD", name: "AUD / USD",       assetType: .forex),
        AssetItem(symbol: "USDCAD", name: "USD / CAD",       assetType: .forex)
    ]

    // MARK: - Gold (1)
    static let gold: [AssetItem] = [
        AssetItem(symbol: "XAUUSD", name: "Gold (XAU/USD)", assetType: .gold)
    ]

    // MARK: - Futures (2)
    static let futures: [AssetItem] = [
        AssetItem(symbol: "OILFUT",   name: "Crude Oil (Indicative)",       assetType: .futures),
        AssetItem(symbol: "SP500FUT", name: "S&P 500 Future (Indicative)",  assetType: .futures)
    ]

    // MARK: - Aggregated Catalog
    /// All 18 tradeable assets: crypto (5) + stocks (5) + forex (5) + gold (1) + futures (2).
    static let all: [AssetItem] = crypto + stocks + forex + gold + futures

    // MARK: - Lookup
    /// Returns the AssetItem matching `symbol`, or nil if not found.
    static func asset(for symbol: String) -> AssetItem? {
        all.first { $0.symbol == symbol }
    }
}
