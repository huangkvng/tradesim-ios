import SwiftUI
import SwiftData

@main
struct TradeSimApp: App {

    /// Launch router — determines initial screen (tutorial vs main) by reading UserDefaults at init.
    /// Injected as environment object into HomeView for access across the view hierarchy.
    @State private var router = AppRouter()

    /// Consent manager — handles GDPR/CCPA UMP flow and gates AdMob initialization.
    /// Injected as environment object so SettingsView can call presentPrivacyOptionsForm().
    @State private var consentManager = ConsentManager()

    /// Shared SwiftData ModelContainer configured with all four persistent model types.
    /// MarketPrice is intentionally excluded — it is a transient struct, not an @Model.
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            User.self,
            Holding.self,
            Transaction.self,
            SpinRecord.self,
            WatchlistItem.self,
            LeaderboardEntry.self,
            HallOfFameEntry.self,
            // Phase 13: Advanced Trading Tools
            PendingOrder.self,
            PriceAlert.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    /// Single shared MarketDataService instance for the entire app.
    /// All ViewModels that need prices receive this same instance — do NOT create additional instances.
    @State private var marketDataService = MarketDataService()

    /// Notification service — wraps UNUserNotificationCenter for permission + local delivery.
    @State private var notificationService = NotificationService()

    /// Order service — checks PendingOrders and PriceAlerts against live prices on each poll cycle.
    @State private var orderService: OrderService? = nil

    /// scenePhase drives the polling lifecycle: start on .active, stop on .background.
    @Environment(\.scenePhase) private var scenePhase

    // NOTE: AdMob initialization is NOT called directly in TradeSimApp.
    // ConsentManager.requestConsentAndLoadAds() gates GADMobileAds.sharedInstance().start()
    // behind ConsentInformation.shared.canRequestAds to comply with GDPR/CCPA.
    // Triggered via .task{} on WindowGroup content — runs once at app launch.

    var body: some Scene {
        WindowGroup {
            HomeView(marketDataService: marketDataService)
                .environment(router)
                .environment(consentManager)
                .environment(notificationService)
                .onAppear {
                    // Ensure guest UUID is created at first launch (ONB-04)
                    let guestID = GuestUserService.getOrCreateGuestID()
                    // Seed the real User record if missing (e.g. after schema migration wipes the store).
                    // Idempotent: only inserts if no User exists for this guestID.
                    let mainContext = sharedModelContainer.mainContext
                    let userDescriptor = FetchDescriptor<User>(
                        predicate: #Predicate { $0.guestID == guestID }
                    )
                    if let existingUsers = try? mainContext.fetch(userDescriptor),
                       existingUsers.isEmpty {
                        mainContext.insert(User(guestID: guestID))
                        try? mainContext.save()
                    }
                    // Seed leaderboard simulated players on first launch (idempotent)
                    LeaderboardSeeder(context: sharedModelContainer.mainContext).seedIfNeeded(
                        guestID: guestID
                    )
                    // Initialize OrderService with TradingService bound to main context
                    if orderService == nil {
                        let tradingService = TradingService(context: sharedModelContainer.mainContext)
                        orderService = OrderService(tradingService: tradingService, notificationService: notificationService)
                    }
                    // Start 30-second CoinGecko+Finnhub polling loop
                    Task { await marketDataService.startPolling() }
                    // Fetch Alpha Vantage once at launch (25 calls/day limit — do NOT poll)
                    Task { await marketDataService.fetchOnDemand() }
                }
                // Request UMP consent and gate AdMob initialization on canRequestAds.
                // ConsentManager owns GADMobileAds.sharedInstance().start() — do NOT call it elsewhere.
                // afterOnboarding: true — consent runs unconditionally at launch; UMP SDK handles
                // geography detection and only shows the form in EEA/GDPR regions.
                .task {
                    await consentManager.requestConsentAndLoadAds(afterOnboarding: true)
                }
        }
        .modelContainer(sharedModelContainer)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                // App came to foreground — resume polling and refresh Alpha Vantage
                Task { await marketDataService.startPolling() }
                Task { await marketDataService.fetchOnDemand() }
                // Check orders on foreground activation using latest known prices
                // (MarketDataService has no AsyncStream — piggybacks on scene activation)
                Task {
                    let prices = await marketDataService.prices
                    if let orderService = orderService {
                        orderService.checkOrders(
                            prices: prices,
                            context: sharedModelContainer.mainContext,
                            ownerID: GuestUserService.getOrCreateGuestID()
                        )
                    }
                }
            case .background:
                // App went to background — stop polling to conserve battery/quota
                Task { await marketDataService.stopPolling() }
            default:
                break
            }
        }
    }
}
