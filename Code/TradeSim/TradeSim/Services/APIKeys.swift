import Foundation

/// Reads API keys injected via Config.xcconfig → Info.plist.
/// NEVER hardcode keys in source files.
/// Setup: In Xcode, set Config.xcconfig as the configuration file for Debug and Release builds
/// (Project → Info → Configurations → select Config.xcconfig for both).
enum APIKeys {
    static var alphaVantage: String {
        Bundle.main.infoDictionary?["ALPHA_VANTAGE_API_KEY"] as? String ?? ""
    }
    static var coinGecko: String {
        Bundle.main.infoDictionary?["COINGECKO_API_KEY"] as? String ?? ""
    }
    static var finnhub: String {
        Bundle.main.infoDictionary?["FINNHUB_API_KEY"] as? String ?? ""
    }
    static var twelveData: String {
        Bundle.main.infoDictionary?["TWELVE_DATA_API_KEY"] as? String ?? ""
    }
}
