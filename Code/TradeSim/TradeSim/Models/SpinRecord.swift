import Foundation
import SwiftData

/// Records a spin wheel event and the coins awarded.
/// `source` is stored as String ("free" or "rewarded_ad") to allow future sources
/// without schema migrations.
@Model
final class SpinRecord {
    var id: UUID
    var date: Date
    var coinsAwarded: Double
    var source: String        // "free" or "rewarded_ad"

    init(coinsAwarded: Double, source: String) {
        self.id = UUID()
        self.coinsAwarded = coinsAwarded
        self.source = source
        self.date = Date()
    }
}
