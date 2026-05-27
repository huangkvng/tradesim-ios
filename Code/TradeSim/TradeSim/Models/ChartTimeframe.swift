import Foundation

/// The 10 supported chart timeframes.
/// `twelveDataInterval` maps to the Twelve Data API `interval` parameter.
/// `coinGeckoDays` maps to the CoinGecko `/ohlc?days=N` parameter (crypto only).
enum ChartTimeframe: String, CaseIterable, Identifiable {
    case oneHour    = "1H"
    case fourHour   = "4H"
    case oneDay     = "1D"
    case oneWeek    = "1W"
    case oneMonth   = "1M"
    case threeMonth = "3M"
    case oneYear    = "1Y"
    case fiveYear   = "5Y"
    case all        = "ALL"
    case ytd        = "YTD"

    var id: String { rawValue }

    /// Twelve Data API `interval` parameter value.
    var twelveDataInterval: String {
        switch self {
        case .oneHour:    return "1h"
        case .fourHour:   return "4h"
        case .oneDay:     return "1day"
        case .oneWeek:    return "1week"
        case .oneMonth:   return "1month"
        case .threeMonth: return "1day"    // 3 months of daily candles
        case .oneYear:    return "1day"    // 1 year of daily candles
        case .fiveYear:   return "1week"   // 5 years of weekly candles
        case .all:        return "1month"  // all-time in monthly candles
        case .ytd:        return "1day"    // YTD in daily candles
        }
    }

    /// CoinGecko `/ohlc` `days` parameter. Free tier auto-selects granularity.
    /// 1D→1 (30-min bars), 1W→7 (4h bars), 1M→30, 3M→90, 1Y→365, 5Y→1825, ALL→max, YTD→ytd
    var coinGeckoDays: String {
        switch self {
        case .oneHour:    return "1"
        case .fourHour:   return "1"     // best available on free tier
        case .oneDay:     return "1"
        case .oneWeek:    return "7"
        case .oneMonth:   return "30"
        case .threeMonth: return "90"
        case .oneYear:    return "365"
        case .fiveYear:   return "1825"
        case .all:        return "max"
        case .ytd:        return "ytd"
        }
    }

    /// Outputsize for Twelve Data (number of candles to request).
    var twelveDataOutputsize: Int {
        switch self {
        case .oneHour:    return 60
        case .fourHour:   return 60
        case .oneDay:     return 90
        case .oneWeek:    return 52
        case .oneMonth:   return 24
        case .threeMonth: return 90
        case .oneYear:    return 252    // enough for MA(200) warm-up (Pitfall 5)
        case .fiveYear:   return 260
        case .all:        return 240
        case .ytd:
            // Compute days elapsed since Jan 1 of current year
            let cal = Calendar.current
            let now = Date()
            let jan1 = cal.date(from: cal.dateComponents([.year], from: now))!
            return max(5, cal.dateComponents([.day], from: jan1, to: now).day ?? 90)
        }
    }
}
