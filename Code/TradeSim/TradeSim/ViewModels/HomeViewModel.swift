import Foundation
import Observation

// Phase 1 only: remove when Phase 2 adds real SwiftData Holding
/// Temporary mock holding struct for Phase 1 rendering.
/// Phase 2 will replace this with the persisted SwiftData Holding @Model.
struct MockHolding: Identifiable {
    var id: UUID = UUID()
    var symbol: String
    var assetType: String
    var quantity: Double
    var purchasePrice: Double
    var currentPrice: Double

    /// Profit and loss in absolute coin terms
    var pnl: Double {
        (currentPrice - purchasePrice) * quantity
    }

    /// Profit and loss as a percentage of purchase price
    var pnlPercent: Double {
        ((currentPrice - purchasePrice) / purchasePrice) * 100
    }
}

/// ViewModel for HomeView — drives the main portfolio screen.
/// Uses @Observable (not ObservableObject) per iOS 17+ MVVM pattern.
/// All stored properties are automatically tracked — do NOT use @Published here.
@Observable
class HomeViewModel {

    var coinBalance: Double = AppConstants.startingCoinBalance

    // TODO: Phase 2 — replace with @Query from SwiftData
    var mockHoldings: [MockHolding] = []

    var isGuestMode: Bool = true
    var guestID: String = ""

    init() {
        guestID = GuestUserService.getOrCreateGuestID()

        // Populate mock holdings to prove Phase 1 rendering works.
        // Phase 2 will remove these and wire up a real @Query.
        mockHoldings = [
            MockHolding(symbol: "BTC", assetType: "Crypto", quantity: 0.05,
                        purchasePrice: 45000, currentPrice: 46500),
            MockHolding(symbol: "AAPL", assetType: "Stock", quantity: 10,
                        purchasePrice: 180, currentPrice: 182),
            MockHolding(symbol: "XAUUSD", assetType: "Gold", quantity: 2,
                        purchasePrice: 1950, currentPrice: 1975)
        ]
    }
}
