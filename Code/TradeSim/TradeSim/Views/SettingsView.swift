import SwiftUI
import SafariServices

struct SettingsView: View {
    let marketDataService: MarketDataService
    @State private var tutorialVM: TutorialViewModel
    @State private var showTutorialOverlay = false

    init(marketDataService: MarketDataService) {
        self.marketDataService = marketDataService
        _tutorialVM = State(initialValue: TutorialViewModel(marketDataService: marketDataService))
    }
    @State private var showPrivacyPolicy = false
    @Environment(ConsentManager.self) private var consentManager
    private let spinTracker = DailyFreeSpinTracker()  // Phase 4 service

    var body: some View {
        NavigationStack {
            List {
                Section("Tutorial") {
                    Button("Restart Tutorial") {
                        tutorialVM.restart()
                        showTutorialOverlay = true
                    }
                    .foregroundStyle(Color.accentColor)

                    Text("Guides you through placing your first trade in under 3 minutes.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Daily Spin") {
                    HStack {
                        Label("Free Spin Status", systemImage: "sparkles")
                        Spacer()
                        Text(DailyFreeSpinTracker.hasFreeSpinAvailable ? "Ready" : "Used Today")
                            .foregroundStyle(DailyFreeSpinTracker.hasFreeSpinAvailable ? .green : .secondary)
                    }
                }

                Section("Privacy & Legal") {
                    // Privacy Policy row — opens in-app SFSafariViewController
                    Button {
                        showPrivacyPolicy = true
                    } label: {
                        HStack {
                            Label("Privacy Policy", systemImage: "hand.raised.fill")
                            Spacer()
                            Image(systemName: "arrow.up.right.square").foregroundStyle(.secondary)
                        }
                    }
                    .foregroundStyle(.primary)

                    // Manage Ad Preferences — only shown for GDPR users (isPrivacyOptionsRequired = true)
                    if consentManager.isPrivacyOptionsRequired {
                        Button("Manage Ad Preferences") {
                            Task { await showAdPreferencesForm() }
                        }
                        .foregroundStyle(.primary)
                    }

                    // Disclaimer text
                    Text("TradeSim is for entertainment only. No real money is involved. Not financial advice.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
        .overlay {
            if showTutorialOverlay {
                TutorialOverlayView(viewModel: tutorialVM)
                    .transition(.opacity)
                    .animation(.easeInOut, value: showTutorialOverlay)
                    .onChange(of: tutorialVM.shouldShowTutorial) { _, isShowing in
                        if !isShowing { showTutorialOverlay = false }
                    }
            }
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            SafariView(url: URL(string: "https://example.com/tradesim-privacy")!)
                .ignoresSafeArea()
        }
    }

    // MARK: - Ad Preferences

    private func showAdPreferencesForm() async {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }
        await consentManager.presentPrivacyOptionsForm(from: rootVC)
    }
}

// MARK: - SafariView Bridge

/// UIViewControllerRepresentable bridge for SFSafariViewController.
/// Used to open the Privacy Policy URL in-app without leaving TradeSim.
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}
