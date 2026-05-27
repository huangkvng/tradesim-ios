import SwiftUI

/// Displays top-3 players in classic podium order: 2nd (left), 1st (center, tallest), 3rd (right).
struct LeaderboardPodiumView: View {
    let top3: [LeaderboardEntry]  // must be sorted descending — index 0 = rank 1

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            if top3.count >= 2 { podiumSlot(entry: top3[1], rank: 2, height: 70) }
            if top3.count >= 1 { podiumSlot(entry: top3[0], rank: 1, height: 90) }
            if top3.count >= 3 { podiumSlot(entry: top3[2], rank: 3, height: 55) }
        }
        .padding(.vertical, 12)
    }

    private func podiumSlot(entry: LeaderboardEntry, rank: Int, height: CGFloat) -> some View {
        VStack(spacing: 4) {
            Text(rank == 1 ? "🥇" : rank == 2 ? "🥈" : "🥉")
                .font(.title2)
            Text(entry.playerName)
                .font(.caption.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(entry.portfolioValue, format: .number.precision(.fractionLength(0)))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
            Rectangle()
                .fill(podiumColor(rank: rank))
                .frame(height: height)
                .cornerRadius(6, corners: [.topLeft, .topRight])
        }
        .frame(maxWidth: .infinity)
    }

    private func podiumColor(rank: Int) -> Color {
        switch rank {
        case 1: return Color.yellow.opacity(0.8)
        case 2: return Color.gray.opacity(0.6)
        case 3: return Color.brown.opacity(0.6)
        default: return Color.gray.opacity(0.3)
        }
    }
}

// MARK: - Corner radius helper

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat
    var corners: UIRectCorner

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
