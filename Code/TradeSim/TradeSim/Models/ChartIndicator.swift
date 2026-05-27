import Foundation

/// The 10 toggleable technical indicators.
/// Indicators overlaid on the price chart: ma20, ma50, ma200, ema20, bollingerBands, vwap.
/// Indicators in the oscillator sub-chart below: rsi, macd, stochastic, atr.
/// volume is rendered as a bar chart panel between price and oscillator.
enum ChartIndicator: String, CaseIterable, Identifiable {
    case ma20           = "MA(20)"
    case ma50           = "MA(50)"
    case ma200          = "MA(200)"
    case ema20          = "EMA(20)"
    case rsi            = "RSI(14)"
    case macd           = "MACD(12,26,9)"
    case bollingerBands = "BB(20,2)"
    case volume         = "Volume"
    case stochastic     = "Stochastic(14,3)"
    case atr            = "ATR(14)"
    case vwap           = "VWAP"

    var id: String { rawValue }

    /// True if this indicator overlays on the main price chart (shares Y-axis with price).
    var isOverlay: Bool {
        switch self {
        case .ma20, .ma50, .ma200, .ema20, .bollingerBands, .vwap: return true
        case .rsi, .macd, .stochastic, .atr, .volume: return false
        }
    }
}
