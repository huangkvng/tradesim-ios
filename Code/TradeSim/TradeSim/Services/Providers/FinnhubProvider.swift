import Foundation

// IMPORTANT — Symbol key contract:
// The keys stored in the result dictionary ("OILFUT", "SP500FUT") are the internal
// futures symbols used throughout the app (TradingService asset metadata, portfolio holdings).
// Do NOT change these keys to the underlying ETF ticker symbols (USO, SPY) — they are
// an implementation detail of this provider only.

/// Fetches indicative futures prices using commodity ETF proxies from Finnhub's stock quote endpoint.
///
/// True futures contracts are unavailable on free API tiers. v1 uses equity ETF proxies:
/// - OILFUT  → USO  (United States Oil Fund; WTI crude oil proxy)
/// - SP500FUT → SPY  (SPDR S&P 500 ETF; S&P 500 futures proxy)
///
/// Prices are real equity prices, not futures contracts — they are displayed to users as
/// "Futures (indicative)" with a source disclosure.
final class FinnhubProvider: MarketDataProvider {
    private let apiKey: String

    /// Maps internal "futures" symbols to the ETF proxy symbols Finnhub recognises.
    static let proxyMapping: [(futuresSymbol: String, etfSymbol: String)] = [
        ("OILFUT",    "USO"), // United States Oil Fund → WTI crude oil proxy
        ("SP500FUT",  "SPY")  // SPDR S&P 500 ETF → S&P 500 futures proxy
    ]

    init(apiKey: String = APIKeys.finnhub) {
        self.apiKey = apiKey
    }

    func fetchPrices() async throws -> [String: MarketPrice] {
        var result: [String: MarketPrice] = [:]

        // Iterate sequentially — Finnhub free tier allows 60 req/min; no parallelism needed.
        for mapping in Self.proxyMapping {
            guard var components = URLComponents(string: "https://finnhub.io/api/v1/quote") else {
                continue
            }
            components.queryItems = [
                URLQueryItem(name: "symbol", value: mapping.etfSymbol),
                URLQueryItem(name: "token",  value: apiKey)
            ]
            guard let url = components.url else { continue }

            let (data, response) = try await URLSession.shared.data(from: url)

            guard let http = response as? HTTPURLResponse else {
                throw MarketDataError.invalidResponse
            }
            if http.statusCode == 429 { throw MarketDataError.rateLimited }
            guard (200...299).contains(http.statusCode) else {
                throw MarketDataError.httpError(http.statusCode)
            }

            let quote = try JSONDecoder().decode(FinnhubQuoteResponse.self, from: data)

            // Finnhub returns c == 0 for invalid symbols or when no data is available
            // (pre-market, after-hours with no data, or weekend for ETFs). Skip stale zeros.
            guard quote.c > 0 else { continue }

            // Key the result using the internal futures symbol, NOT the ETF ticker.
            result[mapping.futuresSymbol] = MarketPrice(
                symbol: mapping.futuresSymbol,
                currentPrice: quote.c,
                dayChangePercent: quote.dp,
                timestamp: Date()
            )
        }

        return result
    }
}

// MARK: - Finnhub API Response

/// Codable struct for the Finnhub /quote endpoint response.
/// Full response: { "c": 72.45, "d": -0.32, "dp": -0.44, "h": 73.10, "l": 72.01, "o": 72.80, "pc": 72.77 }
private struct FinnhubQuoteResponse: Codable {
    let c:  Double  // current price
    let d:  Double  // change from previous close
    let dp: Double  // percent change from previous close
    let pc: Double  // previous close price
}
