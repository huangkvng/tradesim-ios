import UserMessagingPlatform
import GoogleMobileAds
import Foundation
import UIKit

/// Manages GDPR/CCPA consent and gates AdMob initialization.
///
/// Call `requestConsentAndLoadAds()` once at app launch (after onboarding) from TradeSimApp.
/// The order is mandated by Google: requestConsentInfoUpdate → loadAndPresentIfRequired →
/// canRequestAds check → GADMobileAds.sharedInstance().start().
///
/// ATT (App Tracking Transparency) is handled internally by the UMP SDK via the IDFA message
/// configured in AdMob console. Do NOT call ATTrackingManager.requestTrackingAuthorization
/// separately — this causes a double prompt.
@Observable
@MainActor
final class ConsentManager {

    // MARK: - Published State

    /// True once consent has been resolved and GADMobileAds.sharedInstance().start() has been called.
    var canShowAds: Bool = false

    /// True if the user is in a region where privacy options (GDPR) can be revisited.
    var isPrivacyOptionsRequired: Bool = false

    // MARK: - Consent Flow

    /// Run once at app launch after onboarding is complete.
    ///
    /// - Parameter afterOnboarding: Pass `false` to skip the entire flow (e.g., during tutorial).
    ///   Defaults to `true`.
    func requestConsentAndLoadAds(afterOnboarding: Bool = true) async {
        // Only proceed if onboarding is complete — avoids ATT before user sees app value.
        guard afterOnboarding else { return }

        // Step 1: Update consent information on every launch.
        let parameters = RequestParameters()
        // Debug only — uncomment to test EEA consent form in Simulator:
        // let debugSettings = UMPDebugSettings()
        // debugSettings.testDeviceIdentifiers = ["YOUR-TEST-DEVICE-ID"]
        // debugSettings.geography = .EEA
        // parameters.debugSettings = debugSettings

        await withCheckedContinuation { continuation in
            ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { error in
                if let error {
                    print("[ConsentManager] requestConsentInfoUpdate error: \(error)")
                }
                continuation.resume()
            }
        }

        // Step 2: Present consent form if required.
        // This also triggers the ATT (IDFA) prompt if configured in AdMob console.
        // Do NOT call ATTrackingManager.requestTrackingAuthorization separately.
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            print("[ConsentManager] No active window scene — skipping consent form")
            return
        }

        do {
            try await ConsentForm.loadAndPresentIfRequired(from: rootVC)
        } catch {
            print("[ConsentManager] loadAndPresentIfRequired error: \(error)")
        }

        // Step 3: Update privacy options availability for Settings UI.
        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required

        // Step 4: Gate AdMob init on consent — NEVER call start() before this check.
        if ConsentInformation.shared.canRequestAds {
            await MobileAds.shared.start()
            canShowAds = true
        }
    }

    // MARK: - Privacy Options Form

    /// Present the privacy options form from a given view controller.
    ///
    /// Call from SettingsView when user taps "Manage Ad Preferences".
    /// Only shows if `isPrivacyOptionsRequired` is true (EEA/GDPR regions).
    func presentPrivacyOptionsForm(from viewController: UIViewController) async {
        guard ConsentInformation.shared.privacyOptionsRequirementStatus == .required else { return }
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: viewController)
        } catch {
            print("[ConsentManager] presentPrivacyOptionsForm error: \(error)")
        }
        // Re-check after user updates preferences.
        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        canShowAds = ConsentInformation.shared.canRequestAds
    }
}
