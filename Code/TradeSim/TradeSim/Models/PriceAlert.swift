import Foundation
import SwiftData

/// A user-defined price alert that triggers when an asset crosses a threshold.
/// `direction` is stored as raw String ("above"/"below") following the String-backed
/// enum pattern from Transaction.swift to avoid SwiftData persistence issues on iOS 17.
@Model
final class PriceAlert {
    var id: UUID
    var assetSymbol: String
    var direction: String       // "above" | "below"
    var targetPrice: Double
    var isTriggered: Bool
    var createdAt: Date
    var triggeredAt: Date?
    var ownerID: String

    // MARK: - Computed enum accessor (NOT a stored property)

    enum Direction: String {
        case above
        case below
    }

    var directionEnum: Direction { Direction(rawValue: direction) ?? .above }

    // MARK: - Init

    init(
        assetSymbol: String,
        direction: String,
        targetPrice: Double,
        ownerID: String
    ) {
        self.id = UUID()
        self.assetSymbol = assetSymbol
        self.direction = direction
        self.targetPrice = targetPrice
        self.isTriggered = false
        self.createdAt = Date()
        self.triggeredAt = nil
        self.ownerID = ownerID
    }
}
