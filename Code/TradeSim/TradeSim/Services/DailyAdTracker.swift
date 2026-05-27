import Foundation

/// Tracks the number of rewarded ads watched today and enforces the daily cap.
///
/// Stateless — reads/writes UserDefaults directly. No instance needed.
/// The daily count resets automatically when the stored date is not today.
struct DailyAdTracker {

    // MARK: - UserDefaults Keys

    private static let countKey = "tradesim.dailyAd.count"
    private static let dateKey  = "tradesim.dailyAd.date"

    // MARK: - Read

    /// Number of rewarded ads the user has watched in the current calendar day.
    /// Resets to 0 if the stored date is not today (calendar-day midnight boundary).
    static var adsWatchedToday: Int {
        let defaults = UserDefaults.standard
        let storedDate = defaults.object(forKey: dateKey) as? Date

        // If no stored date OR the stored date is not today, reset and return 0.
        if let date = storedDate, Calendar.current.isDateInToday(date) {
            return defaults.integer(forKey: countKey)
        } else {
            // First access today — reset state for the new calendar day.
            defaults.set(0, forKey: countKey)
            defaults.set(Date(), forKey: dateKey)
            return 0
        }
    }

    /// True if the user can still watch a rewarded ad today.
    static var canWatchAd: Bool {
        adsWatchedToday < AppConstants.maxDailyAds
    }

    // MARK: - Write

    /// Records that the user watched one rewarded ad.
    /// Increments today's count and refreshes the stored date to now.
    static func recordAdWatched() {
        let defaults = UserDefaults.standard
        // Read current count (also handles midnight reset via adsWatchedToday).
        let current = adsWatchedToday
        defaults.set(current + 1, forKey: countKey)
        defaults.set(Date(), forKey: dateKey)
    }

    // MARK: - Testing Utilities

    /// Clears all daily ad tracking state. Use only in tests or debug builds.
    static func resetForTesting() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: countKey)
        defaults.removeObject(forKey: dateKey)
    }
}
