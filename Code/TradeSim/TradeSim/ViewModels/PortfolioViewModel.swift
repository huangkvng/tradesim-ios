import Foundation
import SwiftData
import Observation

/// ViewModel for PortfolioView — drives buy/sell actions, error state, and sheet presentation.
/// Uses @Observable (not ObservableObject) per iOS 17+ MVVM pattern.
/// @Query lives in PortfolioView (View struct), NOT here — @Query does not work in classes.
@Observable
@MainActor
class PortfolioViewModel {

    // MARK: - Sort Order

    /// Controls the display order of holdings in the portfolio list.
    enum SortOrder {
        case gainersFirst
        case losersFirst
        case none
    }

    // MARK: - UI State

    var errorMessage: String? = nil
    var isShowingBuySheet: Bool = false
    var isShowingSellSheet: Bool = false

    // MARK: - Buy Form State

    var buySymbol: String = "BTC"
    var buyQuantity: String = ""

    // MARK: - Sell Form State

    var sellQuantity: String = ""
    var selectedHolding: Holding? = nil

    // MARK: - Holdings (injected from View's @Query)

    /// Holdings array populated from View's @Query via .onChange and .onAppear.
    /// Do NOT use @Query here — @Query does not work in classes.
    var holdings: [Holding] = []

    // MARK: - Sort & Filter State

    /// Controls how holdings are ordered in displayedHoldings.
    var sortOrder: SortOrder = .none

    /// Filters displayed holdings to a single asset class; nil shows all asset types.
    var selectedAssetType: AssetType? = nil

    // MARK: - Live Market Data State

    /// Live prices from MarketDataService, keyed by asset symbol (e.g. "BTC", "ETH").
    /// Updated every 1 second by startObservingPrices().
    var prices: [String: MarketPrice] = [:]

    /// True when MarketDataService is serving from its UserDefaults cache (API unavailable).
    /// Drives the PriceStatusBadge in PortfolioView.
    var isUsingCachedPrices: Bool = false

    /// The timestamp of the last successful price fetch (live or cached).
    /// Displayed in PriceStatusBadge when isUsingCachedPrices is true.
    var cacheTimestamp: Date? = nil

    // MARK: - Service Dependencies

    private let tradingService: TradingService
    private let marketDataService: MarketDataService

    // MARK: - Init

    init(tradingService: TradingService, marketDataService: MarketDataService) {
        self.tradingService = tradingService
        self.marketDataService = marketDataService
    }

    // MARK: - Live Price Observation

    /// Starts a 1-second polling loop that bridges actor state into @Observable properties.
    /// This is the recommended bridging pattern for actor → @MainActor @Observable.
    /// Call from PortfolioView's .onAppear.
    func startObservingPrices() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                self.prices = await marketDataService.prices
                self.isUsingCachedPrices = await marketDataService.isUsingCachedData
                self.cacheTimestamp = await marketDataService.cacheTimestamp
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    // MARK: - Portfolio Summary Computed Properties (PRT-03)

    /// Total cost basis of all holdings: sum of (purchasePrice × quantity) — no live prices involved.
    var totalInvested: Double {
        holdings.reduce(0.0) { sum, holding in
            sum + (holding.purchasePrice * holding.quantity)
        }
    }

    /// Current market value of all holdings at live prices.
    /// Falls back to purchasePrice for any holding whose symbol has no live price yet.
    var totalAssetsValue: Double {
        holdings.reduce(0.0) { sum, holding in
            let price = prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
            return sum + (holding.quantity * price)
        }
    }

    /// Unrealised net P&L across all holdings (totalAssetsValue - totalInvested).
    var netPnL: Double {
        totalAssetsValue - totalInvested
    }

    /// Portfolio return expressed as a percentage of total invested capital.
    /// Returns 0.0 when totalInvested is zero to avoid division by zero.
    var portfolioReturnPercent: Double {
        guard totalInvested > 0 else { return 0.0 }
        return (netPnL / totalInvested) * 100.0
    }

    // MARK: - Sort & Filter Computed Property

    /// Holdings filtered by selectedAssetType and sorted by sortOrder.
    /// Consumed by PortfolioView to drive the holdings list (PRT-02).
    var displayedHoldings: [Holding] {
        var result = holdings

        // Apply asset type filter
        if let type = selectedAssetType {
            result = result.filter { $0.assetType == type }
        }

        // Apply sort order
        switch sortOrder {
        case .gainersFirst:
            result.sort { pnlForHolding($0) > pnlForHolding($1) }
        case .losersFirst:
            result.sort { pnlForHolding($0) < pnlForHolding($1) }
        case .none:
            break  // preserve insertion order
        }

        return result
    }

    // MARK: - Computed Helpers (accept data from View's @Query)

    /// Total portfolio value = coin balance + market value of all holdings at live prices.
    /// Falls back to purchase price for any holding whose symbol is not in the prices dict.
    func totalPortfolioValue(holdings: [Holding], coinBalance: Double) -> Double {
        let assetsValue = holdings.reduce(0.0) { sum, holding in
            let price = prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
            return sum + (holding.quantity * price)
        }
        return coinBalance + assetsValue
    }

    /// Unrealised P&L for a single holding at the current live price.
    func pnlForHolding(_ holding: Holding) -> Double {
        let current = prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
        return (current - holding.purchasePrice) * holding.quantity
    }

    /// P&L expressed as a percentage of the purchase price.
    func pnlPercentForHolding(_ holding: Holding) -> Double {
        let current = prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
        guard holding.purchasePrice > 0 else { return 0 }
        return ((current - holding.purchasePrice) / holding.purchasePrice) * 100
    }

    /// Returns the best-known current price for a symbol.
    /// Uses live price from MarketDataService; falls back to mockPrices if no live data available.
    func currentPrice(for symbol: String, fallback: Double = 1.0) -> Double {
        prices[symbol]?.currentPrice ?? TradingService.mockPrices[symbol] ?? fallback
    }

    // MARK: - Actions

    /// Executes a buy order using the buy form state and the live price from MarketDataService.
    /// Parses buyQuantity as Double; fetches live price for buySymbol; delegates to TradingService.
    /// Sets errorMessage on failure; clears form and dismisses sheet on success.
    func executeBuy(ownerID: String) {
        guard let quantity = Double(buyQuantity), quantity > 0 else {
            errorMessage = "Please enter a valid quantity."
            return
        }

        // Use live price from MarketDataService; fallback to mockPrices if no live data
        let price = currentPrice(for: buySymbol, fallback: 1.0)

        // Resolve assetType from symbol
        let assetType = assetTypeForSymbol(buySymbol)

        do {
            try tradingService.buy(
                symbol: buySymbol,
                assetType: assetType,
                quantity: quantity,
                price: price,
                ownerID: ownerID
            )
            // Success — clear form and dismiss sheet
            buyQuantity = ""
            isShowingBuySheet = false
        } catch let error as TradingError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Executes a sell order for the given holding using the live price from MarketDataService.
    /// Parses sellQuantity as Double; fetches live price; delegates to TradingService.
    /// Sets errorMessage on failure; clears form on success.
    func executeSell(holding: Holding, ownerID: String) {
        guard let quantity = Double(sellQuantity), quantity > 0 else {
            errorMessage = "Please enter a valid quantity."
            return
        }

        // Use live price from MarketDataService; fallback to purchase price if no live data
        let price = currentPrice(for: holding.assetSymbol, fallback: holding.purchasePrice)

        do {
            try tradingService.sell(
                symbol: holding.assetSymbol,
                quantity: quantity,
                price: price,
                ownerID: ownerID
            )
            // Success — clear form
            sellQuantity = ""
            selectedHolding = nil
            isShowingSellSheet = false
        } catch let error as TradingError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Private Helpers

    /// Maps a known asset symbol to its AssetType.
    private func assetTypeForSymbol(_ symbol: String) -> AssetType {
        switch symbol {
        case "BTC", "ETH": return .crypto
        case "AAPL": return .stock
        case "XAUUSD": return .gold
        case "EURUSD": return .forex
        default: return .stock
        }
    }
}
