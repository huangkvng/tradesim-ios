import SwiftUI

// MARK: - OddsTableView

/// Static odds disclosure table for App Store compliance (ADS-03).
///
/// App Store requirement: apps that award random prizes must disclose exact odds
/// in-app, not just in external documentation.
///
/// This view is accessible from EarnCoinsView via the toolbar info button.
struct OddsTableView: View {

    // MARK: - Static Data

    private struct OddsRow: Identifiable {
        let id = UUID()
        let prize: String
        let probability: String
    }

    private let rows: [OddsRow] = [
        OddsRow(prize: "100 Coins",   probability: "40%"),
        OddsRow(prize: "250 Coins",   probability: "35%"),
        OddsRow(prize: "500 Coins",   probability: "20%"),
        OddsRow(prize: "1,000 Coins", probability: "4%"),
        OddsRow(prize: "5,000 Coins", probability: "1%")
    ]

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                // Header section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("TradeSim Spin Wheel — Exact Odds")
                            .font(.headline)
                            .padding(.bottom, 4)

                        Text("Each spin uses a certified random number generator. The winning tier is determined before the animation begins.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                // Odds table
                Section(header: oddsTableHeader) {
                    ForEach(rows) { row in
                        HStack {
                            Text(row.prize)
                                .font(.body)
                            Spacer()
                            Text(row.probability)
                                .font(.body)
                                .fontWeight(.semibold)
                                .foregroundStyle(.primary)
                        }
                    }
                }

                // Footer / disclaimer
                Section {
                    Text("Spins use a certified random number generator. Results are determined before animation begins. For entertainment only — no real money involved.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                }
            }
            .navigationTitle("Spin Odds")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Table Header

    @ViewBuilder
    private var oddsTableHeader: some View {
        HStack {
            Text("Prize")
                .font(.subheadline)
                .fontWeight(.semibold)
            Spacer()
            Text("Probability")
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
}

// MARK: - Preview

#Preview {
    OddsTableView()
}
