import SwiftUI

/// Single row in the leaderboard list.
/// Shows rank number, player name, division badge, and formatted portfolio value.
struct LeaderboardRowView: View {
    let entry: LeaderboardEntry
    let rank: Int

    var body: some View {
        HStack(spacing: 12) {
            // Rank number — bold for top 3
            Text("#\(rank)")
                .font(rank <= 3 ? .headline : .subheadline)
                .foregroundStyle(rank <= 3 ? Color.primary : Color.secondary)
                .frame(width: 40, alignment: .leading)

            // Medal for top 3
            if rank == 1 {
                Text("🥇")
            } else if rank == 2 {
                Text("🥈")
            } else if rank == 3 {
                Text("🥉")
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.playerName)
                    .font(.body)
                    .fontWeight(entry.isRealUser ? .semibold : .regular)
                Text(entry.division.rawValue)
                    .font(.caption)
                    .foregroundStyle(divisionColor(entry.division))
            }

            Spacer()

            (
                Text(entry.portfolioValue, format: .number.precision(.fractionLength(0)))
                    .font(.subheadline.monospacedDigit())
                + Text(" ¢")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            )
        }
        .padding(.vertical, 4)
    }

    private func divisionColor(_ div: Division) -> Color {
        switch div {
        case .rookie: return .blue
        case .pro:    return .orange
        case .expert: return .purple
        }
    }
}
