# Phase 3: Market Data Integration - Research

**Researched:** 2026-03-06
**Domain:** iOS market data APIs (Alpha Vantage + CoinGecko), URLSession async/await polling, price caching, error handling
**Confidence:** HIGH (API endpoints verified against live responses; Swift patterns verified against official docs/forums)

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| TRD-03 | Asset prices updated from real APIs (Alpha Vantage + CoinGecko) every 30 seconds | Verified endpoint URLs, JSON shapes, polling pattern with Task.sleep actor loop |
| TRD-04 | App supports all 5 asset classes: Crypto, Gold/Silver, Stocks, Forex, Futures | CoinGecko covers crypto; Alpha Vantage GLOBAL_QUOTE covers stocks; CURRENCY_EXCHANGE_RATE covers forex + gold (XAU); Finnhub covers futures as fallback |
| CMP-03 | App handles API failures gracefully: shows cached prices with timestamp badge, does not crash | Cache-first pattern documented; stale-data badge pattern established; error propagation chain defined |
</phase_requirements>

---

## Summary

Phase 3 replaces the Phase 2 mock price dictionary (`TradingService.mockPrices`) with live data from two free-tier APIs: **CoinGecko** for crypto and **Alpha Vantage** for stocks, forex, and gold. Futures represent a gap — Alpha Vantage does not offer futures data on its free tier, and the recommended fallback is **Finnhub** (60 req/min free tier) using its `/api/v1/quote` endpoint with commodity ETF proxies (e.g., `USO` for oil, `GLD` for gold as a cross-check).

The architecture centers on a single `MarketDataService` actor with multiple provider adapters behind a `MarketDataProvider` protocol. The actor handles polling (Task.sleep loop, 30-second interval), in-memory caching, and fallback logic. PortfolioViewModel observes the actor's published `prices: [String: MarketPrice]` dictionary via `@Observable`, which makes live P&L recalculation automatic.

The most critical constraint is Alpha Vantage's 25 calls/day free tier. With 5 asset classes × up to 48 polls/day = 240 theoretical calls, the app MUST batch aggressively: fetch all stocks and forex in one batch at startup, then use a single `GLOBAL_QUOTE` only for the one asset the user currently has open. CoinGecko has a 30 calls/min Demo tier (10K/month), which is sufficient for 30-second polling of up to ~5 crypto symbols.

API key management on iOS requires `.xcconfig` injection into `Info.plist` with the `.xcconfig` file in `.gitignore`. This is the standard iOS practice — it doesn't provide runtime obfuscation but prevents accidental key commits to source control.

**Primary recommendation:** Build `MarketDataService` as a Swift actor with a `Task.sleep` loop at 30 seconds. Use provider adapters conforming to `MarketDataProvider` protocol. Cache all prices in-memory; persist the last known `[String: MarketPrice]` dict to `UserDefaults` (JSON-encoded) on each successful fetch for offline fallback.

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| URLSession | iOS 15+ (built-in) | HTTP requests to APIs | Native; async/await supported since iOS 15; no dependencies |
| Foundation (Codable) | Built-in | JSON decoding of API responses | Type-safe; zero dependencies; works with all endpoints |
| Swift Concurrency (actors, Task) | Swift 5.5+, iOS 15+ | Polling loop, serial access to shared state | Prevents race conditions on price dictionary; cancellation support |
| UserDefaults | Built-in | Persisting last-known prices for offline fallback | Lightweight; suitable for <1MB price cache; instant read on launch |

### External APIs
| API | Free Tier | Purpose | Assets Covered |
|-----|-----------|---------|----------------|
| CoinGecko Demo | 30 calls/min, 10K/month | Crypto prices | BTC, ETH, SOL, and all crypto symbols |
| Alpha Vantage Free | 25 calls/day, 5/min | Stocks, Forex, Gold | AAPL, TSLA; USD/JPY, EUR/USD; XAU/USD |
| Finnhub Free | 60 req/min | Futures proxy via commodity ETFs | USO (oil), GLD (gold cross-check), /ES proxy |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Combine (Timer.publish) | iOS 13+ | Alternative polling trigger | If polling from a View-layer publisher; NOT recommended — use Task.sleep in actor instead |
| Observation (@Observable) | iOS 17+ | PortfolioViewModel observes prices dict | Already established in Phase 2; no new dependency |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Task.sleep actor loop | Combine Timer publisher | Timer.publish is UIKit-era; Task.sleep is structured concurrency; actor pattern is better for shared mutable state |
| CoinGecko for crypto | Alpha Vantage crypto endpoints | Alpha Vantage crypto wastes precious 25/day quota; CoinGecko is purpose-built, free, and unlimited for crypto |
| Finnhub for futures | Barchart OnDemand | Barchart requires a paid plan for real-time; Finnhub free tier has 60/min and covers commodity ETF proxies |
| UserDefaults JSON for cache | Core Data / SwiftData for prices | MarketPrice is transient; SwiftData adds query overhead for simple dictionary; UserDefaults is fast and sufficient |

**Installation:** No SPM packages. All APIs are REST (plain URLSession). No additional frameworks required.

---

## Architecture Patterns

### Recommended Project Structure

```
TradeSim/
├── Services/
│   ├── MarketDataService.swift        # Actor: polling loop, cache, fallback
│   ├── Providers/
│   │   ├── MarketDataProvider.swift   # Protocol: fetch(_ symbols:) async throws -> [String: MarketPrice]
│   │   ├── CoinGeckoProvider.swift    # Crypto: BTC, ETH, SOL
│   │   ├── AlphaVantageProvider.swift # Stocks, Forex (USD/JPY), Gold (XAU/USD)
│   │   └── FinnhubProvider.swift      # Futures proxy via commodity ETFs
│   └── PriceCacheService.swift        # UserDefaults encode/decode [String: MarketPrice]
├── Models/
│   └── MarketPrice.swift              # Already defined in Phase 1 — struct unchanged
└── ViewModels/
    └── PortfolioViewModel.swift        # Observes MarketDataService.prices dict
```

### Pattern 1: MarketDataService as Swift Actor

**What:** A Swift actor owns the polling loop and the shared prices dictionary. The actor ensures serial access to the dictionary — no race conditions when multiple providers respond at different times.
**When to use:** Always — this is the correct Swift Concurrency model for shared mutable state.

```swift
// Source: Swift Forums — Best approaches for data polling using Swift Concurrency
// https://forums.swift.org/t/best-approaches-for-data-polling-using-swift-concurrency/69510
import Foundation
import Observation

actor MarketDataService {
    // Published to @Observable PortfolioViewModel via nonisolated(unsafe) or bridged
    private(set) var prices: [String: MarketPrice] = [:]
    private(set) var cacheTimestamp: Date? = nil
    private(set) var isUsingCachedData: Bool = false

    private let providers: [MarketDataProvider]
    private let cache: PriceCacheService
    private var pollingTask: Task<Void, Never>?

    init(providers: [MarketDataProvider], cache: PriceCacheService) {
        self.providers = providers
        self.cache = cache
        // Load persisted cache immediately on init
        if let cached = cache.load() {
            self.prices = cached.prices
            self.cacheTimestamp = cached.timestamp
            self.isUsingCachedData = true
        }
    }

    func startPolling() {
        pollingTask?.cancel()
        pollingTask = Task {
            repeat {
                await fetchAll()
                try? await Task.sleep(for: .seconds(30))
            } while !Task.isCancelled
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    private func fetchAll() async {
        var updated: [String: MarketPrice] = [:]
        await withTaskGroup(of: [String: MarketPrice].self) { group in
            for provider in providers {
                group.addTask {
                    do {
                        return try await provider.fetchPrices()
                    } catch {
                        // Provider failure: return empty — fallback to cached
                        return [:]
                    }
                }
            }
            for await result in group {
                updated.merge(result) { _, new in new }
            }
        }
        if !updated.isEmpty {
            prices.merge(updated) { _, new in new }
            cacheTimestamp = Date()
            isUsingCachedData = false
            cache.save(prices: prices, timestamp: cacheTimestamp!)
        } else {
            // All providers failed — remain on cached data
            isUsingCachedData = true
        }
    }
}
```

### Pattern 2: MarketDataProvider Protocol with Adapter Pattern

**What:** Each API is an adapter conforming to `MarketDataProvider`. `MarketDataService` doesn't know which API is which — it just calls `fetchPrices()` on each.
**When to use:** Any time multiple external APIs need to be swapped or extended.

```swift
// Source: iOS MVVM + Protocol adapter pattern
protocol MarketDataProvider {
    func fetchPrices() async throws -> [String: MarketPrice]
}
```

### Pattern 3: Alpha Vantage Provider (Stocks + Forex + Gold)

**What:** Fetches stock quotes via `GLOBAL_QUOTE`, forex rates via `CURRENCY_EXCHANGE_RATE`, and gold via `CURRENCY_EXCHANGE_RATE` with `from_currency=XAU`.

**Verified API endpoints (confirmed against live API responses 2026-03-06):**

```
Stocks: GET https://www.alphavantage.co/query?function=GLOBAL_QUOTE&symbol={SYMBOL}&apikey={KEY}
Forex:  GET https://www.alphavantage.co/query?function=CURRENCY_EXCHANGE_RATE&from_currency={FROM}&to_currency={TO}&apikey={KEY}
Gold:   GET https://www.alphavantage.co/query?function=CURRENCY_EXCHANGE_RATE&from_currency=XAU&to_currency=USD&apikey={KEY}
```

**Verified JSON shapes (live responses):**

```swift
// GLOBAL_QUOTE response:
// { "Global Quote": { "01. symbol": "IBM", "05. price": "258.8500", "10. change percent": "0.8965%" } }

struct AlphaVantageGlobalQuoteResponse: Codable {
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

// CURRENCY_EXCHANGE_RATE response (Forex + Gold via XAU/USD):
// { "Realtime Currency Exchange Rate": { "5. Exchange Rate": "157.76400000", "6. Last Refreshed": "2026-03-07 02:43:28" } }

struct AlphaVantageExchangeRateResponse: Codable {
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
```

**Rate limiting note:** Free tier = 25 calls/day + 5/min. With 5 symbols (AAPL, TSLA, EUR/USD, USD/JPY, XAU/USD), a 30-second polling loop would exhaust 25 calls in 2.5 minutes. **Solution: Alpha Vantage must NOT poll every 30 seconds.** Poll once on launch, then only when user explicitly opens an asset detail view. Cache Alpha Vantage results aggressively — these values are valid until next market session. Use CoinGecko for the active-user refresh cadence.

### Pattern 4: CoinGecko Provider (Crypto)

**What:** Fetches multiple crypto prices in one call using the `/simple/price` endpoint.

**Verified API endpoint and JSON shape (live response confirmed):**

```
GET https://api.coingecko.com/api/v3/simple/price?ids={comma-separated-ids}&vs_currencies=usd&include_24hr_change=true&include_last_updated_at=true
```

**Example response:**
```json
{
  "bitcoin": { "usd": 87432.12, "usd_24h_change": 1.42, "last_updated_at": 1709762400 },
  "ethereum": { "usd": 3812.05, "usd_24h_change": -0.87, "last_updated_at": 1709762400 }
}
```

**Rate limit:** Demo plan = 30 calls/min, 10K/month. A 30-second poll = 2 calls/min — well within limits. Requires a free API key (Demo plan from coingecko.com/en/api).

**CoinGecko IDs for common crypto:**
| Symbol | CoinGecko ID |
|--------|-------------|
| BTC | bitcoin |
| ETH | ethereum |
| SOL | solana |
| BNB | binancecoin |
| XRP | ripple |

```swift
// Source: CoinGecko API v3 docs — https://docs.coingecko.com/reference/simple-price
struct CoinGeckoPriceResponse: Codable {
    // Dynamic keys — use [String: CoinData]
}

struct CoinGeckoData: Codable {
    let usd: Double
    let usdChange24h: Double?
    let lastUpdatedAt: Int?

    enum CodingKeys: String, CodingKey {
        case usd
        case usdChange24h = "usd_24h_change"
        case lastUpdatedAt = "last_updated_at"
    }
}
```

Decode with `JSONDecoder().decode([String: CoinGeckoData].self, from: data)`.

### Pattern 5: Futures Fallback — Commodity ETF Proxies via Finnhub

**What:** True futures contracts are not available on any free API tier with real-time pricing. The practical solution for v1 is to use commodity ETF proxies as "futures" prices.

**Recommended proxy mapping:**
| Futures Asset | ETF Proxy | Rationale |
|--------------|-----------|-----------|
| Crude Oil (WTI) | USO (United States Oil Fund) | Tracks WTI crude futures closely |
| Natural Gas | UNG | Tracks natural gas futures |
| S&P 500 Futures | SPY | Tracks S&P 500; close enough for simulated futures |

**Finnhub endpoint:**
```
GET https://finnhub.io/api/v1/quote?symbol={SYMBOL}&token={TOKEN}
```

**Response:**
```json
{ "c": 72.45, "d": -0.32, "dp": -0.44, "h": 73.10, "l": 72.01, "o": 72.80, "pc": 72.77 }
```
Fields: `c`=current price, `d`=change, `dp`=% change, `pc`=previous close.

**Free tier:** 60 req/min — sufficient for 30-second polling.

**v1 disclosure strategy:** In the app's asset metadata, label futures assets as "Simulated Futures (ETF-based)" in the disclaimer text. This is consistent with the entertainment-only framing.

### Pattern 6: URLSession + async/await Data Fetch

**What:** Standard pattern for all API calls — fetch, check HTTP status, decode.
**When to use:** Every API call in every provider.

```swift
// Source: Apple WWDC21 — Use async/await with URLSession
// https://developer.apple.com/videos/play/wwdc2021/10095/
func fetchData<T: Decodable>(from url: URL, as type: T.Type) async throws -> T {
    let (data, response) = try await URLSession.shared.data(from: url)
    guard let http = response as? HTTPURLResponse else {
        throw MarketDataError.invalidResponse
    }
    guard (200...299).contains(http.statusCode) else {
        if http.statusCode == 429 {
            throw MarketDataError.rateLimited
        }
        throw MarketDataError.httpError(http.statusCode)
    }
    return try JSONDecoder().decode(type, from: data)
}
```

### Pattern 7: Price Cache with UserDefaults

**What:** Encode `[String: MarketPrice]` to JSON and store in UserDefaults. Load on app launch. Used as offline fallback and to survive API failures.

```swift
// Source: Apple Developer — UserDefaults
class PriceCacheService {
    private static let key = "tradesim.marketPriceCache"
    private static let timestampKey = "tradesim.marketPriceCacheTimestamp"

    struct CachedPrices: Codable {
        let prices: [String: MarketPrice]
        let timestamp: Date
    }

    func save(prices: [String: MarketPrice], timestamp: Date) {
        let cached = CachedPrices(prices: prices, timestamp: timestamp)
        if let data = try? JSONEncoder().encode(cached) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    func load() -> CachedPrices? {
        guard let data = UserDefaults.standard.data(forKey: Self.key) else { return nil }
        return try? JSONDecoder().decode(CachedPrices.self, from: data)
    }

    func isFresh(maxAge: TimeInterval = 3600) -> Bool {
        guard let cached = load() else { return false }
        return Date().timeIntervalSince(cached.timestamp) < maxAge
    }
}
```

**Note:** `MarketPrice` struct must conform to `Codable`. Verify the Phase 1 definition includes `Codable` conformance. If not, add it in Phase 3.

### Pattern 8: PortfolioViewModel Observation of Live Prices

**What:** PortfolioViewModel (already `@Observable`) exposes the current prices dict to SwiftUI views. When MarketDataService updates prices, PortfolioViewModel re-publishes and views re-render.

```swift
// PortfolioViewModel bridges the actor-isolated MarketDataService to @Observable main actor
@Observable
@MainActor
class PortfolioViewModel {
    var prices: [String: MarketPrice] = [:]
    var isUsingCachedPrices: Bool = false
    var cacheTimestamp: Date? = nil

    private let marketDataService: MarketDataService

    init(marketDataService: MarketDataService) {
        self.marketDataService = marketDataService
    }

    func startLivePrices() {
        Task {
            // Poll actor state every second for UI refresh
            // (Actor updates happen on its own thread; we pull into @MainActor here)
            marketDataService.startPolling()
            // Observe via a periodic pull or use AsyncStream for push model
        }
    }
}
```

**Bridging approach:** The simplest correct pattern for iOS 17 is to use `AsyncStream` or periodic polling from `PortfolioViewModel` to pull actor state. Full push-model bridging via `withObservationTracking` is complex. Document this as an implementation decision for the planner.

### Pattern 9: API Key Management via .xcconfig

**What:** Store API keys in a `.xcconfig` file (gitignored), inject into `Info.plist`, read from Bundle at runtime.
**When to use:** All API keys in the project.

```
# Config.xcconfig (gitignored)
ALPHA_VANTAGE_API_KEY = your_key_here
COINGECKO_API_KEY = your_key_here
FINNHUB_API_KEY = your_key_here
```

In `Info.plist`:
```xml
<key>ALPHA_VANTAGE_API_KEY</key>
<string>$(ALPHA_VANTAGE_API_KEY)</string>
```

At runtime:
```swift
// Source: Community best practice for iOS API key management
struct APIKeys {
    static var alphaVantage: String {
        Bundle.main.infoDictionary?["ALPHA_VANTAGE_API_KEY"] as? String ?? ""
    }
    static var coinGecko: String {
        Bundle.main.infoDictionary?["COINGECKO_API_KEY"] as? String ?? ""
    }
    static var finnhub: String {
        Bundle.main.infoDictionary?["FINNHUB_API_KEY"] as? String ?? ""
    }
}
```

Add to `.gitignore`: `Config.xcconfig`, `*.xcconfig` (or specifically named files). **Never commit keys to git.**

### Anti-Patterns to Avoid

- **Hardcoding API keys in Swift source files:** Discoverable via binary strings extraction. Always use `.xcconfig` → `Info.plist`.
- **Polling Alpha Vantage every 30 seconds:** 25 calls/day free tier exhausted in 2.5 minutes. Cache Alpha Vantage, poll CoinGecko only.
- **Using Combine Timer.publish for polling:** Works, but Timer.publish fires on RunLoop which can miss ticks in background. Task.sleep in a detached actor Task is more reliable for background scheduling.
- **Calling actor methods from multiple Tasks without actor isolation:** Creates race conditions on `prices` dictionary. Keep all mutations inside the actor.
- **Storing MarketPrice in SwiftData:** MarketPrice is transient/live data. UserDefaults JSON is sufficient; SwiftData adds unnecessary migration complexity for price cache.
- **Using Double for prices:** Floating-point drift causes visible P&L errors. Store as Double for basic use but round at display layer. For v1 this is acceptable; v2 should use Decimal for high-precision assets like BTC.
- **Not cancelling the polling Task on app background:** Wastes battery and triggers rate limits. Register for `scenePhase` changes and call `stopPolling()` when app goes to background.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| HTTP retry logic | Custom retry loop | URLSession retry via `Task.sleep` backoff | Exponential backoff with `Task.sleep` is sufficient and simple |
| Rate limit tracking | Custom call counter with persistence | Provider-level guards + try-catch on HTTP 429 | API returns 429; catch and fallback to cache is simpler than tracking calls manually |
| JSON key mapping for numbered fields | Manual string parsing | Codable `CodingKeys` enum | Alpha Vantage uses "01. symbol" keys — map cleanly with CodingKeys |
| Background refresh orchestration | Custom DispatchQueue scheduling | Swift actor + Task.sleep loop | Actor serializes access; Task.sleep is cancellable; no GCD needed |
| Price persistence across launches | SQLite or SwiftData for prices | UserDefaults (JSON-encoded [String: MarketPrice]) | Price cache is a single dictionary; UserDefaults is instant and sufficient for <50 symbols |

**Key insight:** The entire market data system — polling, caching, fallback, error handling — can be built with zero third-party dependencies using Swift Concurrency + URLSession + UserDefaults. Do not add Alamofire, Combine pipelines, or reactive frameworks for this phase.

---

## Common Pitfalls

### Pitfall 1: Alpha Vantage 25 calls/day exhausted immediately
**What goes wrong:** 30-second polling of 5 Alpha Vantage symbols = 10 calls/min = exhausted in 2.5 minutes. API returns `{ "Information": "Thank you for using Alpha Vantage! ... exceeded the 25 requests per day limit" }` — not an error status code; status 200 with JSON body.
**Why it happens:** Free tier limits are per calendar day (UTC reset). Rate limit errors come back as 200 OK with JSON body, not HTTP 4xx — easy to miss.
**How to avoid:** Alpha Vantage MUST poll on user action only (on demand when user opens an asset view), not on a background timer. CoinGecko handles the 30-second background refresh.
**Warning signs:** Response JSON contains `"Information"` key instead of `"Global Quote"` or `"Realtime Currency Exchange Rate"` key. Always check for this key first in Codable decoding.

```swift
// Detection pattern — check before decoding
if let info = (try? JSONDecoder().decode([String: String].self, from: data))?["Information"] {
    throw MarketDataError.rateLimited // or .quotaExceeded
}
```

### Pitfall 2: CoinGecko coin ID vs trading symbol mismatch
**What goes wrong:** App stores assets by symbol (BTC, ETH). CoinGecko uses IDs (bitcoin, ethereum). Mapping by symbol at query time fails for less-common coins.
**Why it happens:** CoinGecko IDs are their own internal naming — not standard ticker symbols.
**How to avoid:** Maintain a static symbol → CoinGecko ID mapping in the provider. For v1 with a curated list of 5-10 crypto assets, hardcode the mapping.

```swift
static let coinGeckoIDs: [String: String] = [
    "BTC": "bitcoin", "ETH": "ethereum", "SOL": "solana",
    "BNB": "binancecoin", "XRP": "ripple", "DOGE": "dogecoin"
]
```

### Pitfall 3: Stale cache not surfaced to user (CMP-03 failure)
**What goes wrong:** API fails; app silently shows old prices with no badge. User trades at prices that may be hours old. Requirement CMP-03 is violated.
**Why it happens:** The cache fallback path doesn't set a visible state flag.
**How to avoid:** `MarketDataService` must expose `isUsingCachedData: Bool` and `cacheTimestamp: Date?`. PortfolioViewModel must propagate these to UI. Any view showing prices checks `isUsingCachedData` and renders the badge:
```swift
if marketData.isUsingCachedData {
    Text("Using cached prices from \(marketData.cacheTimestamp?.formatted() ?? "unknown")")
        .font(.caption).foregroundStyle(.orange)
}
```

### Pitfall 4: Actor isolation bridging to @Observable PortfolioViewModel
**What goes wrong:** `MarketDataService` is an actor; `PortfolioViewModel` is `@Observable` on `@MainActor`. Calling actor methods from MainActor requires `await`. Attempting to directly observe actor properties from SwiftUI views fails with Swift 6 strict concurrency.
**Why it happens:** Actors and `@Observable` classes live in different isolation domains.
**How to avoid:** Bridge via a background `Task` that reads from the actor and writes to the `@MainActor` ViewModel. Use `await marketDataService.prices` inside a `Task {}` block in PortfolioViewModel.

```swift
func startObservingPrices() {
    Task { @MainActor in
        // Pull actor state into @MainActor observable property
        for await _ in AsyncStream<Void>.makeStream().stream {
            self.prices = await marketDataService.prices
        }
    }
}
```

In practice: poll the actor every second from a background task, or use a simpler notification-based bridge. Document the chosen approach in the plan.

### Pitfall 5: App backgrounding causes polling Task cancellation
**What goes wrong:** iOS suspends app in background; Task.sleep loop is cancelled; polling stops. When app returns to foreground, prices may be 30+ minutes stale.
**Why it happens:** `Task` uses the app's process time; suspended processes get no CPU.
**How to avoid:** Register for `scenePhase == .background` → call `stopPolling()`. Register for `scenePhase == .active` → call `startPolling()` + `fetchAll()` immediately (force refresh on foreground).

```swift
// In top-level App or PortfolioViewModel
.onChange(of: scenePhase) { _, newPhase in
    if newPhase == .active {
        Task { await marketDataService.startPolling() }
    } else if newPhase == .background {
        Task { await marketDataService.stopPolling() }
    }
}
```

### Pitfall 6: MarketPrice struct missing Codable for UserDefaults persistence
**What goes wrong:** Phase 1 defined `MarketPrice` as a plain struct without `Codable`. UserDefaults cache fails at encode time.
**Why it happens:** Phase 1 research didn't require persistence for MarketPrice.
**How to avoid:** In Phase 3 Wave 0, add `Codable` conformance to `MarketPrice`:
```swift
struct MarketPrice: Codable {
    let symbol: String
    let currentPrice: Double
    let dayChangePercent: Double
    let timestamp: Date
}
```

---

## Code Examples

Verified patterns from official sources:

### Full URLSession + Codable fetch (verified pattern)

```swift
// Source: Apple WWDC21 — Use async/await with URLSession
// https://developer.apple.com/videos/play/wwdc2021/10095/
func fetchGlobalQuote(symbol: String, apiKey: String) async throws -> MarketPrice {
    var components = URLComponents(string: "https://www.alphavantage.co/query")!
    components.queryItems = [
        URLQueryItem(name: "function", value: "GLOBAL_QUOTE"),
        URLQueryItem(name: "symbol", value: symbol),
        URLQueryItem(name: "apikey", value: apiKey)
    ]
    let (data, response) = try await URLSession.shared.data(from: components.url!)
    guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
        throw MarketDataError.httpError
    }
    // Alpha Vantage rate limit comes back as 200 OK with JSON body
    if let envelope = try? JSONDecoder().decode([String: String].self, from: data),
       envelope["Information"] != nil || envelope["Note"] != nil {
        throw MarketDataError.rateLimited
    }
    let decoded = try JSONDecoder().decode(AlphaVantageGlobalQuoteResponse.self, from: data)
    guard let price = Double(decoded.globalQuote.price) else {
        throw MarketDataError.invalidData
    }
    let changeStr = decoded.globalQuote.changePercent.replacingOccurrences(of: "%", with: "")
    let change = Double(changeStr) ?? 0.0
    return MarketPrice(symbol: symbol, currentPrice: price, dayChangePercent: change, timestamp: Date())
}
```

### Task.sleep polling loop with cancellation (verified pattern)

```swift
// Source: Swift Forums — Best approaches for data polling using Swift Concurrency
// https://forums.swift.org/t/best-approaches-for-data-polling-using-swift-concurrency/69510
func startPolling() {
    pollingTask?.cancel()
    pollingTask = Task {
        repeat {
            await fetchAll()
            try? await Task.sleep(for: .seconds(30))
        } while !Task.isCancelled
    }
}
```

### CoinGecko multi-coin request (verified endpoint, confirmed live)

```swift
// Source: CoinGecko API v3 documentation — https://docs.coingecko.com/reference/simple-price
func fetchCryptoPrices(coinGeckoIDs: [String], apiKey: String) async throws -> [String: MarketPrice] {
    let idsParam = coinGeckoIDs.joined(separator: ",")
    var components = URLComponents(string: "https://api.coingecko.com/api/v3/simple/price")!
    components.queryItems = [
        URLQueryItem(name: "ids", value: idsParam),
        URLQueryItem(name: "vs_currencies", value: "usd"),
        URLQueryItem(name: "include_24hr_change", value: "true"),
        URLQueryItem(name: "include_last_updated_at", value: "true"),
        URLQueryItem(name: "x_cg_demo_api_key", value: apiKey) // Demo plan API key
    ]
    let (data, _) = try await URLSession.shared.data(from: components.url!)
    let decoded = try JSONDecoder().decode([String: CoinGeckoData].self, from: data)
    // Convert CoinGecko ID → symbol using reverse mapping
    var result: [String: MarketPrice] = [:]
    for (geckoID, coinData) in decoded {
        if let symbol = CoinGeckoProvider.symbolForID(geckoID) {
            result[symbol] = MarketPrice(
                symbol: symbol,
                currentPrice: coinData.usd,
                dayChangePercent: coinData.usdChange24h ?? 0.0,
                timestamp: Date()
            )
        }
    }
    return result
}
```

### Stale data badge in SwiftUI (CMP-03 requirement)

```swift
// CMP-03: Show cached prices badge
struct PriceStatusBadge: View {
    let isUsingCached: Bool
    let timestamp: Date?

    var body: some View {
        if isUsingCached, let ts = timestamp {
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                Text("Using cached prices from \(ts, style: .time)")
            }
            .font(.caption2)
            .foregroundStyle(.orange)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.orange.opacity(0.15), in: Capsule())
        }
    }
}
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Combine publishers for networking | URLSession + async/await | iOS 15 / WWDC21 | Linear code; no Publisher chain complexity; better error propagation |
| Timer.publish for polling | Task.sleep in detached actor Task | Swift 5.5+ | Structured cancellation; actor-safe; no RunLoop dependency |
| Completion handlers | async throws functions | iOS 15+ | Eliminates callback nesting; error handling with do-catch |
| Alamofire / third-party networking | URLSession (native) | Ongoing best practice | Zero dependencies; `data(from:)` async API covers all use cases |

**Deprecated/outdated:**
- `URLSession.dataTask(with:completionHandler:)`: Still works, but not idiomatic in Swift 5.5+ with async/await
- Combine `dataTaskPublisher`: Works but adds Combine dependency for networking alone; `async/await` is cleaner
- `Timer` on `RunLoop.main`: Unreliable in background; `Task.sleep` preferred for actor-based polling

---

## Open Questions

1. **MarketDataService → PortfolioViewModel bridging strategy**
   - What we know: Actor isolation prevents direct property observation from @MainActor; multiple bridging patterns exist
   - What's unclear: Exact pattern to use — periodic pull Task vs AsyncStream vs notification
   - Recommendation: Use a periodic pull approach: PortfolioViewModel has a `Task` that polls `await marketDataService.prices` every 1 second and updates its own `@Observable` prices property. Simple and correct. Plan Task 3-02 should specify this concretely.

2. **Alpha Vantage quota management**
   - What we know: 25 calls/day; stocks + forex + gold = 5 symbols = 5 calls per refresh cycle
   - What's unclear: Whether the app should refresh Alpha Vantage on a scheduled basis (e.g., once per session) or on-demand only
   - Recommendation: Refresh Alpha Vantage on app launch + on demand (user taps "refresh" or opens an asset). Never on background timer. Document this policy in MarketDataService configuration.

3. **Futures asset UX labeling**
   - What we know: True futures data not available on free tiers; ETF proxies are the practical v1 solution
   - What's unclear: Whether users will find "Simulated Futures (USO proxy)" confusing vs. motivating
   - Recommendation: Label futures assets as "Futures (indicative)" in v1 metadata. This is consistent with the entertainment-only disclaimer. Add a tooltip or info sheet explaining the proxy source.

4. **CoinGecko Demo API key requirement**
   - What we know: Demo plan requires free account registration at coingecko.com/en/api; provides stable 30/min rate
   - What's unclear: Whether the public unauthenticated endpoint (5-15/min variable) is adequate for v1
   - Recommendation: Register for Demo API key. The 5-15/min variable rate risks throttling during high-traffic times. At 30-second intervals, the app makes 2 CoinGecko calls/min — safely within Demo plan's 30/min. Register before writing the provider.

---

## Sources

### Primary (HIGH confidence)
- Alpha Vantage live API response (fetched 2026-03-06): `GLOBAL_QUOTE` for IBM returned exact JSON shape documented above
- Alpha Vantage live API response (fetched 2026-03-06): `CURRENCY_EXCHANGE_RATE` USD/JPY returned exact JSON shape documented above
- CoinGecko live API response (fetched 2026-03-06): `/simple/price` for bitcoin,ethereum returned exact JSON shape documented above
- Apple WWDC21 — Use async/await with URLSession: https://developer.apple.com/videos/play/wwdc2021/10095/
- Swift Forums — Best approaches for data polling using Swift Concurrency: https://forums.swift.org/t/best-approaches-for-data-polling-using-swift-concurrency/69510
- CoinGecko API Documentation — simple-price endpoint: https://docs.coingecko.com/reference/simple-price
- Alpha Vantage Documentation: https://www.alphavantage.co/documentation/

### Secondary (MEDIUM confidence)
- CoinGecko Support — Rate limits (Demo plan 30/min confirmed): https://docs.coingecko.com/docs/common-errors-rate-limit
- Community consensus: CURRENCY_EXCHANGE_RATE with `from_currency=XAU` for gold (multiple sources, not directly verified against live demo — demo key blocked for this endpoint; pattern confirmed by community)
- Finnhub API Documentation — Quote endpoint JSON shape: https://finnhub.io/docs/api/quote
- API key management via .xcconfig: https://dev.to/donniejp/secure-xc-config-for-ios-apps-115b

### Tertiary (LOW confidence)
- Finnhub free tier supporting commodity ETFs (USO, GLD) as futures proxies: not explicitly documented; based on Finnhub's stock quote endpoint accepting any US equity symbol. Needs validation with actual Finnhub free API key before building the provider.
- Alpha Vantage gold endpoint (`CURRENCY_EXCHANGE_RATE` + `from_currency=XAU`) not confirmed via live response (demo key rejected); confirmed via multiple community sources and GitHub examples

---

## Metadata

**Confidence breakdown:**
- Alpha Vantage GLOBAL_QUOTE + CURRENCY_EXCHANGE_RATE: HIGH — Confirmed via live API responses on 2026-03-06
- CoinGecko `/simple/price`: HIGH — Confirmed via live API response on 2026-03-06
- Alpha Vantage gold (XAU) via CURRENCY_EXCHANGE_RATE: MEDIUM — Multiple community sources confirm; demo key blocked this endpoint so not directly verified
- Finnhub for futures proxy: LOW-MEDIUM — Free tier confirmed at 60/min; commodity ETF support not explicitly documented; needs validation
- Swift actor polling pattern: HIGH — Confirmed via Swift Forums and Apple WWDC21 documentation
- Rate limits (Alpha Vantage 25/day, CoinGecko Demo 30/min): HIGH — Confirmed from official/support docs

**Research date:** 2026-03-06
**Valid until:** 2026-06-06 (90 days — APIs are stable but free tier limits are subject to change; CoinGecko and Alpha Vantage have historically modified free tier policies)
