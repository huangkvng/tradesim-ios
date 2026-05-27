import Foundation
import SwiftData

/// Service that handles leaderboard state mutations:
/// - Monthly reset: snapshots top 10 to HallOfFame, re-randomizes simulated players, resets real user tradeCount
/// - Real user update: recomputes portfolioValue from live holdings/prices via TradingService
/// - Simulated drift: applies +/- 0.5% random walk to all simulated portfolioValues on each refresh
///
/// CRITICAL: resetIfNeeded writes the new date to UserDefaults FIRST (before snapshot loop)
/// to prevent double-fire if called multiple times in the same session.
class LeaderboardService {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Monthly Reset

    /// Call on every leaderboard refresh. Executes reset logic at most once per calendar month.
    func resetIfNeeded(entries: [LeaderboardEntry]) {
        let key = "leaderboard_last_reset"
        let lastReset = UserDefaults.standard.object(forKey: key) as? Date ?? .distantPast

        guard !Calendar.current.isDate(lastReset, equalTo: Date(), toGranularity: .month) else {
            return
        }

        // WRITE DATE FIRST — prevents double-fire if this method is called again before context.save()
        UserDefaults.standard.set(Date(), forKey: key)

        // 1. Snapshot top 10 into HallOfFame using the PREVIOUS month's label
        let monthLabel = Self.monthLabel(for: lastReset)
        let top10 = entries.sorted { $0.portfolioValue > $1.portfolioValue }.prefix(10)
        for (index, entry) in top10.enumerated() {
            let fame = HallOfFameEntry(
                playerName: entry.playerName,
                portfolioValue: entry.portfolioValue,
                tradeCount: entry.tradeCount,
                rank: index + 1,
                month: monthLabel
            )
            context.insert(fame)
        }

        // 2. Reset all entries for the new month
        for entry in entries {
            if entry.isRealUser {
                // Real user: portfolioValue recomputed fresh on next refresh; reset tradeCount only
                entry.tradeCount = 0
            } else {
                // Simulated: re-randomize for a fresh competitive landscape
                entry.portfolioValue = Self.randomSimulatedValue()
                entry.tradeCount = Self.randomSimulatedTradeCount()
            }
            entry.lastUpdated = Date()
        }

        try? context.save()
    }

    // MARK: - Real User Update

    /// Recomputes the real user's portfolioValue and tradeCount from live data.
    /// Call on every 5-minute refresh and on leaderboard open.
    func updateRealUserEntry(
        userEntry: LeaderboardEntry,
        holdings: [Holding],
        coinBalance: Double,
        prices: [String: Double],
        transactionCount: Int
    ) {
        let tradingService = TradingService(context: context)
        userEntry.portfolioValue = tradingService.totalPortfolioValue(
            holdings: holdings,
            coinBalance: coinBalance,
            prices: prices
        )
        userEntry.tradeCount = transactionCount
        userEntry.lastUpdated = Date()
        try? context.save()
    }

    // MARK: - Simulated Player Drift

    /// Applies a small +/- 0.5% random walk to each simulated player's portfolioValue.
    /// This makes the leaderboard feel alive between monthly resets.
    func applyDrift(to entries: [LeaderboardEntry]) {
        for entry in entries where !entry.isRealUser {
            let drift = Double.random(in: -0.005...0.005)
            entry.portfolioValue = max(100, entry.portfolioValue * (1 + drift))
        }
        try? context.save()
    }

    // MARK: - Helpers

    static func monthLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: date)
    }

    private static func randomSimulatedValue() -> Double {
        let roll = Double.random(in: 0...1)
        if roll < 0.30 { return Double.random(in: 800...9_999) }
        if roll < 0.80 { return Double.random(in: 10_000...50_000) }
        return Double.random(in: 50_000...150_000)
    }

    private static func randomSimulatedTradeCount() -> Int {
        let roll = Int.random(in: 0...2)
        switch roll {
        case 0: return Int.random(in: 0...9)    // Rookie
        case 1: return Int.random(in: 10...50)  // Pro
        default: return Int.random(in: 51...120) // Expert
        }
    }
}
