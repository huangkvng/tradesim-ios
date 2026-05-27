import Foundation
import SwiftData

// MARK: - Trading Errors

enum TradingError: LocalizedError {
    case insufficientFunds(have: Double, need: Double)
    case holdingNotFound(symbol: String)
    case insufficientHoldings(have: Double, selling: Double)
    case userNotFound

    var errorDescription: String? {
        switch self {
        case .insufficientFunds(let have, let need):
            return "Insufficient funds: have \(have.rounded(to: 2)) coins, need \(need.rounded(to: 2)) coins."
        case .holdingNotFound(let symbol):
            return "No holding found for \(symbol)."
        case .insufficientHoldings(let have, let selling):
            return "Insufficient holdings: have \(have), selling \(selling)."
        case .userNotFound:
            return "User not found."
        }
    }
}

// MARK: - TradingService

/// Executes buy and sell trades against a SwiftData ModelContext.
/// Inject via `init(context: ModelContext)` from the SwiftUI Environment.
/// Not @Observable — this is a service layer, not a ViewModel.
class TradingService {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Mock Prices (Phase 2 fallback — use MarketDataService for live prices)

    /// Fallback prices used when MarketDataService has not yet received live data.
    /// PortfolioViewModel calls MarketDataService.prices first; this dict is a last-resort safety net.
    @available(*, deprecated, message: "Use MarketDataService via PortfolioViewModel.currentPrice(for:fallback:)")
    static let mockPrices: [String: Double] = [
        "BTC": 46500.0,
        "ETH": 2800.0,
        "AAPL": 182.0,
        "XAUUSD": 1975.0,
        "EURUSD": 1.085
    ]

    // MARK: - Live Price Access (injected via PortfolioViewModel — optional for backward compat)

    /// Optional reference to the shared MarketDataService for price lookups.
    /// Set by TradeSimApp after injection. Nil-safe: falls back to mockPrices if not set.
    var marketDataService: MarketDataService?

    // MARK: - Buy

    /// Purchases `quantity` units of `symbol` at `price` per unit for the user identified by `ownerID`.
    /// Deducts from the user's coin balance. Applies weighted-average pricing if a holding already exists.
    /// - Returns: The newly created Transaction record.
    /// - Throws: TradingError if user not found, insufficient funds, or context save fails.
    @discardableResult
    func buy(
        symbol: String,
        assetType: AssetType,
        quantity: Double,
        price: Double,
        ownerID: String
    ) throws -> Transaction {
        let totalCost = (price * quantity).rounded(to: 2)

        // 1. Fetch user
        let userDescriptor = FetchDescriptor<User>(
            predicate: #Predicate { $0.guestID == ownerID }
        )
        let users = try context.fetch(userDescriptor)
        guard let user = users.first else {
            throw TradingError.userNotFound
        }

        // 2. Validate balance
        guard user.coinBalance >= totalCost else {
            throw TradingError.insufficientFunds(have: user.coinBalance, need: totalCost)
        }

        // 3. Deduct coins
        user.coinBalance = (user.coinBalance - totalCost).rounded(to: 2)

        // 4. Fetch existing holding for this symbol + owner
        let holdingDescriptor = FetchDescriptor<Holding>(
            predicate: #Predicate { $0.assetSymbol == symbol && $0.ownerID == ownerID }
        )
        let existingHoldings = try context.fetch(holdingDescriptor)

        if let existing = existingHoldings.first {
            // Apply weighted-average pricing
            let newQty = existing.quantity + quantity
            let newAvgPrice = ((existing.purchasePrice * existing.quantity) + (price * quantity)) / newQty
            existing.quantity = newQty
            existing.purchasePrice = newAvgPrice
        } else {
            // Create new holding
            let holding = Holding(
                assetSymbol: symbol,
                assetType: assetType,
                quantity: quantity,
                purchasePrice: price,
                ownerID: ownerID
            )
            context.insert(holding)
        }

        // 5. Create transaction record
        let transaction = Transaction(
            type: "buy",
            assetSymbol: symbol,
            assetType: assetType,
            quantity: quantity,
            pricePerUnit: price,
            pnl: 0.0,
            ownerID: ownerID
        )
        context.insert(transaction)

        // 6. Persist
        try context.save()

        // Phase 5: First-trade milestone (ONB-02)
        // MUST read flag BEFORE awarding — prevents double-award on re-launch
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: "tutorial.hasCompletedFirstTrade") {
            defaults.set(true, forKey: "tutorial.hasCompletedFirstTrade")
            user.coinBalance += 100  // Bonus 100 coins milestone reward
            NotificationCenter.default.post(name: .firstTradeCompleted, object: nil)
        }

        return transaction
    }

    // MARK: - Sell

    /// Sells `quantity` units of `symbol` at `price` per unit for the user identified by `ownerID`.
    /// Returns coin proceeds to the user's balance. Deletes the Holding if fully sold.
    /// - Returns: The newly created Transaction record with realised P&L.
    /// - Throws: TradingError if holding not found, insufficient quantity, or context save fails.
    @discardableResult
    func sell(
        symbol: String,
        quantity: Double,
        price: Double,
        ownerID: String
    ) throws -> Transaction {
        // 1. Fetch the holding
        let holdingDescriptor = FetchDescriptor<Holding>(
            predicate: #Predicate { $0.assetSymbol == symbol && $0.ownerID == ownerID }
        )
        let holdings = try context.fetch(holdingDescriptor)
        guard let holding = holdings.first else {
            throw TradingError.holdingNotFound(symbol: symbol)
        }

        // 2. Validate quantity available
        guard holding.quantity >= quantity else {
            throw TradingError.insufficientHoldings(have: holding.quantity, selling: quantity)
        }

        // 3. Calculate proceeds and P&L
        let proceeds = (price * quantity).rounded(to: 2)
        let pnl = ((price - holding.purchasePrice) * quantity).rounded(to: 2)

        // 4. Fetch user and credit proceeds
        let userDescriptor = FetchDescriptor<User>(
            predicate: #Predicate { $0.guestID == ownerID }
        )
        let users = try context.fetch(userDescriptor)
        guard let user = users.first else {
            throw TradingError.userNotFound
        }
        user.coinBalance = (user.coinBalance + proceeds).rounded(to: 2)

        // 5. Update or delete holding
        let remainingQty = holding.quantity - quantity
        if remainingQty == 0 {
            context.delete(holding)
        } else {
            holding.quantity = remainingQty
        }

        // 6. Create transaction record
        let assetType = holding.assetType
        let transaction = Transaction(
            type: "sell",
            assetSymbol: symbol,
            assetType: assetType,
            quantity: quantity,
            pricePerUnit: price,
            pnl: pnl,
            ownerID: ownerID
        )
        context.insert(transaction)

        // 7. Persist
        try context.save()

        return transaction
    }

    // MARK: - Portfolio Value

    /// Computes total portfolio value: coin balance + market value of all holdings.
    /// Uses `prices` dict for current prices; falls back to purchase price if symbol not in dict.
    func totalPortfolioValue(
        holdings: [Holding],
        coinBalance: Double,
        prices: [String: Double]
    ) -> Double {
        let assetsValue = holdings.reduce(0.0) { sum, holding in
            let currentPrice = prices[holding.assetSymbol] ?? holding.purchasePrice
            return sum + (holding.quantity * currentPrice)
        }
        return coinBalance + assetsValue
    }
}

// MARK: - Double Rounding Helper

private extension Double {
    /// Rounds to `places` decimal places using banker's-rounding-safe approach.
    func rounded(to places: Int) -> Double {
        let factor = pow(10.0, Double(places))
        return (self * factor).rounded() / factor
    }
}
