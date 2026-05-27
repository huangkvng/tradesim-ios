import SwiftUI
import SwiftData

/// Browse all 18 tradeable assets grouped by asset class with live price and 24h change.
///
/// Architecture notes:
/// - MarketDataService is passed as a let parameter (single shared instance owned by TradeSimApp).
/// - Live prices are bridged from the actor via a @State prices dict, updated by 1-second polling
///   (same pattern as PortfolioViewModel.startObservingPrices).
/// - Search filters on symbol + name (case-insensitive).
/// - NavigationLink(value: asset) with .navigationDestination(for: AssetItem.self) pushes
///   AssetDetailView — NavigationStack must be in the parent or wrapping this view.
struct AssetListView: View {

    // MARK: - Parameters

    let marketDataService: MarketDataService

    // MARK: - State

    @State private var searchText = ""
    @State private var prices: [String: MarketPrice] = [:]
    @State private var isUsingCachedData: Bool = false
    @State private var cacheTimestamp: Date? = nil

    // MARK: - Guest Identity

    private let guestID: String = GuestUserService.getOrCreateGuestID()

    // MARK: - Filtered Assets

    private var filteredAssets: [AssetItem] {
        guard !searchText.isEmpty else { return AssetCatalog.all }
        let query = searchText.lowercased()
        return AssetCatalog.all.filter {
            $0.symbol.lowercased().contains(query) || $0.name.lowercased().contains(query)
        }
    }

    private func assets(for type: AssetType) -> [AssetItem] {
        filteredAssets.filter { $0.assetType == type }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // CMP-03: Cached data indicator — visible when MarketDataService falls back to stale prices
                if isUsingCachedData {
                    PriceStatusBadge(isUsingCached: true, timestamp: cacheTimestamp)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal)
                        .padding(.vertical, 4)
                }

                Group {
                    if filteredAssets.isEmpty {
                        ContentUnavailableView(
                            "No Prices Available",
                            systemImage: "chart.line.downtrend.xyaxis",
                            description: Text("Market prices are loading. Check your connection if this persists.")
                        )
                    } else {
                        List {
                            ForEach(AssetType.allCases, id: \.self) { assetType in
                                let sectionAssets = assets(for: assetType)
                                if !sectionAssets.isEmpty {
                                    Section(assetType.displayName) {
                                        ForEach(sectionAssets) { asset in
                                            NavigationLink(value: asset) {
                                                assetRow(asset)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search assets")
                .navigationDestination(for: AssetItem.self) { asset in
                    AssetDetailView(asset: asset, marketDataService: marketDataService)
                }
            } // end VStack
            .navigationTitle("Markets")
        }
        .task {
            await startObservingPrices()
        }
    }

    // MARK: - Asset Row

    @ViewBuilder
    private func assetRow(_ asset: AssetItem) -> some View {
        let marketPrice = prices[asset.symbol]
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(asset.symbol)
                    .font(.headline)
                Text(asset.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if let price = marketPrice {
                    Text("\(price.currentPrice, specifier: "%.2f")")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    let change = price.dayChangePercent
                    Text("\(change >= 0 ? "+" : "")\(change, specifier: "%.2f")%")
                        .font(.caption)
                        .foregroundStyle(change >= 0 ? .green : .red)
                } else {
                    Text("--")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Price Observation

    /// 1-second polling loop bridging MarketDataService actor state to @State.
    /// Same pattern as PortfolioViewModel.startObservingPrices().
    /// Also bridges isUsingCachedData and cacheTimestamp for CMP-03 badge.
    private func startObservingPrices() async {
        while !Task.isCancelled {
            prices = await marketDataService.prices
            isUsingCachedData = await marketDataService.isUsingCachedData
            cacheTimestamp = await marketDataService.cacheTimestamp
            try? await Task.sleep(for: .seconds(1))
        }
    }
}

#Preview {
    AssetListView(marketDataService: MarketDataService())
}
