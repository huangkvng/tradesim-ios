import Foundation

/// CoinGeckoData decodes the per-coin entry in the /simple/price response.
/// Top-level key is the CoinGecko ID (e.g. "bitcoin"); this struct decodes the value.
private struct CoinGeckoData: Codable {
    let usd: Double
    let usdChange24h: Double?
    let lastUpdatedAt: Int?

    enum CodingKeys: String, CodingKey {
        case usd
        case usdChange24h = "usd_24h_change"
        case lastUpdatedAt = "last_updated_at"
    }
}

/// Fetches live prices for BTC, ETH, SOL, BNB, XRP from CoinGecko /simple/price.
/// A single API call returns all five assets — designed for the 30-second polling loop.
/// Requires a Demo API key (free, 30 req/min) injected via APIKeys.coinGecko.
final class CoinGeckoProvider: MarketDataProvider {

    // MARK: - Symbol Mapping

    /// Maps CoinGecko IDs (used in API) to trading symbols (used in the app).
    static let geckoIDToSymbol: [String: String] = [
        "bitcoin": "BTC",
        "ethereum": "ETH",
        "solana": "SOL",
        "binancecoin": "BNB",
        "ripple": "XRP"
    ]

    // MARK: - Init

    private let apiKey: String

    /// Designated initialiser. Reads the CoinGecko Demo API key from APIKeys by default.
    init(apiKey: String = APIKeys.coinGecko) {
        self.apiKey = apiKey
    }

    // MARK: - MarketDataProvider

    /// Fetches prices for all 5 crypto assets in a single API call.
    /// - Throws: `MarketDataError.rateLimited` on HTTP 429
    ///           `MarketDataError.httpError(Int)` on other non-2xx responses
    ///           `MarketDataError.invalidData` on JSON decode failure
    ///           `MarketDataError.invalidURL` if URL construction fails
    ///           `MarketDataError.invalidResponse` if response is not HTTP
    func fetchPrices() async throws -> [String: MarketPrice] {
        let ids = Self.geckoIDToSymbol.keys.joined(separator: ",")
        var components = URLComponents(string: "https://api.coingecko.com/api/v3/simple/price")!
        components.queryItems = [
            URLQueryItem(name: "ids", value: ids),
            URLQueryItem(name: "vs_currencies", value: "usd"),
            URLQueryItem(name: "include_24hr_change", value: "true"),
            URLQueryItem(name: "include_last_updated_at", value: "true"),
            URLQueryItem(name: "x_cg_demo_api_key", value: apiKey)
        ]
        guard let url = components.url else { throw MarketDataError.invalidURL }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let http = response as? HTTPURLResponse else {
            throw MarketDataError.invalidResponse
        }
        if http.statusCode == 429 { throw MarketDataError.rateLimited }
        guard (200...299).contains(http.statusCode) else {
            throw MarketDataError.httpError(http.statusCode)
        }

        let decoded: [String: CoinGeckoData]
        do {
            decoded = try JSONDecoder().decode([String: CoinGeckoData].self, from: data)
        } catch {
            throw MarketDataError.invalidData
        }

        var result: [String: MarketPrice] = [:]
        for (geckoID, coinData) in decoded {
            guard let symbol = Self.geckoIDToSymbol[geckoID] else { continue }
            result[symbol] = MarketPrice(
                symbol: symbol,
                currentPrice: coinData.usd,
                dayChangePercent: coinData.usdChange24h ?? 0.0,
                timestamp: Date()
            )
        }
        return result
    }
}
