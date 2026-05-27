import SwiftUI
import UIKit

// MARK: - AdViewControllerRepresentable

/// SwiftUI/UIKit bridge that captures a UIViewController reference for use with AdMob.
///
/// AdMob's `RewardedAd.present(fromRootViewController:)` requires a UIViewController.
/// SwiftUI does not expose a UIViewController via the environment in a safe way.
/// This representable creates a plain UIViewController and stores a reference to it
/// in a @Binding, allowing SwiftUI views to pass it to AdService.presentAd(from:).
///
/// Usage:
/// ```swift
/// @State private var adVC: UIViewController = UIViewController()
///
/// SomeView()
///     .background(AdViewControllerRepresentable(viewController: $adVC))
/// ```
///
/// Pattern: Research-validated Pattern 3 — canonical SwiftUI/AdMob bridge.
/// Avoids deprecated UIApplication.shared.windows traversal and keyWindow access.
struct AdViewControllerRepresentable: UIViewControllerRepresentable {

    /// Bound to the parent view's @State. Updated once on makeUIViewController.
    @Binding var viewController: UIViewController

    // MARK: - UIViewControllerRepresentable

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        // Assign asynchronously to avoid modifying state during view update pass.
        DispatchQueue.main.async {
            viewController = vc
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        // No-op — we only need the initial UIViewController reference.
    }
}
