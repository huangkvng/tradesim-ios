import Foundation
import Observation
import SwiftData

// MARK: - Spotlight Highlight Target

/// Identifies which UI element should be spotlighted for each tutorial step.
enum HighlightTarget {
    case earnCoinsTab
    case assetList
    case tradeButton
    case portfolioTab
    case none
}

// MARK: - Tutorial Step Enum

/// Defines the ordered steps of the TradeSim first-run tutorial.
/// Conforms to Int for UserDefaults storage and Hashable for ScrollPosition ID.
enum TutorialStep: Int, Hashable {
    case welcome = 0
    case earnCoins = 1
    case chooseAsset = 2
    case placeTrade = 3
    case checkPortfolio = 4
    case completed = 5

    var title: String {
        switch self {
        case .welcome:        return "Welcome to TradeSim"
        case .earnCoins:      return "Earn Coins"
        case .chooseAsset:    return "Choose an Asset"
        case .placeTrade:     return "Place Your First Trade"
        case .checkPortfolio: return "Check Your Portfolio"
        case .completed:      return ""
        }
    }

    var instruction: String {
        switch self {
        case .welcome:        return "Trade real assets with virtual coins — no real money, real market prices."
        case .earnCoins:      return "Tap 'Earn Coins' to use your free daily spin. You start with 1,000 coins!"
        case .chooseAsset:    return "Tap any asset to see its current price and history."
        case .placeTrade:     return "Enter a quantity and tap Buy to execute your first trade."
        case .checkPortfolio: return "Your portfolio tracks all your holdings and P&L in real time."
        case .completed:      return ""
        }
    }

    /// The UI element that should be spotlighted during this tutorial step.
    var highlightTarget: HighlightTarget {
        switch self {
        case .welcome:        return .none
        case .earnCoins:      return .earnCoinsTab
        case .chooseAsset:    return .assetList
        case .placeTrade:     return .tradeButton
        case .checkPortfolio: return .portfolioTab
        case .completed:      return .none
        }
    }
}

// MARK: - Notification Extension

extension Notification.Name {
    /// Posted by TradingService after the user's first successful buy transaction.
    static let firstTradeCompleted = Notification.Name("tradesim.firstTradeCompleted")
    /// Posted by OrderService when a pending order is executed (limit buy/sell or stop loss triggered).
    static let ordersDidChange = Notification.Name("tradesim.ordersDidChange")
}

// MARK: - TutorialViewModel

/// @Observable state machine for the TradeSim first-run tutorial.
///
/// All state is persisted to UserDefaults so tutorial progress survives app restarts.
///
/// CRITICAL: @AppStorage cannot be used as a stored property inside @Observable — the
/// two macros conflict. UserDefaults.standard is used directly for all reads and writes.
@Observable
class TutorialViewModel {

    // MARK: Private

    private let defaults = UserDefaults.standard
    private let marketDataService: MarketDataService

    // MARK: Init

    /// MarketDataService is required so that the "Choose an Asset" step can gate
    /// on prices being loaded before allowing the user to advance.
    init(marketDataService: MarketDataService) {
        self.marketDataService = marketDataService
    }

    // MARK: Persisted State (UserDefaults)

    /// The current tutorial step, persisted as an Int.
    /// Defaults to .welcome (rawValue 0) if the key has never been set.
    var currentStep: TutorialStep {
        get {
            TutorialStep(rawValue: defaults.integer(forKey: "tutorial.currentStep")) ?? .welcome
        }
        set {
            defaults.set(newValue.rawValue, forKey: "tutorial.currentStep")
        }
    }

    /// True once the user has advanced through all steps to .completed.
    var hasCompletedTutorial: Bool {
        get { defaults.bool(forKey: "tutorial.hasCompleted") }
        set { defaults.set(newValue, forKey: "tutorial.hasCompleted") }
    }

    /// True if the user deliberately tapped "Skip Tutorial."
    /// Note: skip does NOT set hasCompletedTutorial — the tutorial was not finished.
    var hasSkippedTutorial: Bool {
        get { defaults.bool(forKey: "tutorial.hasSkipped") }
        set { defaults.set(newValue, forKey: "tutorial.hasSkipped") }
    }

    /// True once the user has completed their first buy trade (milestone reward).
    /// This flag is permanent — restart() does NOT reset it.
    var hasCompletedFirstTrade: Bool {
        get { defaults.bool(forKey: "tutorial.hasCompletedFirstTrade") }
        set { defaults.set(newValue, forKey: "tutorial.hasCompletedFirstTrade") }
    }

    /// Number of times the user has completed the tutorial end-to-end.
    /// Incremented in completeTutorial() each time the final step is reached.
    /// CRITICAL: @AppStorage conflicts with @Observable — stored via UserDefaults.standard directly.
    var tutorialCompletedCount: Int {
        get { defaults.integer(forKey: "tutorialCompletedCount") }
        set { defaults.set(newValue, forKey: "tutorialCompletedCount") }
    }

    // MARK: Loading Guard State

    /// True when the "Choose an Asset" step (chooseAsset) is blocked waiting for
    /// MarketDataService to load at least one price. The UI shows a ProgressView while true.
    @MainActor var isWaitingForMarketData: Bool = false

    // MARK: Derived State

    /// True when the tutorial overlay should be visible.
    /// Returns false after the user has either completed or skipped the tutorial.
    var shouldShowTutorial: Bool {
        !hasCompletedTutorial && !hasSkippedTutorial
    }

    // MARK: State Machine Actions

    /// Advances to the next tutorial step.
    ///
    /// Loading guard: If the current step is .chooseAsset and MarketDataService has not yet
    /// loaded any prices, sets isWaitingForMarketData = true and returns without advancing.
    /// The UI shows a ProgressView while waiting. When prices load, isWaitingForMarketData
    /// clears reactively via observeMarketDataReady().
    ///
    /// If the next step is .completed, calls completeTutorial() to persist the flag and
    /// increment tutorialCompletedCount.
    @MainActor func advance() {
        if currentStep == .chooseAsset && !hasPrices {
            isWaitingForMarketData = true
            return  // block advance until prices are loaded
        }
        isWaitingForMarketData = false
        let nextRawValue = currentStep.rawValue + 1
        let next = TutorialStep(rawValue: nextRawValue) ?? .completed
        currentStep = next
        if next == .completed {
            completeTutorial()
        }
    }

    /// Returns true when MarketDataService has at least one loaded price.
    /// Used by advance() to gate the chooseAsset step.
    @MainActor private var hasPrices: Bool {
        // MarketDataService.prices is actor-isolated, but TutorialViewModel reads the
        // bridged @State copy from the polling loop in TutorialOverlayView. Since this
        // is called synchronously from advance() on the main actor, we use a synchronous
        // flag that the overlay updates via observeMarketDataReady().
        !marketDataPriceKeys.isEmpty
    }

    /// Maintains a bridged set of price keys from MarketDataService.
    /// Updated reactively by observeMarketDataReady() polling loop.
    /// Using a Set<String> (not the full prices dict) to minimize copying.
    @MainActor var marketDataPriceKeys: Set<String> = []

    /// Starts a background polling loop that bridges MarketDataService.prices.isEmpty
    /// to the main actor. When prices arrive and isWaitingForMarketData is true,
    /// clears the flag so the overlay reacts immediately without a user tap.
    @MainActor func observeMarketDataReady() {
        Task { @MainActor in
            while !Task.isCancelled {
                let keys = await Set(marketDataService.prices.keys)
                marketDataPriceKeys = keys
                if isWaitingForMarketData && !keys.isEmpty {
                    // Prices loaded — clear the waiting state so Next button re-enables
                    isWaitingForMarketData = false
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// Marks the tutorial as complete and increments the completion counter.
    /// Called by advance() when reaching the .completed step.
    private func completeTutorial() {
        hasCompletedTutorial = true
        tutorialCompletedCount += 1
    }

    /// Permanently skips the tutorial. Does NOT set hasCompletedTutorial.
    func skip() {
        hasSkippedTutorial = true
    }

    /// Resets all tutorial flags to first-run state.
    /// Called from Settings "Restart Tutorial."
    /// NOTE: hasCompletedFirstTrade is intentionally NOT reset — the milestone reward is permanent.
    func restart() {
        defaults.set(0, forKey: "tutorial.currentStep")
        defaults.set(false, forKey: "tutorial.hasCompleted")
        defaults.set(false, forKey: "tutorial.hasSkipped")
    }

    // MARK: Milestone Reward

    /// Awards 100 bonus coins for completing the first trade milestone (ONB-02).
    /// Guard ensures this reward is only applied once, even if called multiple times.
    func awardFirstTradeMilestone(to user: User) {
        guard !hasCompletedFirstTrade else { return }
        user.coinBalance += 100
        hasCompletedFirstTrade = true
    }

    // MARK: Notification Observer

    /// Registers a one-time observer for the first trade completed notification.
    /// When the notification fires, advances the tutorial step only if currently on .placeTrade.
    /// Guard prevents out-of-order step advancement if the notification fires unexpectedly.
    func observeFirstTrade() {
        NotificationCenter.default.addObserver(
            forName: .firstTradeCompleted,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard self?.currentStep == .placeTrade else { return }
            self?.advance()
        }
    }
}
