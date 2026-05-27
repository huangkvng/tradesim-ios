# Phase 12: Advanced Charts & Indicators - Research

**Researched:** 2026-03-18
**Domain:** Swift Charts candlestick rendering, Twelve Data API, client-side technical indicators, CoinGecko OHLC
**Confidence:** HIGH (architecture patterns), MEDIUM (indicator formulas), HIGH (API structure)

---

## Summary

Phase 12 upgrades AssetDetailView from a simple 30-day line chart to a professional candlestick chart with 10 timeframes and 10 toggleable indicators. The project already has the iOS 17 Swift Charts framework in use (PriceChartView uses LineMark), which is the correct foundation — Swift Charts RectangleMark + RuleMark combination produces professional candlesticks without third-party dependencies. No new Swift packages are needed.

The Twelve Data API (key already in Config.xcconfig as `TWELVE_DATA_API_KEY`) provides OHLCV data via `GET /time_series` with intervals `1h`, `4h`, `1day`, `1week`, `1month` matching the required timeframes. YTD and ALL timeframes are implemented via `start_date`/`end_date` parameters computed client-side. CoinGecko provides crypto OHLC via its `/coins/{id}/ohlc` endpoint (free tier, automatic granularity). All 10 technical indicators (MA, EMA, RSI, MACD, Bollinger Bands, Volume, Stochastic, ATR, VWAP) are computed client-side from OHLCV arrays — no additional API calls required.

The crosshair tooltip uses iOS 17's `chartXSelection(value: $selectedDate)` modifier, which replaces the old `chartOverlay` + DragGesture pattern. A `RuleMark` at the selected date with an `.annotation` overlay displays the OHLCV callout. The TradingView dark theme is implemented via SwiftUI `.background(Color(hex: "#131722"))` on the chart container and explicit `foregroundStyle` on each mark type.

**Primary recommendation:** Build a new `CandlestickChartView` (replacing PriceChartView in AssetDetailView) using Swift Charts RectangleMark + RuleMark, extend `ChartPoint` to `OHLCVPoint`, create a `TwelveDataService` actor for non-crypto OHLCV, extend `PriceHistoryService` to route OHLCV by assetType, and implement all 10 indicators in a pure-Swift `IndicatorEngine` struct.

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| TRD-03 | Asset prices updated from real API (Alpha Vantage + CoinGecko) with 30-second cycle | Extended: Twelve Data replaces Alpha Vantage for OHLCV history; CoinGecko extended via OHLC endpoint for crypto candlestick data |
| TRD-04 | App supports all 5 asset classes: Crypto, Gold/Silver, Stocks, Forex, Futures | Twelve Data covers stocks/forex/gold/futures via time_series; CoinGecko covers crypto via /ohlc; routing by assetType in PriceHistoryService is the established pattern |
</phase_requirements>

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Swift Charts (`import Charts`) | iOS 17+ built-in | Candlestick rendering (RectangleMark + RuleMark), line overlays for indicators, chartXSelection | Already used in PriceChartView; no new dependency; iOS 17 target confirmed |
| Twelve Data REST API | v1 (free tier, 800 req/day) | OHLCV time_series for stocks/forex/gold/futures across all intervals | API key already in Config.xcconfig; free tier sufficient for chart loads (1 credit/symbol) |
| CoinGecko REST API | v3 (demo tier) | OHLC endpoint `/coins/{id}/ohlc` for crypto candlestick data | Already used in project; free tier returns [timestamp, open, high, low, close] arrays |
| URLSession + async/await | iOS 17 built-in | HTTP networking | Established project pattern; no third-party networking |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| SwiftUI `Color(hex:)` extension | Project-defined | TradingView dark theme colors (#131722, #26a69a, #ef5350) | Needed for candlestick coloring and chart background |
| `Foundation.Calendar` | Built-in | Computing start_date for YTD, 1Y, 5Y, ALL timeframe requests | YTD = Jan 1 of current year; ALL = earliest available data |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Swift Charts RectangleMark | SciChart iOS | SciChart has native candlestick but costs money; Swift Charts is free and sufficient |
| Client-side indicator computation | Twelve Data built-in indicator endpoint | Built-in endpoints cost extra API credits and require additional network calls; client-side is instant once OHLCV is loaded |
| CoinGecko /ohlc | Twelve Data crypto endpoint | Twelve Data free tier has 800 req/day cap; CoinGecko crypto is already established in project with no daily cap on demo key |

**No new Swift packages required.** All rendering and computation uses built-in frameworks.

---

## Architecture Patterns

### Recommended Project Structure
```
Models/
├── OHLCVPoint.swift          # Extended ChartPoint with open/high/low/close/volume
├── ChartTimeframe.swift      # Enum: 1H, 4H, 1D, 1W, 1M, 3M, 1Y, 5Y, ALL, YTD
├── ChartIndicator.swift      # Enum: MA20, MA50, MA200, EMA20, RSI, MACD, BB, Volume, Stochastic, ATR, VWAP

Services/
├── TwelveDataService.swift   # Actor: fetches OHLCV from Twelve Data API, caches per symbol+timeframe
├── PriceHistoryService.swift # Extended: add fetchOHLCV(for:timeframe:) routing method

ViewModels/
├── ChartViewModel.swift      # @Observable: owns OHLCVPoint[], selected timeframe, active indicators, selectedCandle

Views/Components/
├── CandlestickChartView.swift    # Swift Charts candlestick rendering + crosshair
├── IndicatorEngine.swift         # Pure struct, all 10 indicator computations (no UI)
├── TimeframeSelectorView.swift   # Horizontal scrollable pill buttons
├── IndicatorToggleView.swift     # Sheet: toggle checkboxes for 10 indicators
```

### Pattern 1: OHLCVPoint Data Model
**What:** Extended chart data point with all five OHLCV fields replacing close-only `ChartPoint`.
**When to use:** Anywhere candlestick data is needed. `ChartPoint` is still used for the existing line chart fallback.
**Example:**
```swift
// OHLCVPoint.swift
struct OHLCVPoint: Identifiable {
    let id: UUID
    let date: Date
    let open: Double
    let high: Double
    let low: Double
    let close: Double
    let volume: Double

    var isGreen: Bool { close >= open }
}
```

### Pattern 2: Candlestick with RectangleMark + RuleMark
**What:** Two RectangleMarks per candle — thin wick (high–low), thick body (open–close). Color determined by `isGreen`.
**When to use:** The main chart body. Render one candle per OHLCVPoint.
**Example:**
```swift
// Source: Swift with Majid — mastering-charts-in-swiftui-custom-marks
// Applied to OHLCVPoint array
Chart(candles) { candle in
    // Wick: high to low (thin)
    RectangleMark(
        x: .value("Date", candle.date),
        yStart: .value("Low", candle.low),
        yEnd: .value("High", candle.high),
        width: 2
    )
    .foregroundStyle(candle.isGreen ? Color(hex: "#26a69a") : Color(hex: "#ef5350"))

    // Body: open to close (wide)
    RectangleMark(
        x: .value("Date", candle.date),
        yStart: .value("Open", candle.open),
        yEnd: .value("Close", candle.close),
        width: 8
    )
    .foregroundStyle(candle.isGreen ? Color(hex: "#26a69a") : Color(hex: "#ef5350"))
}
.chartYScale(domain: .automatic(includesZero: false))
.background(Color(hex: "#131722"))
```

### Pattern 3: Indicator Overlay as LineMark
**What:** MA, EMA, Bollinger Bands, MACD, RSI rendered as `LineMark` series on the same Chart. RSI and MACD need a secondary scale (separate sub-chart below) because their value range (0–100 for RSI) clashes with price scale.
**When to use:** MA, EMA, Bollinger Bands overlay on the price chart directly. RSI, MACD, Stochastic, ATR go in a sub-chart below.
**Example:**
```swift
// Overlay indicator on price chart (MA20)
if activeIndicators.contains(.ma20) {
    ForEach(indicatorEngine.ma20(candles), id: \.date) { pt in
        LineMark(x: .value("Date", pt.date), y: .value("MA20", pt.value))
            .foregroundStyle(.yellow)
            .lineStyle(StrokeStyle(lineWidth: 1.5))
            .interpolationMethod(.linear)
    }
}
```

### Pattern 4: iOS 17 chartXSelection Crosshair
**What:** Bind user touch/drag to a `Date?` state, render a vertical RuleMark at selected position, and show an OHLCV tooltip annotation.
**When to use:** The crosshair tooltip interaction on the candlestick chart.
**Example:**
```swift
// Source: Swift with Majid — mastering-charts-in-swiftui-selection
@State private var selectedDate: Date? = nil

Chart(candles) { candle in
    // ... candlestick marks ...
    if let selectedDate {
        RuleMark(x: .value("Selected", selectedDate))
            .foregroundStyle(.white.opacity(0.3))
            .annotation(position: .automatic, overflowResolution: .init(x: .fit, y: .disabled)) {
                if let candle = candles.first(where: { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }) {
                    OHLCVTooltipView(candle: candle)
                }
            }
    }
}
.chartXSelection(value: $selectedDate)
```

### Pattern 5: Twelve Data API URL Construction
**What:** Build the time_series URL per symbol and timeframe. Use `start_date`/`end_date` for YTD/ALL/multi-year views.
**When to use:** TwelveDataService for every non-crypto OHLCV fetch.
**Example:**
```swift
// Source: Twelve Data official docs — https://twelvedata.com/docs#time-series
func buildURL(symbol: String, timeframe: ChartTimeframe) -> URL? {
    var components = URLComponents(string: "https://api.twelvedata.com/time_series")!
    var queryItems: [URLQueryItem] = [
        .init(name: "symbol", value: symbol),
        .init(name: "interval", value: timeframe.twelveDataInterval),
        .init(name: "apikey", value: APIKeys.twelveData),
        .init(name: "format", value: "JSON")
    ]
    switch timeframe {
    case .oneHour:   queryItems.append(.init(name: "outputsize", value: "60"))
    case .fourHour:  queryItems.append(.init(name: "outputsize", value: "60"))
    case .oneDay:    queryItems.append(.init(name: "outputsize", value: "90"))
    case .oneWeek:   queryItems.append(.init(name: "outputsize", value: "52"))
    case .oneMonth:  queryItems.append(.init(name: "outputsize", value: "24"))
    case .threeMonth: queryItems.append(.init(name: "outputsize", value: "90"))
    case .oneYear:
        queryItems += startDateItems(yearsBack: 1, interval: "1day")
    case .fiveYear:
        queryItems += startDateItems(yearsBack: 5, interval: "1week")
    case .ytd:
        queryItems += ytdDateItems(interval: "1day")
    case .all:
        queryItems += startDateItems(yearsBack: 20, interval: "1month")
    }
    components.queryItems = queryItems
    return components.url
}
```

### Pattern 6: ChartTimeframe Enum with API Interval Mapping
```swift
// ChartTimeframe.swift
enum ChartTimeframe: String, CaseIterable, Identifiable {
    case oneHour = "1H"
    case fourHour = "4H"
    case oneDay = "1D"
    case oneWeek = "1W"
    case oneMonth = "1M"
    case threeMonth = "3M"
    case oneYear = "1Y"
    case fiveYear = "5Y"
    case all = "ALL"
    case ytd = "YTD"

    var id: String { rawValue }

    // Twelve Data API interval string
    var twelveDataInterval: String {
        switch self {
        case .oneHour:    return "1h"
        case .fourHour:   return "4h"
        case .oneDay:     return "1day"
        case .oneWeek:    return "1week"
        case .oneMonth:   return "1month"
        case .threeMonth: return "1day"   // 3 months of daily candles
        case .oneYear:    return "1day"   // 1 year of daily candles
        case .fiveYear:   return "1week"  // 5 years of weekly candles
        case .all:        return "1month" // all time in monthly candles
        case .ytd:        return "1day"   // YTD in daily candles
        }
    }
}
```

### Pattern 7: APIKeys Extension for Twelve Data
```swift
// APIKeys.swift — add to existing enum
static var twelveData: String {
    Bundle.main.infoDictionary?["TWELVE_DATA_API_KEY"] as? String ?? ""
}
```
The key `TWELVE_DATA_API_KEY = f7bf930422b54b559bed82336e37d6be` is already in Config.xcconfig. Only the APIKeys.swift accessor needs to be added.

### Anti-Patterns to Avoid
- **Calling Twelve Data on every timeframe switch without caching:** 800 req/day depletes quickly. Cache per `symbol + timeframe` key with a 1-hour TTL. Use the same `CacheEntry` pattern from `PriceHistoryService`.
- **Putting RSI/MACD on the price chart's Y-axis:** RSI is 0–100; price axis is $45,000+. Overlay indicators must use `.chartYAxis(.hidden)` or a separate `Chart` view below with its own scale.
- **Computing indicators in the View body:** All indicator math belongs in `IndicatorEngine` struct methods, called from `ChartViewModel`. Calling in body causes recomputation on every render.
- **Using `chartOverlay` + DragGesture for crosshair on iOS 17+:** The iOS 17 `chartXSelection` modifier replaces this entirely with one line. Old pattern is verbose and error-prone.
- **Fetching Twelve Data for crypto assets:** CoinGecko `/coins/{id}/ohlc` is already the established project pattern for crypto. Mixing providers per asset type is the correct architecture.
- **Requesting `outputsize=5000` for all timeframes:** Only ALL/multi-year timeframes need large outputs. Short timeframes (1H: 60 candles, 1D: 90 candles) should use small outputsize to avoid slow loads and wasted credits.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Candlestick chart widget | Custom UIView with Core Graphics drawing | Swift Charts RectangleMark + RuleMark | Swift Charts handles axis labels, scaling, dark mode, accessibility automatically |
| Touch/drag crosshair gesture recognizer | UIGestureRecognizer bridged via UIViewRepresentable | `chartXSelection(value: $selectedDate)` (iOS 17) | Single modifier handles all gesture logic; bind to state, React to changes |
| EMA computation | Custom iterative EMA | Client-side implementation using multiplier = 2/(period+1) | Only ~10 lines; no library needed; standard formula |
| Date range calculation for YTD/1Y/5Y | Manual string formatting | `Calendar.current.date(byAdding: .year, value: -N, to: Date())` + `DateFormatter` | Standard Foundation pattern used throughout the project |
| Separate oscillator chart layout | Custom UIStackView | Two stacked SwiftUI `Chart` views in a `VStack` | RSI/MACD sub-chart is just another `Chart` view below the main chart; no custom layout needed |

**Key insight:** Every hard problem in this phase (candlestick rendering, touch interaction, indicator math) has a standard iOS/Swift solution that requires less code than a custom build.

---

## Common Pitfalls

### Pitfall 1: Y-Axis Flat Line on Large-Value Assets
**What goes wrong:** BTC at $60,000 with a daily range of ±$500 renders as a flat line when `includesZero: true`.
**Why it happens:** Swift Charts defaults to a Y-axis starting at zero.
**How to avoid:** Apply `.chartYScale(domain: .automatic(includesZero: false))` — already established in PriceChartView.
**Warning signs:** Chart renders but all candles look identical in height.

### Pitfall 2: Twelve Data 800 Credit Daily Limit Exhausted
**What goes wrong:** Each timeframe switch for each asset costs 1 credit. With 10 timeframes × 18 assets, naive fetching burns the day's quota in one session.
**Why it happens:** No caching between timeframe switches.
**How to avoid:** Cache responses with a `symbol+timeframe` key and 1-hour TTL. Only fetch when the cache is empty or stale. For the first load, only fetch the default timeframe (1D).
**Warning signs:** API returns `{"code": 429, "message": "You have run out of API credits for the current day."}`.

### Pitfall 3: RSI/MACD on Price Y-Axis
**What goes wrong:** Indicator values (RSI 0–100) are microscopic compared to stock prices ($100–$60,000).
**Why it happens:** All LineMark series in one Chart share the same Y-axis scale.
**How to avoid:** Place RSI, MACD, Stochastic, ATR in a separate `Chart` view below the candlestick chart. Use a `VStack` with fixed heights (candlestick: 280pt, oscillator panel: 100pt). Bollinger Bands, MA, EMA, VWAP are price-scale and DO overlay on the main chart.
**Warning signs:** Toggle RSI and the entire candlestick chart collapses to a tiny band at the top.

### Pitfall 4: chartXSelection Binding Type Mismatch
**What goes wrong:** `chartXSelection` expects the binding type to match the X-axis value type exactly. If X is `Date`, binding must be `Date?`; if X is `String`, binding must be `String?`.
**Why it happens:** Swift Charts infers the selection type from the axis data type.
**How to avoid:** Declare `@State private var selectedDate: Date?` and ensure the X marks use `.value("Date", candle.date)` — a `Date` type, not a string or index.
**Warning signs:** Compiler error "cannot convert value of type 'String?' to 'Date?'" or selection never updates.

### Pitfall 5: Insufficient Candles for Indicator Warm-Up
**What goes wrong:** MA(200) requires 200 data points before it produces a valid value. If only 90 candles are fetched for 1Y timeframe, MA(200) returns no data.
**Why it happens:** Indicator period longer than data window.
**How to avoid:** For MA(200), fetch at minimum 200 + 20 candles. For the 1Y/1D view, use `outputsize=250` (trading days). Guard in `IndicatorEngine` by returning empty array if `closes.count < period` rather than crashing.
**Warning signs:** MA(200) line is missing or only spans a small portion of the chart.

### Pitfall 6: Twelve Data Returns Descending Order (Newest First)
**What goes wrong:** Twelve Data time_series returns candles with the newest date first. All indicator calculations require chronological (oldest-first) order.
**Why it happens:** API default sort is reverse chronological.
**How to avoid:** Always call `.reversed()` on the values array after decoding, or sort by date ascending before passing to `IndicatorEngine`.
**Warning signs:** Indicators compute from wrong end; MA line is a mirror image.

### Pitfall 7: CoinGecko OHLC Granularity Not Matching Requested Timeframe
**What goes wrong:** CoinGecko free tier automatically determines candle granularity. Requesting 7 days returns 4-hour candles, not daily. Requesting 1 day returns 30-minute candles.
**Why it happens:** Free tier `interval` parameter is ignored (paid only); granularity is auto-selected by `days` param.
**How to avoid:** Map each ChartTimeframe to the appropriate CoinGecko `days` value and document the expected granularity. For 1D timeframe, use `days=1` (returns 30-min candles). For 1W, use `days=7` (4-hour candles). For 1M/3M, use `days=30`/`days=90` (4-hour candles). Accept that crypto will have different candle density than other assets on some timeframes.
**Warning signs:** "1D" view shows many tiny candles when user expects hourly or 30-min bars.

---

## Code Examples

### Twelve Data Response Decoding

```swift
// Source: Twelve Data docs — https://twelvedata.com/docs#time-series
// Response JSON shape: { "meta": {...}, "values": [...], "status": "ok" }
struct TwelveDataResponse: Decodable {
    let status: String
    let values: [TwelveDataCandle]
}

struct TwelveDataCandle: Decodable {
    let datetime: String
    let open: String
    let high: String
    let low: String
    let close: String
    let volume: String  // NOTE: may be "0" for forex
}
// All price fields are String in the API response — must convert to Double
```

### CoinGecko OHLC Response Decoding

```swift
// Source: CoinGecko docs — https://docs.coingecko.com/reference/coins-id-ohlc
// Response: [[timestamp_ms, open, high, low, close], ...]
// URL: https://api.coingecko.com/api/v3/coins/{id}/ohlc?vs_currency=usd&days=30
let ohlcArray = try JSONSerialization.jsonObject(with: data) as? [[Double]]
let points = ohlcArray?.compactMap { arr -> OHLCVPoint? in
    guard arr.count >= 5 else { return nil }
    return OHLCVPoint(
        date: Date(timeIntervalSince1970: arr[0] / 1000),
        open: arr[1], high: arr[2], low: arr[3], close: arr[4],
        volume: 0  // CoinGecko /ohlc does not include volume
    )
} ?? []
```

### IndicatorEngine — EMA Computation

```swift
// Client-side EMA: multiplier = 2 / (period + 1)
// First EMA value = SMA of first `period` closes
// Subsequent: price * multiplier + previous_ema * (1 - multiplier)
static func ema(closes: [Double], period: Int) -> [Double] {
    guard closes.count >= period else { return [] }
    let multiplier = 2.0 / Double(period + 1)
    // Seed with SMA
    var result = [closes.prefix(period).reduce(0, +) / Double(period)]
    for price in closes.dropFirst(period) {
        result.append(price * multiplier + result.last! * (1 - multiplier))
    }
    return result
}
```

### IndicatorEngine — RSI Computation

```swift
// RSI(14) — Wilder's smoothing
// 1. Initial avg gain/loss = simple mean of first 14 period changes
// 2. Subsequent: smoothed avg = (prev_avg * 13 + current) / 14
static func rsi(closes: [Double], period: Int = 14) -> [Double] {
    guard closes.count > period else { return [] }
    var gains: [Double] = [], losses: [Double] = []
    for i in 1..<closes.count {
        let change = closes[i] - closes[i-1]
        gains.append(max(change, 0))
        losses.append(max(-change, 0))
    }
    var avgGain = gains.prefix(period).reduce(0, +) / Double(period)
    var avgLoss = losses.prefix(period).reduce(0, +) / Double(period)
    var result: [Double] = []
    for i in period..<gains.count {
        avgGain = (avgGain * Double(period - 1) + gains[i]) / Double(period)
        avgLoss = (avgLoss * Double(period - 1) + losses[i]) / Double(period)
        let rs = avgLoss == 0 ? 100.0 : avgGain / avgLoss
        result.append(100 - (100 / (1 + rs)))
    }
    return result
}
```

### IndicatorEngine — Bollinger Bands

```swift
// BB(20, 2): middle = SMA(20), upper = middle + 2*stddev, lower = middle - 2*stddev
static func bollingerBands(closes: [Double], period: Int = 20, stddevMultiplier: Double = 2.0)
    -> (middle: [Double], upper: [Double], lower: [Double]) {
    guard closes.count >= period else { return ([], [], []) }
    var middle: [Double] = [], upper: [Double] = [], lower: [Double] = []
    for i in (period-1)..<closes.count {
        let slice = closes[(i-period+1)...i]
        let mean = slice.reduce(0, +) / Double(period)
        let variance = slice.map { pow($0 - mean, 2) }.reduce(0, +) / Double(period)
        let sd = sqrt(variance)
        middle.append(mean)
        upper.append(mean + stddevMultiplier * sd)
        lower.append(mean - stddevMultiplier * sd)
    }
    return (middle, upper, lower)
}
```

### IndicatorEngine — MACD

```swift
// MACD(12, 26, 9):
// macdLine = EMA(12) - EMA(26)
// signalLine = EMA(9) of macdLine
// histogram = macdLine - signalLine
// NOTE: EMA(12) and EMA(26) have different lengths; align by offsetting shorter
static func macd(closes: [Double], fast: Int = 12, slow: Int = 26, signal: Int = 9)
    -> (macd: [Double], signal: [Double], histogram: [Double]) {
    let emaFast = ema(closes: closes, period: fast)
    let emaSlow = ema(closes: closes, period: slow)
    let offset = emaFast.count - emaSlow.count
    let macdLine = zip(emaFast.dropFirst(offset), emaSlow).map { $0 - $1 }
    let signalLine = ema(closes: macdLine, period: signal)
    let histOffset = macdLine.count - signalLine.count
    let histogram = zip(macdLine.dropFirst(histOffset), signalLine).map { $0 - $1 }
    return (macdLine, signalLine, histogram)
}
```

### IndicatorEngine — VWAP

```swift
// VWAP = cumulative(typical_price * volume) / cumulative(volume)
// typical_price = (high + low + close) / 3
// Reset daily (VWAP is an intraday concept; for multi-day charts, compute per-bar VWAP)
static func vwap(candles: [OHLCVPoint]) -> [Double] {
    var cumulativeTPV = 0.0
    var cumulativeVolume = 0.0
    return candles.map { candle in
        let tp = (candle.high + candle.low + candle.close) / 3
        cumulativeTPV += tp * candle.volume
        cumulativeVolume += candle.volume
        return cumulativeVolume == 0 ? tp : cumulativeTPV / cumulativeVolume
    }
}
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `chartOverlay` + DragGesture for selection | `chartXSelection(value: $binding)` | iOS 17 / WWDC23 | Single modifier replaces 20+ lines of gesture code |
| Line-only price chart (PriceChartView) | Candlestick via RectangleMark + RuleMark | iOS 16 (Charts introduced) | Professional OHLCV display without custom drawing |
| Alpha Vantage TIME_SERIES_DAILY for chart data | Twelve Data `time_series` with interval param | Phase 12 | Multi-timeframe support; single API for all intervals |
| 30-day close-price history | Full OHLCV with selectable timeframes | Phase 12 | RSI, MACD, Bollinger Bands all require OHLCV |

**Deprecated/outdated in this phase:**
- `ChartPoint` (close-only): Replaced by `OHLCVPoint` for candlestick data. Keep `ChartPoint` for fallback line chart display.
- `PriceHistoryService.fetchHistory(for:)` returning `[ChartPoint]`: Extended to add `fetchOHLCV(for:timeframe:)` returning `[OHLCVPoint]`. The old method can remain for backward compat with non-chart views.

---

## Open Questions

1. **Twelve Data OHLCV for gold (XAUUSD) and futures (OILFUT, SP500FUT)**
   - What we know: Twelve Data supports forex via `EURUSD`, gold via `XAU/USD` (note slash format), and futures via specific exchange symbols
   - What's unclear: The exact symbol format for `XAUUSD` in Twelve Data (may need to be `XAU/USD`); OILFUT may need to be the Twelve Data futures symbol (e.g., `CL1!` for crude oil)
   - Recommendation: The TwelveDataService should gracefully fall back to mock OHLCV (same LCG pattern as PriceHistoryService.generateMockHistory) when the symbol is unrecognized. Test XAUUSD vs XAU/USD at implementation time.

2. **Twelve Data free tier and 1H/4H data availability**
   - What we know: 800 req/day, 8 req/minute; 1h and 4h intervals are documented as supported
   - What's unclear: Whether intraday data (1h, 4h) is available on the free Basic plan or requires a paid tier
   - Recommendation: Test the 1H fetch at implementation time. If intraday is paywalled, fall back to 1D as the minimum timeframe on free tier and display a "Upgrade required for intraday data" message.

3. **VWAP on multi-day timeframes (1W, 1M, 1Y)**
   - What we know: VWAP is technically an intraday indicator (resets daily); applying it to daily/weekly candles produces a cumulative VWAP that most traders call meaningless
   - What's unclear: Whether the spec intends a true intraday VWAP or a "cumulative VWAP" across the visible chart window
   - Recommendation: Implement as cumulative VWAP across all visible candles (simplest interpretation). Label it "CVWAP" for multi-day timeframes to be transparent.

4. **CoinGecko OHLC for 1H timeframe**
   - What we know: CoinGecko free tier with `days=1` returns 30-minute candles (not hourly)
   - What's unclear: How to present "1H" timeframe for crypto when CoinGecko free tier doesn't support hourly interval
   - Recommendation: Map 1H crypto to `days=1` (30-min candles); show a tooltip "Crypto: 30-min bars" for the 1H view. This is transparent and avoids needing Twelve Data for crypto.

---

## Sources

### Primary (HIGH confidence)
- Twelve Data official docs: https://twelvedata.com/docs#time-series — time_series parameters, intervals, response structure
- CoinGecko official docs: https://docs.coingecko.com/reference/coins-id-ohlc — OHLC endpoint parameters, free tier granularity
- Apple Developer WWDC23: https://developer.apple.com/videos/play/wwdc2023/10037/ — chartXSelection modifier (iOS 17)
- Swift with Majid (custom marks): https://swiftwithmajid.com/2023/01/26/mastering-charts-in-swiftui-custom-marks/ — RectangleMark + ChartContent candlestick pattern

### Secondary (MEDIUM confidence)
- Swift with Majid (selection): https://swiftwithmajid.com/2023/07/18/mastering-charts-in-swiftui-selection/ — chartXSelection binding pattern
- Twelve Data support: https://support.twelvedata.com/en/articles/5656039-how-to-get-historical-prices — start_date/end_date usage
- Twelve Data pricing: https://twelvedata.com/pricing — 800 req/day free tier confirmed

### Tertiary (LOW confidence — verify at implementation)
- Twelve Data free tier intraday availability: needs runtime validation for 1h/4h intervals
- Gold/futures symbol format in Twelve Data: `XAU/USD` vs `XAUUSD` — unconfirmed

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — Swift Charts is confirmed in the existing codebase; Twelve Data key is in Config.xcconfig; no new packages needed
- Architecture patterns: HIGH — RectangleMark + RuleMark pattern is documented in Apple's official WWDC sessions and Swift with Majid (authoritative community source); chartXSelection is Apple WWDC23 confirmed
- Indicator formulas: MEDIUM — formulas are standard financial mathematics verified against multiple sources; Swift code patterns derived from well-known algorithms; no Swift library source available for direct verification
- API structure: HIGH — Twelve Data docs confirm interval mapping and response structure; CoinGecko OHLC endpoint confirmed

**Research date:** 2026-03-18
**Valid until:** 2026-04-18 (Twelve Data API structure is stable; Swift Charts iOS 17 API is stable)
