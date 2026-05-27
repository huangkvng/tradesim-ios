import SwiftUI

/// Profile card shown below the leaderboard list.
/// Displays rank, division tier, total trades, portfolio value, best/worst asset.
struct UserProfileCardView: View {
    let rank: Int
    let entry: LeaderboardEntry
    let bestAsset: String
    let worstAsset: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your Rank")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("#\(rank)")
                        .font(.title2.bold())
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Division")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(entry.division.rawValue)
                        .font(.headline)
                        .foregroundStyle(divisionColor(entry.division))
                }
            }

            Divider()

            HStack(spacing: 20) {
                statCell(label: "Portfolio", value: String(format: "%.0f ¢", entry.portfolioValue))
                statCell(label: "Trades", value: "\(entry.tradeCount)")
                statCell(label: "Best Asset", value: bestAsset)
                statCell(label: "Worst Asset", value: worstAsset)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal)
    }

    private func statCell(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(value)
                .font(.caption.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func divisionColor(_ div: Division) -> Color {
        switch div {
        case .rookie: return .blue
        case .pro:    return .orange
        case .expert: return .purple
        }
    }
}
