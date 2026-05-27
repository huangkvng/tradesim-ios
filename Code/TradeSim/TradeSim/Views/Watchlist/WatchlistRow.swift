import SwiftUI

/// Minimal watchlist row — shows symbol, asset type, current price, and 24h change %.
/// Color is used on 24h change only; no badge pills or arrows (user decision: minimal rows).
struct WatchlistRow: View {

    // MARK: - Properties

    let item: WatchlistItem
    let price: MarketPrice?

    // MARK: - Body

    var body: some View {
        HStack {
            // Left: symbol + asset type
            VStack(alignment: .leading, spacing: 2) {
                Text(item.assetSymbol)
                    .font(.headline)
                Text(item.assetType)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Right: current price + 24h change
            VStack(alignment: .trailing, spacing: 2) {
                if let price {
                    Text(String(format: "%.2f", price.currentPrice))
                        .font(.body)
                } else {
                    Text("——")
                        .foregroundStyle(.secondary)
                        .font(.body)
                }

                if let price {
                    let ch = price.dayChangePercent
                    Text(String(format: "%+.2f%%", ch))
                        .font(.caption)
                        .foregroundStyle(ch >= 0 ? .green : .red)
                } else {
                    Text("——")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
