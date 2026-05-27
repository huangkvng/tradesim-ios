import Foundation
import SwiftData

/// Represents an active position (asset held) by a user.
/// Persisted via SwiftData. User relationship (ownerID) added in Phase 2.
@Model
final class Holding {
    var id: UUID
    var assetSymbol: String
    var assetType: AssetType
    var quantity: Double
    var purchasePrice: Double
    var purchaseDate: Date
    var ownerID: String = ""

    init(
        assetSymbol: String,
        assetType: AssetType,
        quantity: Double,
        purchasePrice: Double,
        ownerID: String = ""
    ) {
        self.id = UUID()
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.quantity = quantity
        self.purchasePrice = purchasePrice
        self.purchaseDate = Date()
        self.ownerID = ownerID
    }
}
