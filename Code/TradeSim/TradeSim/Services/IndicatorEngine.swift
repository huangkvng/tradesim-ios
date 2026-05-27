import Foundation

/// Pure stateless computation engine for all 10 technical indicators.
/// All methods are static and operate on plain arrays of Double or OHLCVPoint.
/// Guards for insufficient data: methods return [] when closes.count < required period.
/// IMPORTANT: Input arrays must be chronological (oldest first). TwelveDataService.fetchOHLCV
/// guarantees this via .reversed() after API decode.
struct IndicatorEngine {

    // MARK: - Output Types

    struct IndicatorPoint: Identifiable {
        let id: UUID
        let date: Date
        let value: Double
        init(date: Date, value: Double) { id = UUID(); self.date = date; self.value = value }
    }

    struct BollingerBandPoint: Identifiable {
        let id: UUID
        let date: Date
        let upper: Double
        let middle: Double
        let lower: Double
        init(date: Date, upper: Double, middle: Double, lower: Double) {
            id = UUID(); self.date = date
            self.upper = upper; self.middle = middle; self.lower = lower
        }
    }

    struct MACDPoint: Identifiable {
        let id: UUID
        let date: Date
        let macd: Double
        let signal: Double
        let histogram: Double
        init(date: Date, macd: Double, signal: Double, histogram: Double) {
            id = UUID(); self.date = date
            self.macd = macd; self.signal = signal; self.histogram = histogram
        }
    }

    // MARK: - Simple Moving Average

    /// MA(period): arithmetic mean of last `period` closes, sliding window.
    static func ma(candles: [OHLCVPoint], period: Int) -> [IndicatorPoint] {
        guard candles.count >= period else { return [] }
        var result: [IndicatorPoint] = []
        for i in (period - 1)..<candles.count {
            let slice = candles[(i - period + 1)...i]
            let mean = slice.reduce(0.0) { $0 + $1.close } / Double(period)
            result.append(IndicatorPoint(date: candles[i].date, value: mean))
        }
        return result
    }

    // MARK: - Exponential Moving Average

    /// EMA(period): multiplier = 2/(period+1); seeded with SMA of first `period` closes.
    static func ema(candles: [OHLCVPoint], period: Int) -> [IndicatorPoint] {
        guard candles.count >= period else { return [] }
        let closes = candles.map { $0.close }
        let multiplier = 2.0 / Double(period + 1)
        // Seed with SMA of first `period` values
        let seed = closes.prefix(period).reduce(0.0, +) / Double(period)
        var prevEMA = seed
        var result: [IndicatorPoint] = [IndicatorPoint(date: candles[period - 1].date, value: seed)]
        for i in period..<candles.count {
            let current = closes[i] * multiplier + prevEMA * (1.0 - multiplier)
            result.append(IndicatorPoint(date: candles[i].date, value: current))
            prevEMA = current
        }
        return result
    }

    // MARK: - RSI (Wilder's Smoothing)

    /// RSI(period): standard Wilder's smoothing. Returns values in range [0, 100].
    static func rsi(candles: [OHLCVPoint], period: Int = 14) -> [IndicatorPoint] {
        let closes = candles.map { $0.close }
        guard closes.count > period else { return [] }
        var gains: [Double] = [], losses: [Double] = []
        for i in 1..<closes.count {
            let delta = closes[i] - closes[i - 1]
            gains.append(max(delta, 0))
            losses.append(max(-delta, 0))
        }
        var avgGain = gains.prefix(period).reduce(0.0, +) / Double(period)
        var avgLoss = losses.prefix(period).reduce(0.0, +) / Double(period)
        var result: [IndicatorPoint] = []
        for i in period..<gains.count {
            avgGain = (avgGain * Double(period - 1) + gains[i]) / Double(period)
            avgLoss = (avgLoss * Double(period - 1) + losses[i]) / Double(period)
            let rs = avgLoss == 0 ? 100.0 : avgGain / avgLoss
            let rsiValue = 100.0 - (100.0 / (1.0 + rs))
            result.append(IndicatorPoint(date: candles[i + 1].date, value: rsiValue))
        }
        return result
    }

    // MARK: - MACD (12, 26, 9)

    /// MACD = EMA(fast) - EMA(slow); signal = EMA(9) of MACD line; histogram = MACD - signal.
    static func macd(candles: [OHLCVPoint], fast: Int = 12, slow: Int = 26, signal: Int = 9) -> [MACDPoint] {
        guard candles.count >= slow + signal else { return [] }
        let emaFast = ema(candles: candles, period: fast)
        let emaSlow = ema(candles: candles, period: slow)
        // Align: emaFast may have more points; trim to emaSlow length
        let offset = emaFast.count - emaSlow.count
        guard offset >= 0 else { return [] }
        let macdValues = zip(emaFast.dropFirst(offset), emaSlow).map { f, s in f.value - s.value }
        let macdDates  = zip(emaFast.dropFirst(offset), emaSlow).map { f, _ in f.date }
        // Build synthetic candles from macd line for EMA(signal) computation
        let macdCandles = zip(macdDates, macdValues).map { date, value in
            OHLCVPoint(date: date, open: value, high: value, low: value, close: value, volume: 0)
        }
        let signalPoints = ema(candles: macdCandles, period: signal)
        guard !signalPoints.isEmpty else { return [] }
        let signalOffset = macdValues.count - signalPoints.count
        guard signalOffset >= 0 else { return [] }
        return signalPoints.enumerated().map { idx, sig in
            let macdVal = macdValues[idx + signalOffset]
            let hist    = macdVal - sig.value
            return MACDPoint(date: sig.date, macd: macdVal, signal: sig.value, histogram: hist)
        }
    }

    // MARK: - Bollinger Bands (20, 2)

    /// BB(period, stddevMultiplier): middle = SMA(period); upper/lower = middle +/- multiplier * stddev.
    static func bollingerBands(candles: [OHLCVPoint], period: Int = 20, multiplier: Double = 2.0) -> [BollingerBandPoint] {
        guard candles.count >= period else { return [] }
        var result: [BollingerBandPoint] = []
        for i in (period - 1)..<candles.count {
            let slice = candles[(i - period + 1)...i].map { $0.close }
            let mean  = slice.reduce(0.0, +) / Double(period)
            let variance = slice.map { pow($0 - mean, 2) }.reduce(0.0, +) / Double(period)
            let sd = sqrt(variance)
            result.append(BollingerBandPoint(
                date: candles[i].date,
                upper: mean + multiplier * sd,
                middle: mean,
                lower: mean - multiplier * sd
            ))
        }
        return result
    }

    // MARK: - Volume

    /// Returns OHLCVPoint.volume values with associated dates. Volume = 0 for forex.
    static func volumePoints(candles: [OHLCVPoint]) -> [IndicatorPoint] {
        candles.map { IndicatorPoint(date: $0.date, value: $0.volume) }
    }

    // MARK: - Stochastic (14, 3)

    /// Stochastic Oscillator: %K = (close - lowest_low) / (highest_high - lowest_low) * 100
    /// %D = SMA(3) of %K. Returns %D values (smoothed).
    static func stochastic(candles: [OHLCVPoint], kPeriod: Int = 14, dPeriod: Int = 3) -> [IndicatorPoint] {
        guard candles.count >= kPeriod else { return [] }
        var kValues: [IndicatorPoint] = []
        for i in (kPeriod - 1)..<candles.count {
            let slice = candles[(i - kPeriod + 1)...i]
            let highestHigh = slice.map { $0.high }.max() ?? 0
            let lowestLow   = slice.map { $0.low  }.min() ?? 0
            let range = highestHigh - lowestLow
            let k = range == 0 ? 50.0 : ((candles[i].close - lowestLow) / range) * 100.0
            kValues.append(IndicatorPoint(date: candles[i].date, value: k))
        }
        // %D = SMA(dPeriod) of %K — smooth it for display
        guard kValues.count >= dPeriod else { return kValues }
        var dValues: [IndicatorPoint] = []
        for i in (dPeriod - 1)..<kValues.count {
            let slice = kValues[(i - dPeriod + 1)...i]
            let mean = slice.reduce(0.0) { $0 + $1.value } / Double(dPeriod)
            dValues.append(IndicatorPoint(date: kValues[i].date, value: mean))
        }
        return dValues
    }

    // MARK: - ATR (Average True Range, period 14)

    /// ATR(14): true range = max(high-low, |high-prevClose|, |low-prevClose|); ATR = Wilder EMA of TR.
    static func atr(candles: [OHLCVPoint], period: Int = 14) -> [IndicatorPoint] {
        guard candles.count > period else { return [] }
        var trValues: [Double] = []
        for i in 1..<candles.count {
            let hl = candles[i].high - candles[i].low
            let hpc = abs(candles[i].high - candles[i - 1].close)
            let lpc = abs(candles[i].low  - candles[i - 1].close)
            trValues.append(max(hl, hpc, lpc))
        }
        guard trValues.count >= period else { return [] }
        // Seed: SMA of first `period` TR values
        var atrValue = trValues.prefix(period).reduce(0.0, +) / Double(period)
        var result: [IndicatorPoint] = [IndicatorPoint(date: candles[period].date, value: atrValue)]
        let multiplier = 1.0 / Double(period)
        for i in period..<trValues.count {
            atrValue = trValues[i] * multiplier + atrValue * (1.0 - multiplier)
            result.append(IndicatorPoint(date: candles[i + 1].date, value: atrValue))
        }
        return result
    }

    // MARK: - VWAP (Cumulative)

    /// Cumulative VWAP across all visible candles. typical_price = (high + low + close) / 3.
    /// For multi-day timeframes, this is a cumulative VWAP (not intraday reset).
    /// Volume = 0 for forex/gold — falls back to equal-weight (treats each candle as volume=1).
    static func vwap(candles: [OHLCVPoint]) -> [IndicatorPoint] {
        var cumulativeTPV = 0.0
        var cumulativeVolume = 0.0
        return candles.map { candle in
            let tp  = (candle.high + candle.low + candle.close) / 3.0
            let vol = candle.volume > 0 ? candle.volume : 1.0  // fallback for forex/gold
            cumulativeTPV    += tp * vol
            cumulativeVolume += vol
            let value = cumulativeVolume == 0 ? tp : cumulativeTPV / cumulativeVolume
            return IndicatorPoint(date: candle.date, value: value)
        }
    }
}
