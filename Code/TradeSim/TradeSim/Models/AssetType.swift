import Foundation

/// Represents the five asset classes supported by TradeSim.
/// String raw value + Codable ensures schema migrations work correctly when adding new cases.
enum AssetType: String, Codable, CaseIterable {
    case crypto
    case gold
    case stock
    case forex
    case futures

    /// Human-readable label for display in UI
    var displayName: String {
        switch self {
        case .crypto:   return "Crypto"
        case .gold:     return "Gold"
        case .stock:    return "Stock"
        case .forex:    return "Forex"
        case .futures:  return "Futures"
        }
    }
}
