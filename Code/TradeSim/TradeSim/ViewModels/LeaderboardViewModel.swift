import Foundation
import SwiftData

/// ViewModel for LeaderboardView.
/// CRITICAL: @Query CANNOT be used inside @Observable classes — only in SwiftUI View structs.
/// The View fetches entries via @Query and passes them into updateRankings(entries:...).
/// This ViewModel sorts/filters in memory only.
@Observable
class LeaderboardViewModel {

    // MARK: - Published State (observed by LeaderboardView)

    var selectedDivision: Division? = nil   // nil = show all divisions
    var filteredEntries: [LeaderboardEntry] = []
    var userEntry: LeaderboardEntry? = nil
    var userRank: Int = 0
    var isLoading: Bool = true

    // Profile card data (computed from real user's holdings + prices)
    var bestAssetName: String = "—"
    var worstAssetName: String = "—"

    // MARK: - Private

    private var timer: Timer?

    // MARK: - Timer Management

    /// Start 5-minute refresh timer. Call from View's .onAppear.
    /// Uses [weak self] to avoid retain cycle after view disappears.
    func startTimer(entries: [LeaderboardEntry], holdings: [Holding], coinBalance: Double, prices: [String: Double], transactionCount: Int, service: LeaderboardService) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            self?.updateRankings(entries: entries, holdings: holdings, coinBalance: coinBalance, prices: prices, transactionCount: transactionCount, service: service)
        }
    }

    /// Stop timer. Call from View's .onDisappear to prevent memory leak.
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Core Update

    /// Full ranking refresh:
    /// 1. Apply monthly reset if needed
    /// 2. Apply simulated drift
    /// 3. Update real user's portfolioValue + tradeCount
    /// 4. Sort all entries descending by portfolioValue
    /// 5. Pin user rank (1-based)
    /// 6. Apply division filter, take top 100
    func updateRankings(
        entries: [LeaderboardEntry],
        holdings: [Holding],
        coinBalance: Double,
        prices: [String: Double],
        transactionCount: Int,
        service: LeaderboardService
    ) {
        guard !entries.isEmpty else {
            isLoading = false
            return
        }

        // 1. Monthly reset check
        service.resetIfNeeded(entries: entries)

        // 2. Simulated drift (makes the board feel alive)
        service.applyDrift(to: entries)

        // 3. Update real user's data
        if let realUserEntry = entries.first(where: { $0.isRealUser }) {
            service.updateRealUserEntry(
                userEntry: realUserEntry,
                holdings: holdings,
                coinBalance: coinBalance,
                prices: prices,
                transactionCount: transactionCount
            )
        }

        // 4. Sort all entries descending by portfolioValue
        let sorted = entries.sorted { $0.portfolioValue > $1.portfolioValue }

        // 5. Find real user's rank (1-based)
        userEntry = sorted.first { $0.isRealUser }
        if let idx = sorted.firstIndex(where: { $0.isRealUser }) {
            userRank = idx + 1
        }

        // 6. Top 100, then apply division filter
        let top100 = Array(sorted.prefix(100))
        if let div = selectedDivision {
            filteredEntries = top100.filter { $0.division == div }
        } else {
            filteredEntries = top100
        }

        // 7. Profile card: best/worst asset by P&L %
        updateProfileCard(holdings: holdings, prices: prices)

        isLoading = false
    }

    // MARK: - Profile Card

    private func updateProfileCard(holdings: [Holding], prices: [String: Double]) {
        guard !holdings.isEmpty else {
            bestAssetName = "—"
            worstAssetName = "—"
            return
        }

        func pnlPercent(_ h: Holding) -> Double {
            let current = prices[h.assetSymbol] ?? h.purchasePrice
            return (current - h.purchasePrice) / h.purchasePrice
        }

        if let best = holdings.max(by: { pnlPercent($0) < pnlPercent($1) }) {
            bestAssetName = best.assetSymbol
        }
        if let worst = holdings.min(by: { pnlPercent($0) < pnlPercent($1) }) {
            worstAssetName = worst.assetSymbol
        }
    }
}
