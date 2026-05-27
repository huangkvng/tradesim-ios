import SwiftUI

/// Card view displaying a user's position in a specific asset.
/// Shows quantity, average entry price, current market value, and unrealised P&L.
/// Rendered green for profit positions and red for loss positions.
///
/// Only displayed in AssetDetailView when the user owns this asset.
struct HoldingCardView: View {

    // MARK: - Parameters

    let holding: Holding
    let currentPrice: Double

    // MARK: - Computed Properties

    private var unrealizedPnL: Double {
        (currentPrice - holding.purchasePrice) * holding.quantity
    }

    private var currentValue: Double {
        holding.quantity * currentPrice
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your Position")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(holding.quantity, specifier: "%.4f") \(holding.assetSymbol)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("Avg entry: \(holding.purchasePrice, specifier: "%.2f")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("Value: \(currentValue, specifier: "%.2f") coins")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(unrealizedPnL >= 0
                         ? "+\(unrealizedPnL, specifier: "%.2f")"
                         : "\(unrealizedPnL, specifier: "%.2f")")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(unrealizedPnL >= 0 ? .green : .red)
                }
            }
            .padding()
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
    }
}

#Preview {
    let holding = Holding(
        assetSymbol: "BTC",
        assetType: .crypto,
        quantity: 0.05,
        purchasePrice: 40000.0,
        ownerID: "guest-preview"
    )
    HoldingCardView(holding: holding, currentPrice: 45000.0)
        .padding()
}
