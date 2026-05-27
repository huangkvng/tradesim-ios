import Foundation
import SwiftData

/// Persistent watchlist entry — records that a guest user is watching a specific asset.
/// Uses ownerID (String) matching per project pattern (same as Holding/Transaction — no @Relationship).
/// assetType stored as String to avoid schema migration if AssetType enum gains new cases.
@Model
class WatchlistItem {

    // MARK: - Stored Properties

    var assetSymbol: String = ""
    var assetType: String = ""
    var addedDate: Date = Date()
    var ownerID: String = ""

    // MARK: - Init

    init(assetSymbol: String, assetType: String, ownerID: String) {
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.addedDate = Date()
        self.ownerID = ownerID
    }
}
