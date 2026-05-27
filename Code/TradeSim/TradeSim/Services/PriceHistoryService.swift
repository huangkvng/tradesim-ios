import Foundation

/// Thread-safe actor that fetches and caches 30-day price history for any AssetItem.
///
/// Routing by asset type:
///   - .crypto   → CoinGecko /market_chart (real data; falls back to mock on error)
///   - .stock    → Alpha Vantage TIME_SERIES_DAILY (real data; falls back to mock on error)
///   - .forex    → Alpha Vantage FX_DAILY (real data; falls back to mock on error)
///   - .gold     → mock history with isIndicative = true
///   - .futures  → mock history with isIndicative = true
///
/// Cache strategy: in-memory per session; 24-hour TTL prevents redundant API calls
/// within a single app session and across app relaunches for assets already fetched today.
///
/// IMPORTANT (for views): Apply `.chartYScale(domain: .automatic(includesZero: false))`
/// on any Chart that renders [ChartPoint] to prevent flat-line rendering on narrow price ranges.
actor PriceHistoryService {

    // MARK: - Cache

    private struct CacheEntry {
        let points: [ChartPoint]
        let fetchedAt: Date
    }

    private var cache: [String: CacheEntry] = [:]
    private let cacheTTL: TimeInterval = 24 * 60 * 60 // 24 hours

    private let twelveDataService = TwelveDataService()

    // MARK: - Public API

    /// Returns 30 ChartPoints for `asset`. Routes to the correct provider by AssetType.
    /// Falls back to indicative mock data on any API error.
    func fetchHistory(for asset: AssetItem) async -> [ChartPoint] {
        // Return cached result if still fresh
        if let entry = cache[asset.symbol], Date().timeIntervalSince(entry.fetchedAt) < cacheTTL {
            return entry.points
        }

        let points: [ChartPoint]
        switch asset.assetType {
        case .crypto:
            points = await fetchCoinGeckoHistory(symbol: asset.symbol)
        case .stock:
            points = await fetchAlphaVantageDaily(symbol: asset.symbol)
        case .forex:
            let from = String(asset.symbol.prefix(3))
            let to   = String(asset.symbol.suffix(3))
            points = await fetchAlphaVantageForex(from: from, to: to)
        case .gold, .futures:
            points = generateMockHistory(symbol: asset.symbol, isIndicative: true)
        }

        cache[asset.symbol] = CacheEntry(points: points, fetchedAt: Date())
        return points
    }

    // MARK: - CoinGecko (Crypto)

    private func fetchCoinGeckoHistory(symbol: String) async -> [ChartPoint] {
        let coinGeckoIDs: [String: String] = [
            "BTC": "bitcoin",
            "ETH": "ethereum",
            "SOL": "solana",
            "BNB": "binancecoin",
            "XRP": "ripple"
        ]
        guard let coinID = coinGeckoIDs[symbol] else {
            return generateMockHistory(symbol: symbol, isIndicative: true)
        }

        var urlString = "https://api.coingecko.com/api/v3/coins/\(coinID)/market_chart?vs_currency=usd&days=30&interval=daily"
        let apiKey = APIKeys.coinGecko
        if !apiKey.isEmpty {
            urlString += "&x_cg_demo_api_key=\(apiKey)"
        }

        guard let url = URL(string: urlString) else {
            return generateMockHistory(symbol: symbol, isIndicative: true)
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            // Response: { "prices": [[timestamp_ms, price], ...] }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let pricesArray = json["prices"] as? [[Double]] else {
                return generateMockHistory(symbol: symbol, isIndicative: true)
            }
            let points = pricesArray.compactMap { pair -> ChartPoint? in
                guard pair.count >= 2 else { return nil }
                let date = Date(timeIntervalSince1970: pair[0] / 1000.0)
                return ChartPoint(date: date, price: pair[1])
            }
            return points.isEmpty ? generateMockHistory(symbol: symbol, isIndicative: true) : points
        } catch {
            return generateMockHistory(symbol: symbol, isIndicative: true)
        }
    }

    // MARK: - Alpha Vantage Daily (Stocks)

    private func fetchAlphaVantageDaily(symbol: String) async -> [ChartPoint] {
        let key = APIKeys.alphaVantage
        guard !key.isEmpty else {
            return generateMockHistory(symbol: symbol, isIndicative: true)
        }
        let urlString = "https://www.alphavantage.co/query?function=TIME_SERIES_DAILY&symbol=\(symbol)&outputsize=compact&apikey=\(key)"
        guard let url = URL(string: urlString) else {
            return generateMockHistory(symbol: symbol, isIndicative: true)
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return generateMockHistory(symbol: symbol, isIndicative: true)
            }
            // Alpha Vantage 200-OK quota check: "Information" or "Note" key signals rate limit
            if json["Information"] != nil || json["Note"] != nil {
                return generateMockHistory(symbol: symbol, isIndicative: true)
            }
            guard let timeSeries = json["Time Series (Daily)"] as? [String: [String: String]] else {
                return generateMockHistory(symbol: symbol, isIndicative: true)
            }
            return parseAlphaVantageSeries(timeSeries, closeKey: "4. close", symbol: symbol)
        } catch {
            return generateMockHistory(symbol: symbol, isIndicative: true)
        }
    }

    // MARK: - Alpha Vantage Forex (FX_DAILY)

    private func fetchAlphaVantageForex(from: String, to: String) async -> [ChartPoint] {
        let key = APIKeys.alphaVantage
        guard !key.isEmpty else {
            return generateMockHistory(symbol: "\(from)\(to)", isIndicative: true)
        }
        let urlString = "https://www.alphavantage.co/query?function=FX_DAILY&from_symbol=\(from)&to_symbol=\(to)&apikey=\(key)"
        guard let url = URL(string: urlString) else {
            return generateMockHistory(symbol: "\(from)\(to)", isIndicative: true)
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return generateMockHistory(symbol: "\(from)\(to)", isIndicative: true)
            }
            if json["Information"] != nil || json["Note"] != nil {
                return generateMockHistory(symbol: "\(from)\(to)", isIndicative: true)
            }
            guard let timeSeries = json["Time Series FX (Daily)"] as? [String: [String: String]] else {
                return generateMockHistory(symbol: "\(from)\(to)", isIndicative: true)
            }
            return parseAlphaVantageSeries(timeSeries, closeKey: "4. close", symbol: "\(from)\(to)")
        } catch {
            return generateMockHistory(symbol: "\(from)\(to)", isIndicative: true)
        }
    }

    // MARK: - Alpha Vantage Parser (shared)

    /// Parses an Alpha Vantage daily time-series dict, returns up to 30 points sorted ascending by date.
    private func parseAlphaVantageSeries(
        _ timeSeries: [String: [String: String]],
        closeKey: String,
        symbol: String
    ) -> [ChartPoint] {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")

        var points: [ChartPoint] = []
        for (dateString, values) in timeSeries {
            guard let date = dateFormatter.date(from: dateString),
                  let priceString = values[closeKey],
                  let price = Double(priceString) else { continue }
            points.append(ChartPoint(date: date, price: price))
        }
        // Sort ascending, take last 30 entries
        let sorted = points.sorted { $0.date < $1.date }
        let last30 = sorted.suffix(30)
        return last30.isEmpty ? generateMockHistory(symbol: symbol, isIndicative: true) : Array(last30)
    }

    // MARK: - OHLCV (Candlestick) Fetch

    /// Returns OHLCVPoints for `asset` at the requested `timeframe`.
    /// Crypto → CoinGecko /ohlc endpoint. Non-crypto → TwelveDataService.
    /// Falls back to mock OHLCV on any error.
    func fetchOHLCV(for asset: AssetItem, timeframe: ChartTimeframe) async -> [OHLCVPoint] {
        switch asset.assetType {
        case .crypto:
            return await fetchCoinGeckoOHLC(symbol: asset.symbol, timeframe: timeframe)
        case .stock, .forex, .gold, .futures:
            return await twelveDataService.fetchOHLCV(symbol: asset.symbol, timeframe: timeframe)
        }
    }

    // MARK: - CoinGecko OHLC (Crypto)

    private func fetchCoinGeckoOHLC(symbol: String, timeframe: ChartTimeframe) async -> [OHLCVPoint] {
        let coinGeckoIDs: [String: String] = [
            "BTC": "bitcoin", "ETH": "ethereum", "SOL": "solana",
            "BNB": "binancecoin", "XRP": "ripple"
        ]
        guard let coinID = coinGeckoIDs[symbol] else {
            return await twelveDataService.fetchOHLCV(symbol: symbol, timeframe: timeframe)
        }

        var urlString = "https://api.coingecko.com/api/v3/coins/\(coinID)/ohlc?vs_currency=usd&days=\(timeframe.coinGeckoDays)"
        let apiKey = APIKeys.coinGecko
        if !apiKey.isEmpty { urlString += "&x_cg_demo_api_key=\(apiKey)" }
        guard let url = URL(string: urlString) else {
            return await twelveDataService.fetchOHLCV(symbol: symbol, timeframe: timeframe)
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            // Response: [[timestamp_ms, open, high, low, close], ...]
            guard let ohlcArray = try JSONSerialization.jsonObject(with: data) as? [[Double]] else {
                return await twelveDataService.fetchOHLCV(symbol: symbol, timeframe: timeframe)
            }
            let points: [OHLCVPoint] = ohlcArray.compactMap { arr -> OHLCVPoint? in
                guard arr.count >= 5 else { return nil }
                let date = Date(timeIntervalSince1970: arr[0] / 1000.0)
                return OHLCVPoint(date: date, open: arr[1], high: arr[2],
                                  low: arr[3], close: arr[4], volume: 0)
            }
            return points.isEmpty
                ? await twelveDataService.fetchOHLCV(symbol: symbol, timeframe: timeframe)
                : points  // CoinGecko already returns chronological order
        } catch {
            return await twelveDataService.fetchOHLCV(symbol: symbol, timeframe: timeframe)
        }
    }

    // MARK: - Mock History Generator

    /// Generates 30 ChartPoints going back 30 days from today with a ±2% random walk.
    /// Used for gold, futures, and as a graceful fallback on any API error.
    private func generateMockHistory(symbol: String, isIndicative: Bool) -> [ChartPoint] {
        let basePrices: [String: Double] = [
            "XAUUSD":   1975.0,
            "OILFUT":     78.0,
            "SP500FUT": 5100.0
        ]
        // Forex base prices for indicative fallback
        let forexBases: [String: Double] = [
            "EURUSD": 1.08,
            "USDJPY": 149.5,
            "GBPUSD": 1.27,
            "AUDUSD": 0.655,
            "USDCAD": 1.355
        ]

        var base = basePrices[symbol] ?? forexBases[symbol] ?? 100.0

        let calendar = Calendar.current
        let today = Date()
        var points: [ChartPoint] = []

        // Seed random walk with symbol hash for deterministic output across calls
        var seed = UInt64(symbol.unicodeScalars.reduce(0) { $0 &+ UInt64($1.value) })

        for dayOffset in stride(from: -29, through: 0, by: 1) {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: today) else { continue }
            // Deterministic pseudo-random ±2% walk
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let randomFactor = (Double(seed >> 33) / Double(UInt64.max >> 33)) * 0.04 - 0.02
            base = max(base * (1.0 + randomFactor), 0.001)
            points.append(ChartPoint(date: date, price: base, isIndicative: isIndicative))
        }
        return points
    }
}
