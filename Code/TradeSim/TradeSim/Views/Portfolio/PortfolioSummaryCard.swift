import SwiftUI

/// Always-visible summary card at the top of PortfolioView.
/// Displays total portfolio value (cash + assets) as the primary metric, plus
/// cash balance, invested amount, and net P&L with color-only indicators.
/// Visible even when there are 0 holdings — shows cash + $0 for asset metrics.
struct PortfolioSummaryCard: View {

    let viewModel: PortfolioViewModel
    let coinBalance: Double

    // MARK: - Computed Properties

    private var totalPortfolioValue: Double {
        coinBalance + viewModel.totalAssetsValue
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Primary metric — total portfolio value
            VStack(alignment: .leading, spacing: 2) {
                Text("Total Portfolio")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(Int(totalPortfolioValue)) coins")
                    .font(.title2)
                    .fontWeight(.bold)
            }

            Divider()

            // Secondary row 1 — cash balance
            HStack {
                Text("Cash")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(coinBalance)) coins")
                    .font(.caption)
                    .fontWeight(.medium)
            }

            // Secondary row 2 — invested amount (cost basis)
            HStack {
                Text("Invested")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(viewModel.totalInvested)) coins")
                    .font(.caption)
                    .fontWeight(.medium)
            }

            // Secondary row 3 — net P&L with color only (no arrows, no badge pills)
            HStack {
                Text("Net P&L")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%+.2f coins (%+.1f%%)", viewModel.netPnL, viewModel.portfolioReturnPercent))
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(viewModel.netPnL >= 0 ? .green : .red)
            }
        }
        .padding(16)
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
        .padding(.top, 8)
    }
}
