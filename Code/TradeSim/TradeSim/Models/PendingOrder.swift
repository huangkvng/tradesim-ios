import Foundation
import SwiftData

/// Represents a pending limit or stop-loss order awaiting price-based execution.
/// `orderType` and `status` are stored as raw String values (not enums) to avoid
/// SwiftData silent persistence failures on iOS 17 — same pattern as Transaction.type.
@Model
final class PendingOrder {
    var id: UUID
    var assetSymbol: String
    var assetType: AssetType      // Codable enum — safe for direct SwiftData storage
    var orderType: String         // "limitBuy" | "limitSell" | "stopLoss"
    var status: String            // "pending" | "executed" | "cancelled"
    var quantity: Double
    var targetPrice: Double       // Limit price (limitBuy/limitSell) or stop threshold (stopLoss)
    var executionPrice: Double?   // Set at execution time; nil while pending
    var createdAt: Date
    var executedAt: Date?
    var ownerID: String

    // MARK: - Computed enum accessors (NOT stored properties)

    enum OrderType: String {
        case limitBuy
        case limitSell
        case stopLoss
    }

    enum Status: String {
        case pending
        case executed
        case cancelled
    }

    var orderTypeEnum: OrderType { OrderType(rawValue: orderType) ?? .limitBuy }
    var statusEnum: Status { Status(rawValue: status) ?? .pending }

    // MARK: - Init

    init(
        assetSymbol: String,
        assetType: AssetType,
        orderType: String,
        quantity: Double,
        targetPrice: Double,
        ownerID: String
    ) {
        self.id = UUID()
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.orderType = orderType
        self.status = "pending"
        self.quantity = quantity
        self.targetPrice = targetPrice
        self.executionPrice = nil
        self.createdAt = Date()
        self.executedAt = nil
        self.ownerID = ownerID
    }
}
