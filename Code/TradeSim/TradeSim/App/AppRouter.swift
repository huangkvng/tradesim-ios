import Foundation
import Observation

// MARK: - App Route Enum

/// Defines the possible launch destinations for TradeSim.
///
/// AppRouter reads UserDefaults at init and sets currentRoute to the correct destination.
/// This drives the initial screen shown at app launch — HomeView uses TutorialViewModel
/// for real-time overlay visibility; AppRouter handles the initial launch routing decision.
enum AppRoute {
    case tutorial   // First-time or restarted tutorial users
    case main       // Returning users who completed or skipped tutorial
}

// MARK: - AppRouter

/// @Observable launch router for TradeSim.
///
/// Reads UserDefaults at init to determine whether to route new users to the tutorial
/// or returning users directly to the main app. Injected as an environment object from
/// TradeSimApp into HomeView and all downstream views.
///
/// Design note: AppRouter's currentRoute is used for initial launch routing only.
/// Real-time tutorial overlay visibility is driven by TutorialViewModel.shouldShowTutorial,
/// not by AppRouter.currentRoute.
@Observable
class AppRouter {
    var currentRoute: AppRoute

    init() {
        let defaults = UserDefaults.standard
        let hasCompleted = defaults.bool(forKey: "tutorial.hasCompleted")
        let hasSkipped = defaults.bool(forKey: "tutorial.hasSkipped")
        if hasCompleted || hasSkipped {
            self.currentRoute = .main
        } else {
            self.currentRoute = .tutorial
        }
    }

    /// Transitions to the main app (e.g., after tutorial completes or is skipped).
    func goToMain() {
        currentRoute = .main
    }

    /// Transitions to the tutorial (e.g., after user taps "Restart Tutorial" in Settings).
    func goToTutorial() {
        currentRoute = .tutorial
    }
}
