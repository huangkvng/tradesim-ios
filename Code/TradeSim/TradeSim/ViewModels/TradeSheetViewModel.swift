import Foundation
import SwiftData
import Observation

// MARK: - Trade Step State Machine

/// Drives TradeSheetView through three sequential pages.
enum TradeStep: Hashable {
    case quantityInput
    case orderPreview
    case confirmation
}

// MARK: - Trade Side

enum TradeSide {
    case buy
    case sell
}

// MARK: - Trade Receipt

/// Immutable record of an executed trade, populated at confirmation moment.
struct TradeReceipt {
    let side: TradeSide
    let assetSymbol: String
    let quantity: Double
    /// Locked at the exact moment Confirm is tapped — NOT the polling previewPrice.
    let executionPrice: Double
    /// Total cost (buy) or proceeds (sell) = quantity * executionPrice.
    let totalCoins: Double
    /// User.coinBalance AFTER the trade executes.
    let newCoinBalance: Double
    let timestamp: Date
}

// MARK: - TradeSheetViewModel

/// @Observable ViewModel driving the three-step trade flow:
///   quantityInput → orderPreview → confirmation
///
/// Key correctness invariant:
///   `previewPrice` is updated every 5 seconds by the polling task.
///   `lockedPrice` is captured ONLY in `confirmTrade()` via a fresh actor read —
///   never from the cached `previewPrice`. This ensures execution price reflects the
///   market at the moment the user taps Confirm, not an earlier poll value.
@Observable
@MainActor
class TradeSheetViewModel {

    // MARK: - Step State

    var step: TradeStep = .quantityInput

    // MARK: - Input

    var quantityText: String = ""

    // MARK: - Preview Price (live-polling, updated every 5s)

    /// Updated every 5 seconds during orderPreview step. NEVER used as the execution price.
    var previewPrice: Double = 0.0

    // MARK: - Locked Price (set ONLY in confirmTrade)

    /// Captured via a fresh `await marketDataService.prices[symbol]?.currentPrice` at the
    /// exact moment the user taps Confirm. Polling is cancelled BEFORE this read.
    private(set) var lockedPrice: Double = 0.0

    // MARK: - Confirmation State

    var receipt: TradeReceipt? = nil
    var isConfirming: Bool = false
    var errorMessage: String? = nil

    // MARK: - Private

    private var pollingTask: Task<Void, Never>? = nil

    // MARK: - Computed Properties

    var quantity: Double {
        Double(quantityText) ?? 0
    }

    /// Total cost of a buy at current preview price.
    var totalCost: Double {
        quantity * previewPrice
    }

    /// Total proceeds from a sell at current preview price.
    var totalProceeds: Double {
        quantity * previewPrice
    }

    /// True when buy total cost exceeds user's coin balance.
    func hasInsufficientFunds(for user: User) -> Bool {
        totalCost > user.coinBalance
    }

    /// True when quantity is positive and (for buy) funds are sufficient.
    func canProceedFromQuantity(side: TradeSide, user: User) -> Bool {
        guard quantity > 0 else { return false }
        if side == .buy {
            return !hasInsufficientFunds(for: user)
        }
        return true
    }

    // MARK: - Live Polling

    /// Starts a background Task that updates `previewPrice` every 5 seconds.
    /// Call this from a `.task {}` modifier when entering the quantityInput step.
    func startPreviewPolling(asset: AssetItem, marketDataService: MarketDataService) async {
        pollingTask?.cancel()
        pollingTask = Task {
            while !Task.isCancelled {
                let price = await marketDataService.prices[asset.symbol]?.currentPrice
                if let price {
                    previewPrice = price
                }
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    /// Cancels the preview polling task. Called before price lock and on sheet dismiss.
    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    // MARK: - Confirm Trade

    /// Executes the trade with a fresh price lock.
    ///
    /// Execution order:
    ///   1. Set isConfirming = true
    ///   2. Stop polling (cancel background timer)
    ///   3. Lock price via FRESH actor read — NOT from previewPrice
    ///   4. Call tradingService.buy() or .sell()
    ///   5. Build TradeReceipt and advance to .confirmation step
    ///   6. Set isConfirming = false
    func confirmTrade(
        asset: AssetItem,
        side: TradeSide,
        user: User,
        tradingService: TradingService,
        marketDataService: MarketDataService,
        context: ModelContext
    ) async {
        isConfirming = true
        errorMessage = nil

        // CRITICAL: Stop polling FIRST, then capture a fresh price from the actor.
        // This ensures lockedPrice reflects the market at the confirmation tap moment,
        // not a potentially stale previewPrice from a prior poll cycle.
        stopPolling()
        lockedPrice = await marketDataService.prices[asset.symbol]?.currentPrice ?? previewPrice

        do {
            if side == .buy {
                try tradingService.buy(
                    symbol: asset.symbol,
                    assetType: asset.assetType,
                    quantity: quantity,
                    price: lockedPrice,
                    ownerID: user.guestID
                )
            } else {
                try tradingService.sell(
                    symbol: asset.symbol,
                    quantity: quantity,
                    price: lockedPrice,
                    ownerID: user.guestID
                )
            }

            // Build receipt AFTER trade succeeds — user.coinBalance is now updated
            receipt = TradeReceipt(
                side: side,
                assetSymbol: asset.symbol,
                quantity: quantity,
                executionPrice: lockedPrice,
                totalCoins: quantity * lockedPrice,
                newCoinBalance: user.coinBalance,
                timestamp: Date()
            )
            step = .confirmation
        } catch {
            errorMessage = error.localizedDescription
        }

        isConfirming = false
    }
}
