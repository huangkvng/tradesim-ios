import Foundation

/// Tracks whether the user has claimed their one free spin for today.
///
/// Stateless — reads/writes UserDefaults directly. No instance needed.
/// The free spin resets each calendar day regardless of app restarts.
struct DailyFreeSpinTracker {

    // MARK: - UserDefaults Key

    private static let lastSpinDateKey = "tradesim.freeSpinDate"

    // MARK: - Read

    /// True if the user has not yet used their free spin today.
    ///
    /// Returns true when:
    /// - No date has ever been stored (first app launch), OR
    /// - The stored date is not today (i.e., it was used on a prior calendar day).
    static var hasFreeSpinAvailable: Bool {
        guard let lastDate = UserDefaults.standard.object(forKey: lastSpinDateKey) as? Date else {
            // Never used — free spin available.
            return true
        }
        // Free spin available again if the stored date is not today.
        return !Calendar.current.isDateInToday(lastDate)
    }

    // MARK: - Write

    /// Marks the free spin as used for today.
    /// Subsequent calls to `hasFreeSpinAvailable` will return false until tomorrow.
    static func markFreeSpinUsed() {
        UserDefaults.standard.set(Date(), forKey: lastSpinDateKey)
    }

    // MARK: - Testing Utilities

    /// Clears the stored free spin date. Use only in tests or debug builds.
    static func resetForTesting() {
        UserDefaults.standard.removeObject(forKey: lastSpinDateKey)
    }
}
