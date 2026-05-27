import Foundation

/// Thread-safe actor that fetches and caches OHLCV candlestick data from Twelve Data API.
///
/// Coverage: stocks, forex, gold, futures. Crypto is handled by PriceHistoryService (CoinGecko).
/// Cache: in-memory per session with 1-hour TTL per symbol+timeframe key.
/// Fallback: mock OHLCV (LCG random walk, deterministic per symbol) on any API error.
///
/// CRITICAL: Twelve Data returns values newest-first. Always reverse before passing to IndicatorEngine.
actor TwelveDataService {

    // MARK: - Cache

    private struct CacheEntry {
        let points: [OHLCVPoint]
        let fetchedAt: Date
    }

    private var cache: [String: CacheEntry] = [:]
    private let cacheTTL: TimeInterval = 60 * 60 // 1 hour

    // MARK: - Symbol Mapping

    /// Maps internal AssetCatalog symbols to Twelve Data API symbols.
    private let symbolMap: [String: String] = [
        "XAUUSD":   "XAU/USD",
        "OILFUT":   "CL1!",
        "SP500FUT": "ES1!"
        // Stocks and forex use symbol as-is
    ]

    // MARK: - Public API

    /// Returns OHLCV candles for `symbol` at the requested `timeframe`.
    /// Routes to Twelve Data API; falls back to mock on error.
    func fetchOHLCV(symbol: String, timeframe: ChartTimeframe) async -> [OHLCVPoint] {
        let cacheKey = "\(symbol):\(timeframe.rawValue)"
        if let entry = cache[cacheKey], Date().timeIntervalSince(entry.fetchedAt) < cacheTTL {
            return entry.points
        }

        let apiSymbol = symbolMap[symbol] ?? symbol
        let points: [OHLCVPoint]

        if let url = buildURL(apiSymbol: apiSymbol, timeframe: timeframe) {
            points = await fetchFromAPI(url: url, symbol: symbol, timeframe: timeframe)
        } else {
            points = generateMockOHLCV(symbol: symbol, timeframe: timeframe)
        }

        cache[cacheKey] = CacheEntry(points: points, fetchedAt: Date())
        return points
    }

    // MARK: - URL Builder

    private func buildURL(apiSymbol: String, timeframe: ChartTimeframe) -> URL? {
        guard !APIKeys.twelveData.isEmpty else { return nil }
        var components = URLComponents(string: "https://api.twelvedata.com/time_series")!
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "symbol",     value: apiSymbol),
            URLQueryItem(name: "interval",   value: timeframe.twelveDataInterval),
            URLQueryItem(name: "apikey",     value: APIKeys.twelveData),
            URLQueryItem(name: "format",     value: "JSON"),
            URLQueryItem(name: "outputsize", value: "\(timeframe.twelveDataOutputsize)")
        ]

        // YTD and multi-year timeframes use start_date instead of outputsize
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")

        switch timeframe {
        case .ytd:
            let jan1 = calendar.date(from: calendar.dateComponents([.year], from: Date()))!
            queryItems.append(URLQueryItem(name: "start_date", value: formatter.string(from: jan1)))
        case .fiveYear:
            let fiveYearsAgo = calendar.date(byAdding: .year, value: -5, to: Date())!
            queryItems.append(URLQueryItem(name: "start_date", value: formatter.string(from: fiveYearsAgo)))
        case .all:
            let twentyYearsAgo = calendar.date(byAdding: .year, value: -20, to: Date())!
            queryItems.append(URLQueryItem(name: "start_date", value: formatter.string(from: twentyYearsAgo)))
        default:
            break
        }

        components.queryItems = queryItems
        return components.url
    }

    // MARK: - API Fetch

    private func fetchFromAPI(url: URL, symbol: String, timeframe: ChartTimeframe) async -> [OHLCVPoint] {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)

            struct TwelveDataResponse: Decodable {
                let status: String?
                let code: Int?       // present on error (e.g. 429)
                let values: [TwelveDataCandle]?
            }
            struct TwelveDataCandle: Decodable {
                let datetime: String
                let open: String
                let high: String
                let low: String
                let close: String
                let volume: String?
            }

            let response = try JSONDecoder().decode(TwelveDataResponse.self, from: data)

            // API error (rate limit, bad symbol, etc.)
            if let code = response.code, code != 200 {
                return generateMockOHLCV(symbol: symbol, timeframe: timeframe)
            }
            guard let candles = response.values, !candles.isEmpty else {
                return generateMockOHLCV(symbol: symbol, timeframe: timeframe)
            }

            let dateFormatter = DateFormatter()
            // Twelve Data datetime format differs by interval: "2024-01-15" for daily, "2024-01-15 14:00:00" for intraday
            let isIntraday = (timeframe == .oneHour || timeframe == .fourHour)
            dateFormatter.dateFormat = isIntraday ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd"
            dateFormatter.locale = Locale(identifier: "en_US_POSIX")

            let points: [OHLCVPoint] = candles.compactMap { candle in
                guard let date = dateFormatter.date(from: candle.datetime),
                      let open  = Double(candle.open),
                      let high  = Double(candle.high),
                      let low   = Double(candle.low),
                      let close = Double(candle.close) else { return nil }
                let volume = Double(candle.volume ?? "0") ?? 0.0
                return OHLCVPoint(date: date, open: open, high: high,
                                  low: low, close: close, volume: volume)
            }

            if points.isEmpty { return generateMockOHLCV(symbol: symbol, timeframe: timeframe) }

            // CRITICAL: Twelve Data returns newest-first; reverse for chronological order (Pitfall 6)
            return points.reversed()

        } catch {
            return generateMockOHLCV(symbol: symbol, timeframe: timeframe)
        }
    }

    // MARK: - Mock OHLCV Generator

    /// Deterministic ±2% LCG random walk. Same symbol+timeframe always returns the same shape.
    /// Used for gold, futures, and as graceful fallback on any API error.
    private func generateMockOHLCV(symbol: String, timeframe: ChartTimeframe) -> [OHLCVPoint] {
        let basePrices: [String: Double] = [
            "XAUUSD": 1975.0, "OILFUT": 78.0, "SP500FUT": 5100.0,
            "EURUSD": 1.08, "USDJPY": 149.5, "GBPUSD": 1.27,
            "AUDUSD": 0.655, "USDCAD": 1.355,
            "AAPL": 185.0, "TSLA": 175.0, "MSFT": 415.0, "GOOGL": 175.0, "AMZN": 185.0,
            "BTC": 65000.0, "ETH": 3500.0, "SOL": 140.0, "BNB": 380.0, "XRP": 0.55
        ]
        var base = basePrices[symbol] ?? 100.0
        let count = min(timeframe.twelveDataOutputsize, 120)
        let calendar = Calendar.current
        let now = Date()

        var seed = UInt64(symbol.unicodeScalars.reduce(0) { $0 &+ UInt64($1.value) })
        var points: [OHLCVPoint] = []

        for i in stride(from: -(count - 1), through: 0, by: 1) {
            guard let date = calendar.date(byAdding: .day, value: i, to: now) else { continue }
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let change = (Double(seed >> 33) / Double(UInt64.max >> 33)) * 0.04 - 0.02
            base = max(base * (1.0 + change), 0.001)
            let range = base * 0.01
            let open  = base - range * 0.3
            let close = base + range * 0.3
            let high  = max(open, close) + range * 0.4
            let low   = min(open, close) - range * 0.4
            points.append(OHLCVPoint(date: date, open: open, high: high,
                                     low: low, close: close, volume: 0, isIndicative: true))
        }
        return points
    }
}
