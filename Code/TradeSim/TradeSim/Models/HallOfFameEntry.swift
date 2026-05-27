import Foundation
import SwiftData

/// Permanent snapshot of a top-10 player captured at monthly leaderboard reset.
/// These records are NEVER deleted — they form the all-time Hall of Fame.
@Model
class HallOfFameEntry {
    var playerName: String
    var portfolioValue: Double
    var tradeCount: Int
    var rank: Int        // 1–10 at time of snapshot
    var month: String    // "2026-03" — display label for the leaderboard month
    var capturedAt: Date

    init(playerName: String, portfolioValue: Double, tradeCount: Int, rank: Int, month: String) {
        self.playerName = playerName
        self.portfolioValue = portfolioValue
        self.tradeCount = tradeCount
        self.rank = rank
        self.month = month
        self.capturedAt = Date()
    }
}
