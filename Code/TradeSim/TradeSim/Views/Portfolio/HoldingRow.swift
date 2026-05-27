import SwiftUI

/// Compact holding row for the portfolio list.
/// Fits in a standard List row height (~52pt).
///
/// - When currentPrice is nil (prices still loading), shows —— placeholder instead of
///   a zero or a spinner. P&L also shows —— when price is unavailable.
/// - P&L uses color only (green/red) — no arrows, no badge pills.
struct HoldingRow: View {

    let holding: Holding
    let currentPrice: Double?
    let pnl: Double
    let pnlPercent: Double

    var body: some View {
        HStack {
            // Left side — symbol, asset type, quantity
            VStack(alignment: .leading, spacing: 2) {
                Text(holding.assetSymbol)
                    .font(.headline)
                Text(holding.assetType.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(holding.quantity, specifier: "%.4f")")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Right side — price, position value, P&L
            VStack(alignment: .trailing, spacing: 2) {
                // Current price or —— placeholder
                if let price = currentPrice {
                    Text(String(format: "%.2f", price))
                        .font(.subheadline)
                        .fontWeight(.medium)
                } else {
                    Text("——")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // Position value (quantity × current price) or ——
                if let price = currentPrice {
                    Text(String(format: "%.0f coins", holding.quantity * price))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("——")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // P&L — color only, no arrows, no badge pills; —— when price unavailable
                if currentPrice != nil {
                    Text(String(format: "%+.2f (%+.1f%%)", pnl, pnlPercent))
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(pnl >= 0 ? .green : .red)
                } else {
                    Text("——")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
