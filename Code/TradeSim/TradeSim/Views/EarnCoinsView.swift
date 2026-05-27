import SwiftUI
import SwiftData

// MARK: - EarnCoinsViewModel

/// View model for EarnCoinsView. Holds all mutable UI state for the monetization loop.
///
/// @Observable — EarnCoinsView uses @State private var viewModel = EarnCoinsViewModel()
/// (correct ownership pattern; @StateObject is for ObservableObject only).
@Observable
final class EarnCoinsViewModel {

    /// Number of rewarded ads watched today (read from DailyAdTracker).
    var adsWatched: Int = DailyAdTracker.adsWatchedToday

    /// Whether the user has a free spin available today (read from DailyFreeSpinTracker).
    var hasFreeSpinToday: Bool = DailyFreeSpinTracker.hasFreeSpinAvailable

    /// True while the spin wheel is animating.
    var isSpinning: Bool = false

    /// Current rotation angle for SpinWheelView. Accumulates on each spin.
    var rotationAngle: Double = 0

    /// The result of the most recent spin. Set before showResult becomes true.
    var spinResult: SpinResult? = nil

    /// True when SpinResultView should be presented as a sheet.
    var showResult: Bool = false

    /// True while an ad is being loaded or presented.
    var isLoadingAd: Bool = false

    /// True when OddsTableView sheet should be presented.
    var showOddsTable: Bool = false
}

// MARK: - EarnCoinsView

/// Full monetization loop UI: rewarded ad → spin wheel → celebration overlay.
///
/// Components:
/// - Coin balance display (live from SwiftData query)
/// - SpinWheelView (Canvas-based, spring animation)
/// - "Watch Ad to Spin" button with daily counter (X/10)
/// - "Free Spin" button (available once per day)
/// - Toolbar info button → OddsTableView sheet (ADS-03 compliance)
///
/// Flow: Watch Ad → AdService.presentAd() → DailyAdTracker.recordAdWatched() →
///       SpinService.spin() → SpinWheelView animates → SpinResultView overlay →
///       awardCoins() → coin balance updates
struct EarnCoinsView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var context
    @Environment(ConsentManager.self) private var consentManager

    // MARK: - Queries

    /// All users from SwiftData. Filter by guestID to get the current user.
    @Query private var users: [User]

    // MARK: - State

    @State private var viewModel = EarnCoinsViewModel()

    /// AdService manages rewarded ad lifecycle (load, present, reward callback).
    @State private var adService = AdService()

    /// Captured UIViewController for AdMob presentation.
    /// Updated asynchronously by AdViewControllerRepresentable.background{}.
    @State private var adVC: UIViewController = UIViewController()

    // MARK: - Guest Identity

    private let guestID: String = GuestUserService.getOrCreateGuestID()

    // MARK: - Current User

    private var currentUser: User? {
        users.first(where: { $0.guestID == guestID })
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    coinBalanceCard
                    spinWheelSection
                    watchAdButton
                    freeSpinButton
                }
                .padding()
            }
            .navigationTitle("Earn Coins")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.showOddsTable = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("View spin odds")
                }
            }
            .sheet(isPresented: $viewModel.showOddsTable) {
                OddsTableView()
            }
            .sheet(isPresented: $viewModel.showResult) {
                if let result = viewModel.spinResult {
                    SpinResultView(result: result, onDismiss: {
                        viewModel.showResult = false
                    })
                    .presentationDetents([.fraction(0.5)])
                    .presentationDragIndicator(.hidden)
                }
            }
        }
        // AdViewControllerRepresentable is attached as an invisible .background{}
        // so it participates in the SwiftUI hierarchy and captures a UIViewController.
        .background(AdViewControllerRepresentable(viewController: $adVC))
        .task {
            // Pre-load ad at view appearance so it's ready when user taps Watch Ad.
            await adService.loadAd()
        }
    }

    // MARK: - Coin Balance Card

    @ViewBuilder
    private var coinBalanceCard: some View {
        VStack(spacing: 4) {
            Text("Coin Balance")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("💰 \(Int(currentUser?.coinBalance ?? 0)) coins")
                .font(.title2)
                .fontWeight(.bold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    // MARK: - Spin Wheel Section

    /// Static tier definitions for wheel display — same values as SpinService.
    /// Defined here to avoid creating a SpinService instance just for the label list.
    private static let displayTiers: [SpinTier] = [
        SpinTier("100 Coins",   100,  0.40, 0),
        SpinTier("250 Coins",   250,  0.35, 1),
        SpinTier("500 Coins",   500,  0.20, 2),
        SpinTier("1,000 Coins", 1000, 0.04, 3),
        SpinTier("5,000 Coins", 5000, 0.01, 4)
    ]

    @ViewBuilder
    private var spinWheelSection: some View {
        SpinWheelView(
            tiers: Self.displayTiers,
            rotationAngle: $viewModel.rotationAngle,
            isSpinning: $viewModel.isSpinning,
            onSpinComplete: handleSpinComplete
        )
        .frame(width: 280, height: 280)
    }

    // MARK: - Watch Ad Button

    @ViewBuilder
    private var watchAdButton: some View {
        let canWatch = DailyAdTracker.canWatchAd
        let buttonDisabled = !consentManager.canShowAds || !canWatch || viewModel.isSpinning || viewModel.isLoadingAd

        VStack(spacing: 8) {
            Button {
                Task { await handleWatchAd() }
            } label: {
                HStack {
                    if viewModel.isLoadingAd {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text(watchAdButtonLabel)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(buttonDisabled)
            .padding(.horizontal)

            if !consentManager.canShowAds {
                Text("Ad consent pending — restart app or grant consent in Settings")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
    }

    private var watchAdButtonLabel: String {
        if !consentManager.canShowAds {
            return "Ads Unavailable — Consent Required"
        }
        if !DailyAdTracker.canWatchAd {
            return "10/10 ads watched today — resets at midnight"
        }
        return "Watch Ad to Spin (\(viewModel.adsWatched)/10)"
    }

    // MARK: - Free Spin Button

    @ViewBuilder
    private var freeSpinButton: some View {
        if viewModel.hasFreeSpinToday {
            Button {
                handleFreeSpin()
            } label: {
                Label("Free Spin Available!", systemImage: "gift.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.green)
            .disabled(viewModel.isSpinning)
            .padding(.horizontal)
        }
    }

    // MARK: - Handlers

    /// Watch Ad → reward earned → spin wheel → set result for display.
    private func handleWatchAd() async {
        viewModel.isLoadingAd = true

        // Load ad if not already loaded (loadAd() is idempotent — safe to call again)
        await adService.loadAd()

        // Present the ad — returns true only when user earns the reward
        let earned = await adService.presentAd(from: adVC)

        if earned {
            // Guard: user must exist before spinning — cannot award coins without a User record.
            // This prevents a silent award skip if the @Query hasn't resolved yet at cold start.
            guard let user = currentUser else {
                viewModel.isLoadingAd = false
                return
            }

            DailyAdTracker.recordAdWatched()
            viewModel.adsWatched = DailyAdTracker.adsWatchedToday

            let spinSvc = SpinService(context: context)
            let result = spinSvc.spin(source: "rewarded_ad")

            // Award coins immediately (before spin animation completes — per architecture decision)
            spinSvc.awardCoins(result: result, to: user)

            viewModel.rotationAngle = result.rotationAngle
            viewModel.isSpinning = true
            viewModel.spinResult = result
        }

        viewModel.isLoadingAd = false
    }

    /// Free Spin — mark used, spin, award coins.
    private func handleFreeSpin() {
        // Guard: user must exist before spinning — cannot award coins without a User record.
        guard let user = currentUser else { return }

        DailyFreeSpinTracker.markFreeSpinUsed()
        viewModel.hasFreeSpinToday = false

        let spinSvc = SpinService(context: context)
        let result = spinSvc.spin(source: "free")

        // Award coins immediately (per architecture decision)
        spinSvc.awardCoins(result: result, to: user)

        viewModel.rotationAngle = result.rotationAngle
        viewModel.isSpinning = true
        viewModel.spinResult = result
    }

    /// Called by SpinWheelView after animation settles (~2.5s).
    private func handleSpinComplete() {
        viewModel.isSpinning = false
        viewModel.showResult = true
    }
}

// MARK: - Preview

#Preview {
    EarnCoinsView()
        .modelContainer(for: [User.self, SpinRecord.self, Holding.self, Transaction.self])
        .environment(ConsentManager())
}
