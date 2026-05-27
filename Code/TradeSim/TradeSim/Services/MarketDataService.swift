import Foundation

actor MarketDataService {
    // MARK: - Observed State
    private(set) var prices: [String: MarketPrice] = [:]
    private(set) var isUsingCachedData: Bool = false
    private(set) var cacheTimestamp: Date? = nil
    private(set) var lastError: MarketDataError? = nil

    // MARK: - Dependencies
    private let pollingProviders: [any MarketDataProvider]   // CoinGecko + Finnhub
    private let onDemandProvider: AlphaVantageProvider       // Alpha Vantage only
    private let cache: PriceCacheService
    private var pollingTask: Task<Void, Never>?

    // MARK: - Init
    init(
        pollingProviders: [any MarketDataProvider] = [CoinGeckoProvider(), FinnhubProvider()],
        onDemandProvider: AlphaVantageProvider = AlphaVantageProvider(),
        cache: PriceCacheService = PriceCacheService()
    ) {
        self.pollingProviders = pollingProviders
        self.onDemandProvider = onDemandProvider
        self.cache = cache
        // Load persisted cache immediately on init
        if let cached = cache.load() {
            self.prices = cached.prices
            self.cacheTimestamp = cached.timestamp
            self.isUsingCachedData = true  // Will be set to false on first successful fetch
        }
    }

    // MARK: - Polling Control

    func startPolling() {
        pollingTask?.cancel()
        pollingTask = Task {
            // Fetch immediately on start, then every 30 seconds
            await fetchAllPolling()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                guard !Task.isCancelled else { break }
                await fetchAllPolling()
            }
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    // MARK: - On-Demand Fetch (Alpha Vantage — call sparingly)

    /// Call once at app launch and when user explicitly refreshes.
    /// Never call from the 30-second polling loop — 25 calls/day limit.
    func fetchOnDemand() async {
        do {
            let result = try await onDemandProvider.fetchPrices()
            if !result.isEmpty {
                prices.merge(result) { _, new in new }
                cacheTimestamp = Date()
                isUsingCachedData = false
                cache.save(prices: prices, timestamp: cacheTimestamp!)
            }
        } catch MarketDataError.quotaExceeded {
            lastError = .quotaExceeded
            isUsingCachedData = true
        } catch {
            lastError = .networkUnavailable
            isUsingCachedData = true
        }
    }

    // MARK: - Private Polling Implementation

    private func fetchAllPolling() async {
        var merged: [String: MarketPrice] = [:]
        await withTaskGroup(of: [String: MarketPrice].self) { group in
            for provider in pollingProviders {
                group.addTask {
                    do {
                        return try await provider.fetchPrices()
                    } catch {
                        return [:]
                    }
                }
            }
            for await result in group {
                merged.merge(result) { _, new in new }
            }
        }
        if !merged.isEmpty {
            prices.merge(merged) { _, new in new }
            cacheTimestamp = Date()
            isUsingCachedData = false
            lastError = nil
            cache.save(prices: prices, timestamp: cacheTimestamp!)
        } else {
            // All polling providers failed — use cached data
            isUsingCachedData = true
            if cacheTimestamp == nil, let cached = cache.load() {
                prices = cached.prices
                cacheTimestamp = cached.timestamp
            }
        }
    }

    // MARK: - Price Lookup (for TradingService)

    /// Returns the best-known price for a symbol (live or cached).
    func price(for symbol: String) -> MarketPrice? {
        prices[symbol]
    }
}
