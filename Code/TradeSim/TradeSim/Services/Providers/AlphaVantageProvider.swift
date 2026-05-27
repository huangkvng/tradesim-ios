import Foundation

// MARK: - Codable response structs (private, only used by AlphaVantageProvider)

private struct AlphaVantageGlobalQuoteResponse: Codable {
    struct GlobalQuote: Codable {
        let symbol: String
        let price: String
        let changePercent: String
        enum CodingKeys: String, CodingKey {
            case symbol = "01. symbol"
            case price = "05. price"
            case changePercent = "10. change percent"
        }
    }
    let globalQuote: GlobalQuote
    enum CodingKeys: String, CodingKey {
        case globalQuote = "Global Quote"
    }
}

private struct AlphaVantageExchangeRateResponse: Codable {
    struct RateData: Codable {
        let exchangeRate: String
        let lastRefreshed: String
        enum CodingKeys: String, CodingKey {
            case exchangeRate = "5. Exchange Rate"
            case lastRefreshed = "6. Last Refreshed"
        }
    }
    let realtimeCurrencyExchangeRate: RateData
    enum CodingKeys: String, CodingKey {
        case realtimeCurrencyExchangeRate = "Realtime Currency Exchange Rate"
    }
}

// MARK: - AlphaVantageProvider

/// Fetches stock prices (AAPL, TSLA) and forex/gold rates (EURUSD, USDJPY, XAUUSD)
/// from Alpha Vantage.
///
/// IMPORTANT: The free tier allows only 25 API calls per day. Each full refresh costs 5 calls.
/// This provider MUST NOT be placed in the 30-second polling loop. MarketDataService calls it
/// on-demand: once at app launch and once when the user opens an asset detail view.
final class AlphaVantageProvider: MarketDataProvider {

    // MARK: - Asset Configuration

    /// Stock tickers fetched via GLOBAL_QUOTE endpoint.
    static let stockSymbols = ["AAPL", "TSLA"]

    /// Forex pairs fetched via CURRENCY_EXCHANGE_RATE endpoint.
    static let forexPairs: [(from: String, to: String, symbol: String)] = [
        ("EUR", "USD", "EURUSD"),
        ("USD", "JPY", "USDJPY")
    ]

    /// Gold fetched via CURRENCY_EXCHANGE_RATE with XAU as the base currency.
    static let goldPair = (from: "XAU", to: "USD", symbol: "XAUUSD")

    // MARK: - Init

    private let apiKey: String
    private let baseURL = "https://www.alphavantage.co/query"

    /// Designated initialiser. Reads the Alpha Vantage API key from APIKeys by default.
    init(apiKey: String = APIKeys.alphaVantage) {
        self.apiKey = apiKey
    }

    // MARK: - MarketDataProvider

    /// Fetches prices for all 5 Alpha Vantage assets sequentially (to respect 5 req/min limit).
    /// - Throws: `MarketDataError.quotaExceeded` immediately if the daily limit is hit —
    ///           caller should fall back to PriceCacheService and not retry until tomorrow.
    ///           Other per-symbol errors are logged and skipped; the method continues fetching.
    func fetchPrices() async throws -> [String: MarketPrice] {
        var result: [String: MarketPrice] = [:]

        // Fetch stocks
        for symbol in Self.stockSymbols {
            do {
                let price = try await fetchGlobalQuote(symbol: symbol)
                result[symbol] = price
            } catch MarketDataError.quotaExceeded {
                throw MarketDataError.quotaExceeded  // stop immediately; caller falls back to cache
            } catch {
                // Non-fatal: log and continue to next symbol
                print("[AlphaVantageProvider] Skipping \(symbol): \(error.localizedDescription)")
            }
        }

        // Fetch forex pairs
        for pair in Self.forexPairs {
            do {
                let price = try await fetchExchangeRate(from: pair.from, to: pair.to, symbol: pair.symbol)
                result[pair.symbol] = price
            } catch MarketDataError.quotaExceeded {
                throw MarketDataError.quotaExceeded
            } catch {
                print("[AlphaVantageProvider] Skipping \(pair.symbol): \(error.localizedDescription)")
            }
        }

        // Fetch gold (XAU/USD via CURRENCY_EXCHANGE_RATE)
        do {
            let price = try await fetchExchangeRate(
                from: Self.goldPair.from,
                to: Self.goldPair.to,
                symbol: Self.goldPair.symbol
            )
            result[Self.goldPair.symbol] = price
        } catch MarketDataError.quotaExceeded {
            throw MarketDataError.quotaExceeded
        } catch {
            print("[AlphaVantageProvider] Skipping \(Self.goldPair.symbol): \(error.localizedDescription)")
        }

        return result
    }

    // MARK: - Private Helpers

    /// Fetches a stock price via the GLOBAL_QUOTE function.
    private func fetchGlobalQuote(symbol: String) async throws -> MarketPrice {
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "function", value: "GLOBAL_QUOTE"),
            URLQueryItem(name: "symbol", value: symbol),
            URLQueryItem(name: "apikey", value: apiKey)
        ]
        guard let url = components.url else { throw MarketDataError.invalidURL }

        let data = try await performRequest(url: url)

        // CRITICAL: Check for quota/rate-limit 200-OK body BEFORE attempting real decode
        if let envelope = try? JSONDecoder().decode([String: String].self, from: data),
           envelope["Information"] != nil || envelope["Note"] != nil {
            throw MarketDataError.quotaExceeded
        }

        let decoded = try JSONDecoder().decode(AlphaVantageGlobalQuoteResponse.self, from: data)
        let quote = decoded.globalQuote

        // Strip "%" suffix and convert changePercent to Double
        let changeString = quote.changePercent.replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces)
        guard let price = Double(quote.price),
              let change = Double(changeString) else {
            throw MarketDataError.invalidData
        }

        return MarketPrice(
            symbol: symbol,
            currentPrice: price,
            dayChangePercent: change,
            timestamp: Date()
        )
    }

    /// Fetches a currency exchange rate (forex or gold) via the CURRENCY_EXCHANGE_RATE function.
    private func fetchExchangeRate(from: String, to: String, symbol: String) async throws -> MarketPrice {
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "function", value: "CURRENCY_EXCHANGE_RATE"),
            URLQueryItem(name: "from_currency", value: from),
            URLQueryItem(name: "to_currency", value: to),
            URLQueryItem(name: "apikey", value: apiKey)
        ]
        guard let url = components.url else { throw MarketDataError.invalidURL }

        let data = try await performRequest(url: url)

        // CRITICAL: Check for quota/rate-limit 200-OK body BEFORE attempting real decode
        if let envelope = try? JSONDecoder().decode([String: String].self, from: data),
           envelope["Information"] != nil || envelope["Note"] != nil {
            throw MarketDataError.quotaExceeded
        }

        let decoded = try JSONDecoder().decode(AlphaVantageExchangeRateResponse.self, from: data)
        guard let rate = Double(decoded.realtimeCurrencyExchangeRate.exchangeRate) else {
            throw MarketDataError.invalidData
        }

        return MarketPrice(
            symbol: symbol,
            currentPrice: rate,
            dayChangePercent: 0.0,  // CURRENCY_EXCHANGE_RATE does not provide 24h change
            timestamp: Date()
        )
    }

    /// Performs an HTTP GET, validates the response, and returns raw Data.
    private func performRequest(url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw MarketDataError.invalidResponse
        }
        if http.statusCode == 429 { throw MarketDataError.rateLimited }
        guard (200...299).contains(http.statusCode) else {
            throw MarketDataError.httpError(http.statusCode)
        }
        return data
    }
}
