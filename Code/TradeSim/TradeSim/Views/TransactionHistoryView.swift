import SwiftUI
import SwiftData

/// Displays the complete trade history for the current guest user in reverse chronological order.
/// Each row shows trade type (BUY/SELL) with icon, asset symbol, quantity, price per unit,
/// execution date, and P&L impact for sell transactions.
///
/// Filter Picker at the top allows filtering by All / Buy / Sell.
///
/// @Query lives here (View struct), not in a ViewModel — correct SwiftData pattern.
struct TransactionHistoryView: View {

    // MARK: - Query (all transactions, sorted newest first)

    @Query(sort: \Transaction.executedAt, order: .reverse)
    private var allTransactions: [Transaction]

    // MARK: - Guest Identity

    private let guestID: String

    // MARK: - Filter State

    @State private var selectedFilter: TradeFilter = .all

    enum TradeFilter: String, CaseIterable {
        case all  = "All"
        case buy  = "Buy"
        case sell = "Sell"
    }

    // MARK: - Static Date Formatter (created once, not per-row — avoids List perf pitfall)

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, HH:mm"
        return formatter
    }()

    // MARK: - Init

    init(guestID: String) {
        self.guestID = guestID
    }

    // MARK: - Filtered Transactions

    /// All transactions belonging to this guest user, newest first.
    private var myTransactions: [Transaction] {
        allTransactions.filter { $0.ownerID == guestID }
    }

    /// Transactions after applying the type filter.
    private var filteredTransactions: [Transaction] {
        switch selectedFilter {
        case .all:
            return myTransactions
        case .buy:
            return myTransactions.filter { $0.type.lowercased() == "buy" }
        case .sell:
            return myTransactions.filter { $0.type.lowercased() == "sell" }
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if myTransactions.isEmpty {
                    emptyState
                } else {
                    transactionList
                }
            }
            .navigationTitle("History")
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView(
            "No Trades Yet",
            systemImage: "arrow.left.arrow.right.circle",
            description: Text("Your completed trades will appear here.")
        )
    }

    // MARK: - Transaction List

    private var transactionList: some View {
        VStack(spacing: 0) {
            // Filter Picker
            Picker("Filter", selection: $selectedFilter) {
                ForEach(TradeFilter.allCases, id: \.self) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)

            List {
                // Section header: trade count
                Section {
                    ForEach(filteredTransactions) { transaction in
                        TransactionRowView(
                            transaction: transaction,
                            dateFormatter: Self.dateFormatter
                        )
                    }
                } header: {
                    Text("\(filteredTransactions.count) trades")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.plain)
        }
    }
}

// MARK: - Transaction Row

/// Subview for a single transaction row — extracted to keep TransactionHistoryView clean.
private struct TransactionRowView: View {

    let transaction: Transaction
    let dateFormatter: DateFormatter

    private var isBuy: Bool { transaction.type.lowercased() == "buy" }
    private var typeIcon: String {
        isBuy ? "arrow.up.circle.fill" : "arrow.down.circle.fill"
    }
    private var typeColor: Color { isBuy ? .green : .red }

    var body: some View {
        HStack(alignment: .center) {
            // Leading: icon + symbol + date
            VStack(alignment: .leading, spacing: 4) {
                Label(transaction.type.capitalized, systemImage: typeIcon)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(typeColor)
                Text(transaction.assetSymbol)
                    .font(.headline)
                Text(transaction.executedAt, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Trailing: quantity, price, P&L
            VStack(alignment: .trailing, spacing: 4) {
                Text("Qty: \(transaction.quantity, specifier: "%.4f")")
                    .font(.subheadline)
                Text("@ \(transaction.pricePerUnit, specifier: "%.4f") coins")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !isBuy {
                    // Sell: always show P&L (realized gain/loss)
                    if transaction.pnl != 0 {
                        let pnl = transaction.pnl
                        Text(pnl >= 0
                             ? "+\(pnl, specifier: "%.2f")"
                             : "\(pnl, specifier: "%.2f")")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(pnl >= 0 ? .green : .red)
                    } else {
                        Text("\(transaction.pnl, specifier: "%.2f")")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    // Buy: no realized P&L — show dash
                    Text("—")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
