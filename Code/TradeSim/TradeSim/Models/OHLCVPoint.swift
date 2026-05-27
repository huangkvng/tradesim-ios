import Foundation

/// A single OHLCV candlestick data point.
/// `isIndicative` is true when data is mock/estimated (gold, futures, API fallbacks).
/// Replaces ChartPoint for candlestick rendering; ChartPoint remains for legacy line chart fallback.
struct OHLCVPoint: Identifiable {
    let id: UUID
    let date: Date
    let open: Double
    let high: Double
    let low: Double
    let close: Double
    /// Volume in base units. May be 0.0 for forex (not available in API).
    let volume: Double
    /// When true, data is estimated/mock rather than from a live API.
    let isIndicative: Bool

    init(id: UUID = UUID(), date: Date, open: Double, high: Double,
         low: Double, close: Double, volume: Double, isIndicative: Bool = false) {
        self.id = id
        self.date = date
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
        self.isIndicative = isIndicative
    }

    /// True when close >= open (green/bullish candle). Used for TradingView color scheme.
    var isGreen: Bool { close >= open }
}
