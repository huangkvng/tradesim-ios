import Foundation
import SwiftData

/// Represents a TradeSim guest user.
/// Persisted via SwiftData. Relationships (to Holding, Transaction) are added in Phase 2.
@Model
final class User {
    var guestID: String
    var coinBalance: Double
    var createdAt: Date

    init(guestID: String, coinBalance: Double = AppConstants.startingCoinBalance) {
        self.guestID = guestID
        self.coinBalance = coinBalance
        self.createdAt = Date()
    }
}
