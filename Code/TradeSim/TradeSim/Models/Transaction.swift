import Foundation
import SwiftData

/// Records a completed buy or sell trade.
/// `type` is stored as String ("buy"/"sell") rather than an enum to avoid SwiftData
/// migration issues if additional transaction types are introduced in future phases.
@Model
final class Transaction {
    var id: UUID
    var type: String          // "buy" or "sell"
    var assetSymbol: String
    var assetType: AssetType
    var quantity: Double
    var pricePerUnit: Double
    var executedAt: Date
    var pnl: Double           // Profit/loss realised on sell; 0.0 for buy transactions
    var ownerID: String = ""

    init(
        type: String,
        assetSymbol: String,
        assetType: AssetType,
        quantity: Double,
        pricePerUnit: Double,
        pnl: Double = 0.0,
        ownerID: String = ""
    ) {
        self.id = UUID()
        self.type = type
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.quantity = quantity
        self.pricePerUnit = pricePerUnit
        self.pnl = pnl
        self.executedAt = Date()
        self.ownerID = ownerID
    }
}
