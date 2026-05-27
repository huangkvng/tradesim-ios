import SwiftUI
import SwiftData

/// Root view of TradeSim — VStack wrapping DisclaimerBanner + TabView with eight tabs.
/// DisclaimerBanner (CMP-01) sits ABOVE the TabView so it is permanently visible on every tab without scrolling.
/// TradingService is created in .onAppear once the modelContext is available.
/// MarketDataService is injected from TradeSimApp (one shared instance for the whole app).
/// Tutorial overlay, free spin banner, and milestone toast are layered on top of the TabView.
struct HomeView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    // MARK: - Queries

    @Query private var users: [User]

    // MARK: - State

    @State private var selectedTab: Int = 0
    @State private var tradingService: TradingService?
    @State private var tutorialVM: TutorialViewModel
    @State private var showFreeSpinBanner = false
    @State private var showMilestoneToast = false
    @State private var milestoneMessage = ""

    // MARK: - Injected Services

    /// Shared MarketDataService from TradeSimApp — passed down to PortfolioView.
    let marketDataService: MarketDataService

    // MARK: - Init

    init(marketDataService: MarketDataService) {
        self.marketDataService = marketDataService
        _tutorialVM = State(initialValue: TutorialViewModel(marketDataService: marketDataService))
    }

    // MARK: - Free Spin Tracker

    private let spinTracker = DailyFreeSpinTracker()

    // MARK: - Guest Identity

    private let guestID: String = GuestUserService.getOrCreateGuestID()

    // MARK: - Current User

    private var currentUser: User? {
        users.first(where: { $0.guestID == guestID })
    }

    private var coinBalance: Double {
        currentUser?.coinBalance ?? 0
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // CMP-01: DisclaimerBanner above the TabView — always visible on every tab without scrolling.
            // Must be non-dismissible and permanent per compliance requirement.
            DisclaimerBanner()

        TabView(selection: $selectedTab) {
            // Tab 1 — Home
            homeTab
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)

            // Tab 2 — Portfolio
            portfolioTab
                .tabItem {
                    Label("Portfolio", systemImage: "chart.bar.fill")
                }
                .tag(1)

            // Tab 3 — Markets (browse all 18 assets with live prices, tap to trade)
            AssetListView(marketDataService: marketDataService)
                .tabItem {
                    Label("Markets", systemImage: "chart.bar.fill")
                }
                .tag(2)

            // Tab 4 — History
            TransactionHistoryView(guestID: guestID)
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
                .tag(3)

            // Tab 5 — Earn Coins (monetization loop: ad → spin → reward)
            EarnCoinsView()
                .tabItem {
                    Label("Earn Coins", systemImage: "gift.fill")
                }
                .tag(4)

            // Tab 6 — Settings (tutorial restart, free spin status)
            SettingsView(marketDataService: marketDataService)
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(5)

            // Tab 7 — Watchlist (entry point 3 of 3 for watchlist feature)
            WatchlistView(ownerID: guestID, marketDataService: marketDataService)
                .tabItem {
                    Label("Watchlist", systemImage: "bookmark")
                }
                .tag(6)

            // Tab 8 — Leaderboard (local ranking with simulated competitors)
            LeaderboardView(
                guestID: guestID,
                coinBalance: coinBalance,
                marketDataService: marketDataService
            )
            .tabItem {
                Label("Leaderboard", systemImage: "list.number")
            }
            .tag(7)
        }
        } // end outer VStack (DisclaimerBanner + TabView)
        // Tutorial overlay covers the entire TabView including tab bar
        .overlay {
            if tutorialVM.shouldShowTutorial {
                TutorialOverlayView(viewModel: tutorialVM)
                    .transition(.opacity)
                    .animation(.easeInOut, value: tutorialVM.shouldShowTutorial)
            }
        }
        // Free spin banner anchored to top
        .overlay(alignment: .top) {
            if showFreeSpinBanner {
                FreeSpinBannerView(
                    onDismiss: { withAnimation { showFreeSpinBanner = false } },
                    onSpinNow: { selectedTab = 4 }  // Navigate to Earn Coins tab (index 4)
                )
                .transition(.move(edge: .top).combined(with: .opacity))
                .padding(.top, 8)
            }
        }
        .animation(.spring(), value: showFreeSpinBanner)
        // Milestone toast anchored to top, above the free spin banner
        .overlay(alignment: .top) {
            if showMilestoneToast {
                Text(milestoneMessage)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.green.opacity(0.9))
                    .foregroundStyle(.white)
                    .clipShape(.capsule)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 60)
            }
        }
        .onAppear {
            // Initialize TradingService once the environment modelContext is ready.
            if tradingService == nil {
                tradingService = TradingService(context: context)
            }
        }
        .task {
            showFreeSpinBanner = DailyFreeSpinTracker.hasFreeSpinAvailable
            // Register one-time observer: advances tutorial step when first trade fires
            tutorialVM.observeFirstTrade()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                showFreeSpinBanner = DailyFreeSpinTracker.hasFreeSpinAvailable
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .firstTradeCompleted)) { _ in
            milestoneMessage = "+100 Bonus Coins! First Trade Complete!"
            withAnimation { showMilestoneToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation { showMilestoneToast = false }
            }
        }
    }

    // MARK: - Home Tab

    private var homeTab: some View {
        NavigationStack {
            ScrollView {
                    VStack(spacing: 16) {
                        // Coin balance summary card
                        VStack(spacing: 4) {
                            Text("Coin Balance")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(Int(coinBalance)) coins")
                                .font(.title)
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding(.horizontal)

                        // Go to Portfolio shortcut
                        Button {
                            selectedTab = 1
                        } label: {
                            Label("Go to Portfolio", systemImage: "chart.bar.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.horizontal)

                        // Earn Coins shortcut
                        Button {
                            selectedTab = 4
                        } label: {
                            Label("Earn Coins", systemImage: "gift.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.green)
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
            }
            .navigationTitle("TradeSim")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Label("\(Int(coinBalance)) coins",
                          systemImage: "bitcoinsign.circle")
                        .font(.subheadline)
                }
            }
        }
    }

    // MARK: - Portfolio Tab

    @ViewBuilder
    private var portfolioTab: some View {
        if let tradingService {
            PortfolioView(
                tradingService: tradingService,
                marketDataService: marketDataService
            )
        } else {
            // TradingService not ready yet (onAppear not fired)
            ProgressView("Loading...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

#Preview {
    HomeView(marketDataService: MarketDataService())
}
