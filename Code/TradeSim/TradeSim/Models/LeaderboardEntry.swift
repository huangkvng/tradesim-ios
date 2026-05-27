import Foundation
import SwiftData

/// Division tier computed from trade count — never stored (avoids stale data).
enum Division: String, CaseIterable, Codable {
    case rookie = "Rookie"
    case pro = "Pro"
    case expert = "Expert"

    var tradeRange: String {
        switch self {
        case .rookie: return "< 10 trades"
        case .pro:    return "10–50 trades"
        case .expert: return "50+ trades"
        }
    }
}

/// One row in the leaderboard — represents either the real user (isRealUser == true)
/// or a simulated competitor (isRealUser == false).
/// Division is computed from tradeCount; DO NOT add a stored `division` property.
@Model
class LeaderboardEntry {
    var playerName: String
    var portfolioValue: Double   // cash + market value of all holdings at last refresh
    var tradeCount: Int          // updated each refresh for real user; re-randomized on monthly reset for simulated
    var isRealUser: Bool         // exactly ONE entry per device has this true
    var lastUpdated: Date

    var division: Division {
        if tradeCount < 10 { return .rookie }
        if tradeCount <= 50 { return .pro }
        return .expert
    }

    init(playerName: String, portfolioValue: Double, tradeCount: Int, isRealUser: Bool) {
        self.playerName = playerName
        self.portfolioValue = portfolioValue
        self.tradeCount = tradeCount
        self.isRealUser = isRealUser
        self.lastUpdated = Date()
    }
}
