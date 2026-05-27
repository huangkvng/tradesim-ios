import Foundation
import SwiftData

// MARK: - SpinTier

/// A single tier on the spin wheel with its probability and reward.
struct SpinTier {
    let label: String
    let coins: Double
    let probability: Double  // decimal: 0.40, 0.35, 0.20, 0.04, 0.01
    let segmentIndex: Int    // 0–4, maps to physical wheel segment position

    init(_ label: String, _ coins: Double, _ probability: Double, _ segmentIndex: Int) {
        self.label = label
        self.coins = coins
        self.probability = probability
        self.segmentIndex = segmentIndex
    }
}

// MARK: - SpinResult

/// The deterministic outcome of a single spin.
/// `rotationAngle` is computed from `tier` — the animation follows the math.
struct SpinResult {
    let tier: SpinTier
    let rotationAngle: Double  // degrees to rotate the wheel so the winning segment aligns with the pointer
    let source: String         // "free" or "rewarded_ad"
}

// MARK: - SpinService

/// Probability engine for the spin wheel. Determines winning tier using cumulative
/// probability BEFORE computing the rotation angle. Persists every spin to SwiftData.
///
/// Architecture note: SpinService is @Observable so parent views can observe
/// spin state, but it is NOT responsible for awarding coins to the UI layer.
/// Callers must call `awardCoins(result:to:)` after the animation completes.
@Observable
final class SpinService {

    // MARK: Tiers (probability distribution)
    // Spec: 40%→100, 35%→250, 20%→500, 4%→1000, 1%→5000 coins
    private let tiers: [SpinTier] = [
        SpinTier("100 Coins",   100,  0.40, 0),
        SpinTier("250 Coins",   250,  0.35, 1),
        SpinTier("500 Coins",   500,  0.20, 2),
        SpinTier("1,000 Coins", 1000, 0.04, 3),
        SpinTier("5,000 Coins", 5000, 0.01, 4)
    ]

    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Computed properties (for consumers that need the tier list)

    var availableTiers: [SpinTier] { tiers }

    // MARK: - spin()

    /// Computes the winning tier using cumulative probability, then derives the
    /// rotation angle required to land that segment under the pointer.
    ///
    /// CRITICAL: winner is fixed before `rotationAngle` is ever computed.
    /// The wheel animation follows the math — not the other way around.
    ///
    /// - Parameter source: "free" or "rewarded_ad"
    /// - Returns: SpinResult with deterministic tier and rotation angle
    func spin(source: String) -> SpinResult {
        // Step 1: Determine winner via cumulative probability
        let roll = Double.random(in: 0..<1.0)
        var cumulative = 0.0
        var winner = tiers[0]  // fallback to first tier (never nil)

        for tier in tiers {
            cumulative += tier.probability
            if roll < cumulative {
                winner = tier
                break
            }
        }

        // Step 2: Compute rotation angle so winner's segment aligns with top pointer
        // SpinWheelView draws segment[i] starting at: i * 72° - 90°  (canvas offset = -π/2)
        // Canvas center of segment[i] = i * 72° - 90° + 36° = i * 72° - 54°
        // Pointer is at 270° (12 o'clock / top) in iOS canvas coordinates.
        // To bring segment center to 270°: rotation = (270° - canvasCenter) mod 360°
        // Add 5 full extra rotations (1800°) for visual effect.
        let segmentDegrees = 360.0 / Double(tiers.count)  // 72.0
        let canvasCenter = Double(winner.segmentIndex) * segmentDegrees - 90.0 + (segmentDegrees / 2.0)
        let normalized = ((270.0 - canvasCenter).truncatingRemainder(dividingBy: 360.0) + 360.0)
                         .truncatingRemainder(dividingBy: 360.0)
        let baseAngle = (360.0 * 5) + normalized

        // Small random offset within ±10° to avoid a mechanical/predictable feel
        let jitter = Double.random(in: -10.0...10.0)
        let rotationAngle = baseAngle + jitter

        // Step 3: Persist SpinRecord to SwiftData
        let record = SpinRecord(coinsAwarded: winner.coins, source: source)
        context.insert(record)
        try? context.save()

        return SpinResult(tier: winner, rotationAngle: rotationAngle, source: source)
    }

    // MARK: - awardCoins()

    /// Awards coins from a spin result to the given user.
    /// Must be called by the parent/caller after animation completes — not inside spin().
    ///
    /// - Parameters:
    ///   - result: The SpinResult from a previous spin() call
    ///   - user: The User whose coinBalance should be updated
    func awardCoins(result: SpinResult, to user: User) {
        user.coinBalance += result.tier.coins
        try? context.save()
    }
}
