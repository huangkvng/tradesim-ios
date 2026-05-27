import SwiftUI
import SwiftData

/// Main leaderboard screen.
/// @Query fetches LeaderboardEntry and Transaction records (all players/transactions);
/// prices are bridged from the actor MarketDataService via a 5-second polling Task.
/// CRITICAL: @Query lives in the View struct — NOT in the ViewModel (would crash at runtime).
struct LeaderboardView: View {
    // MARK: - Environment
    @Environment(\.modelContext) private var context

    // MARK: - SwiftData Queries (View-only — do NOT move to ViewModel)
    @Query var entries: [LeaderboardEntry]
    @Query var holdings: [Holding]
    @Query var transactions: [Transaction]

    // MARK: - Injected
    let guestID: String
    let coinBalance: Double
    let marketDataService: MarketDataService

    // MARK: - State
    @State private var viewModel = LeaderboardViewModel()
    @State private var showHallOfFame = false

    /// Prices bridged from the MarketDataService actor ([String: MarketPrice] → [String: Double])
    @State private var currentPrices: [String: Double] = [:]

    // MARK: - Computed

    private var userTransactionCount: Int {
        transactions.filter { $0.ownerID == guestID }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Division filter segmented control
                divisionPicker
                    .padding(.horizontal)
                    .padding(.top, 8)

                if viewModel.isLoading {
                    Spacer()
                    ProgressView("Loading rankings...")
                    Spacer()
                } else {
                    mainContent
                }
            }
            .navigationTitle("Leaderboard")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showHallOfFame = true
                    } label: {
                        Image(systemName: "star.circle")
                    }
                }
            }
            .sheet(isPresented: $showHallOfFame) {
                HallOfFameView()
            }
            .onAppear {
                refreshRankings()
                startPriceBridge()
            }
            .onDisappear {
                viewModel.stopTimer()
            }
            .onChange(of: entries) { _, _ in
                refreshRankings()
            }
            .onChange(of: currentPrices) { _, _ in
                refreshRankings()
            }
            .refreshable {
                refreshRankings()
            }
        }
    }

    // MARK: - Division Picker

    private var divisionPicker: some View {
        Picker("Division", selection: $viewModel.selectedDivision) {
            Text("All").tag(Optional<Division>.none)
            ForEach(Division.allCases, id: \.self) { div in
                Text(div.rawValue).tag(Optional(div))
            }
        }
        .pickerStyle(.segmented)
        .onChange(of: viewModel.selectedDivision) { _, _ in
            refreshRankings()
        }
    }

    // MARK: - Main Content

    private var mainContent: some View {
        VStack(spacing: 0) {
            ScrollView {
                // Podium for top 3 (only shown in "All" filter with enough entries)
                if viewModel.selectedDivision == nil && viewModel.filteredEntries.count >= 3 {
                    LeaderboardPodiumView(top3: Array(viewModel.filteredEntries.prefix(3)))
                        .padding(.horizontal)
                }

                // Rows 4+ (or all rows if filtered by division)
                let startIndex = (viewModel.selectedDivision == nil && viewModel.filteredEntries.count >= 3) ? 3 : 0
                LazyVStack(spacing: 0) {
                    ForEach(Array(viewModel.filteredEntries.dropFirst(startIndex).enumerated()), id: \.element.id) { index, entry in
                        LeaderboardRowView(entry: entry, rank: startIndex + index + 1)
                            .padding(.horizontal)
                        Divider().padding(.leading, 52)
                    }
                }
            }

            // Pinned user row — always visible at bottom with accent background
            if let user = viewModel.userEntry {
                Divider()
                LeaderboardRowView(entry: user, rank: viewModel.userRank)
                    .padding(.horizontal)
                    .background(Color.accentColor.opacity(0.08))

                // Profile card below pinned row
                UserProfileCardView(
                    rank: viewModel.userRank,
                    entry: user,
                    bestAsset: viewModel.bestAssetName,
                    worstAsset: viewModel.worstAssetName
                )
                .padding(.bottom, 8)
            }
        }
    }

    // MARK: - Helpers

    /// Triggers a full ranking refresh using the latest data.
    private func refreshRankings() {
        let service = LeaderboardService(context: context)
        viewModel.updateRankings(
            entries: entries,
            holdings: holdings.filter { $0.ownerID == guestID },
            coinBalance: coinBalance,
            prices: currentPrices,
            transactionCount: userTransactionCount,
            service: service
        )
        viewModel.startTimer(
            entries: entries,
            holdings: holdings.filter { $0.ownerID == guestID },
            coinBalance: coinBalance,
            prices: currentPrices,
            transactionCount: userTransactionCount,
            service: service
        )
    }

    /// Bridges MarketDataService actor prices ([String: MarketPrice]) to [String: Double].
    /// Polls every 5 seconds to keep rankings fresh without hammering the actor.
    private func startPriceBridge() {
        Task { @MainActor in
            while !Task.isCancelled {
                let marketPrices = await marketDataService.prices
                currentPrices = marketPrices.mapValues { $0.currentPrice }
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }
}
