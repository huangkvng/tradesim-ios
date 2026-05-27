import SwiftUI
import SwiftData

/// Displays the all-time Hall of Fame: top-10 players captured at each monthly reset.
/// @Query fetches all HallOfFameEntry records; they are grouped by month for display.
struct HallOfFameView: View {
    @Query(sort: \HallOfFameEntry.capturedAt, order: .reverse) private var entries: [HallOfFameEntry]

    // Group entries by month string, sorted most-recent first
    private var groupedByMonth: [(String, [HallOfFameEntry])] {
        let grouped = Dictionary(grouping: entries) { $0.month }
        return grouped.sorted { $0.key > $1.key }
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    ContentUnavailableView(
                        "No Hall of Fame Yet",
                        systemImage: "star.circle",
                        description: Text("The Hall of Fame fills at the end of each month.")
                    )
                } else {
                    List {
                        ForEach(groupedByMonth, id: \.0) { month, monthEntries in
                            Section(header: Text(month).font(.headline)) {
                                ForEach(monthEntries.sorted { $0.rank < $1.rank }) { entry in
                                    HStack {
                                        Text("#\(entry.rank)")
                                            .font(.headline)
                                            .frame(width: 36, alignment: .leading)
                                        Text(entry.playerName)
                                        Spacer()
                                        (
                                            Text(entry.portfolioValue, format: .number.precision(.fractionLength(0)))
                                                .font(.subheadline.monospacedDigit())
                                            + Text(" ¢")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Hall of Fame")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
