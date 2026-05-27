import Foundation

enum MarketDataError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case rateLimited          // HTTP 429 or Alpha Vantage 200-OK rate limit body
    case quotaExceeded        // Alpha Vantage daily quota (200-OK with "Information" key)
    case invalidData          // JSON decoded but price string couldn't be parsed as Double
    case noData               // Provider returned empty result
    case networkUnavailable   // URLError.notConnectedToInternet

    var errorDescription: String? {
        switch self {
        case .rateLimited:
            return "Price update paused — API rate limit reached. Retrying in 30 seconds."
        case .quotaExceeded:
            return "Daily market data quota reached. Prices will refresh tomorrow."
        case .networkUnavailable:
            return "No internet connection. Showing cached prices."
        case .httpError(let code):
            return "Market data server error (\(code)). Using cached prices."
        default:
            return "Unable to fetch live prices. Showing cached prices."
        }
    }
}
