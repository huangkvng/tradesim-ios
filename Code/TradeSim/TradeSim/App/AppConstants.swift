import Foundation

/// Shared constants for TradeSim application.
/// Using a caseless enum as a namespace — no instances can be created.
enum AppConstants {
    /// Starting virtual coin balance for new users
    static let startingCoinBalance: Double = 1000.0

    /// UserDefaults key for persisting the guest UUID
    static let guestIDUserDefaultsKey = "tradesim.guestID"

    /// Disclaimer shown on home screen and required by App Store compliance
    static let disclaimerText = "For entertainment only — not financial advice. No real money involved."

    /// Maximum number of rewarded ads a user can watch per day
    static let maxDailyAds = 10

    /// AdMob App ID — read from Info.plist GADApplicationIdentifier key.
    /// Set in Config.xcconfig for production; falls back to empty string.
    static let adMobAppID: String = Bundle.main.infoDictionary?["GADApplicationIdentifier"] as? String ?? ""

    /// Rewarded ad unit ID.
    /// In DEBUG builds, uses Google's public test ad unit ID — safe to commit.
    /// In RELEASE builds, reads from Info.plist RewardedAdUnitID (injected via xcconfig).
    static let rewardedAdUnitID: String = {
        #if DEBUG
        return "ca-app-pub-3940256099942544/1712485313"
        #else
        return Bundle.main.infoDictionary?["RewardedAdUnitID"] as? String ?? ""
        #endif
    }()
}
