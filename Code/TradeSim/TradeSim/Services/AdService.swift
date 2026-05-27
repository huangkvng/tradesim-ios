import Foundation
import GoogleMobileAds
import UIKit

/// Manages the lifecycle of rewarded ads: loading, presenting, and reward callback bridging.
///
/// Usage:
///   1. Call `await loadAd()` once at startup (or after ad consumption).
///   2. Before showing: check `DailyAdTracker.canWatchAd` AND `ConsentManager.canShowAds`.
///   3. Call `let earned = await adService.presentAd(from: viewController)`.
///   4. If `earned == true`, award coins in the CALLER — AdService never mutates coin balance.
///
/// CRITICAL: Coins are awarded by the caller after presentAd() returns true.
/// AdService only reports whether the reward was earned via userDidEarnRewardHandler.
///
/// AdMob initialized by ConsentManager after consent — do not call start() here.
@MainActor
final class AdService: NSObject, FullScreenContentDelegate {

    // MARK: - State

    /// Currently loaded rewarded ad. Nil if not yet loaded or already consumed.
    private var rewardedAd: RewardedAd?

    /// True while an ad is actively being fetched — prevents double-load races.
    private(set) var isLoading: Bool = false

    /// Pending continuation from presentAd(). Resumed with false on early dismiss,
    /// or with true inside userDidEarnRewardHandler. Nil when no ad is being presented.
    private var presentationContinuation: CheckedContinuation<Bool, Never>?

    // MARK: - Loading

    /// Loads a rewarded ad and stores it in `rewardedAd`.
    /// Safe to call multiple times; subsequent calls while loading are no-ops.
    func loadAd() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let ad = try await RewardedAd.load(
                with: AppConstants.rewardedAdUnitID,
                request: Request()
            )
            ad.fullScreenContentDelegate = self
            rewardedAd = ad
        } catch {
            // AdError from SDK — log and leave rewardedAd nil so callers see not-loaded state.
            print("[AdService] Failed to load rewarded ad: \(error.localizedDescription)")
            rewardedAd = nil
        }
    }

    // MARK: - Presentation

    /// Presents the loaded rewarded ad from the given view controller.
    ///
    /// - Returns: `true` only if the user watched the full ad and the reward handler fired.
    ///   Returns `false` if no ad is loaded or the user dismissed early.
    func presentAd(from viewController: UIViewController) async -> Bool {
        guard let ad = rewardedAd else {
            return false
        }

        return await withCheckedContinuation { continuation in
            presentationContinuation = continuation
            ad.present(from: viewController) {
                // userDidEarnRewardHandler — fires only when reward is fully earned.
                // Resume immediately and clear the stored continuation.
                self.presentationContinuation?.resume(returning: true)
                self.presentationContinuation = nil
            }
            // Consume the ad immediately; a new one will be pre-loaded after dismissal.
            rewardedAd = nil
        }
    }

    // MARK: - FullScreenContentDelegate

    /// Called when the ad is dismissed. If the ad wasn't already consumed (reward earned),
    /// clear rewardedAd so callers don't hold a reference to a used ad.
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in
            // rewardedAd is set to nil in presentAd() before the delegate fires in the reward case.
            // This covers the early-dismiss case where the user closes before earning the reward.
            if rewardedAd != nil {
                rewardedAd = nil
            }
            // If the continuation is still pending (reward handler did NOT fire — early dismiss),
            // resolve it with false now. Without this, handleWatchAd() hangs indefinitely,
            // isLoadingAd stays true, and the Watch Ad button is permanently disabled.
            if let continuation = presentationContinuation {
                continuation.resume(returning: false)
                presentationContinuation = nil
            }
            // Pre-load next ad after dismissal so it's ready for the user's next watch.
            await loadAd()
        }
    }
}
