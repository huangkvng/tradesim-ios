import SwiftUI
import SwiftData

struct OrdersAlertsView: View {
    let asset: AssetItem

    @Environment(\.modelContext) private var context
    @State private var viewModel = OrdersAlertsViewModel()

    private let ownerID = GuestUserService.getOrCreateGuestID()

    var body: some View {
        NavigationStack {
            List {
                // Active (pending) orders
                if !viewModel.activeOrders.isEmpty {
                    Section("Active Orders") {
                        ForEach(viewModel.activeOrders) { order in
                            OrderRowView(order: order) {
                                viewModel.cancelOrder(order, context: context)
                                reload()
                            }
                        }
                    }
                }

                // Executed orders (read-only, recent 5)
                if !viewModel.executedOrders.isEmpty {
                    Section("Executed Orders") {
                        ForEach(viewModel.executedOrders.prefix(5)) { order in
                            ExecutedOrderRowView(order: order)
                        }
                    }
                }

                // Active price alerts
                if !viewModel.activeAlerts.isEmpty {
                    Section("Active Alerts") {
                        ForEach(viewModel.activeAlerts) { alert in
                            AlertRowView(alert: alert) {
                                viewModel.deleteAlert(alert, context: context)
                                reload()
                            }
                        }
                    }
                }

                // Triggered alerts (recent 5)
                if !viewModel.triggeredAlerts.isEmpty {
                    Section("Triggered Alerts") {
                        ForEach(viewModel.triggeredAlerts.prefix(5)) { alert in
                            Text("\(alert.assetSymbol) \(alert.direction) \(String(format: "%.2f", alert.targetPrice))")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                }

                if viewModel.activeOrders.isEmpty && viewModel.activeAlerts.isEmpty
                   && viewModel.executedOrders.isEmpty && viewModel.triggeredAlerts.isEmpty {
                    ContentUnavailableView("No Orders or Alerts",
                        systemImage: "bell.slash",
                        description: Text("Place a limit order or price alert to see it here."))
                }
            }
            .navigationTitle("Orders & Alerts")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { reload() }
        .onReceive(NotificationCenter.default.publisher(for: .ordersDidChange)) { _ in reload() }
    }

    private func reload() {
        viewModel.load(assetSymbol: asset.symbol, context: context, ownerID: ownerID)
    }
}

// MARK: - Sub-rows

private struct OrderRowView: View {
    let order: PendingOrder
    let onCancel: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(order.orderTypeEnum.rawValue.capitalized) \(order.assetSymbol)")
                    .font(.subheadline).bold()
                Text("Qty: \(String(format: "%.4g", order.quantity)) @ \(String(format: "%.2f", order.targetPrice))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Cancel", role: .destructive) { onCancel() }
                .font(.caption)
                .buttonStyle(.bordered)
                .tint(.red)
        }
        .padding(.vertical, 2)
    }
}

private struct ExecutedOrderRowView: View {
    let order: PendingOrder

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(order.orderTypeEnum.rawValue.capitalized) \(order.assetSymbol)")
                    .font(.subheadline)
                if let execPrice = order.executionPrice {
                    Text("Filled @ \(String(format: "%.2f", execPrice))")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text("Executed").font(.caption2).padding(4)
                .background(.green.opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
                .foregroundStyle(.green)
        }
    }
}

private struct AlertRowView: View {
    let alert: PriceAlert
    let onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(alert.assetSymbol) \(alert.direction == "above" ? "Above" : "Below") \(String(format: "%.2f", alert.targetPrice))")
                    .font(.subheadline).bold()
                Text("Set \(alert.createdAt.formatted(.dateTime.month().day().hour().minute()))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Delete", role: .destructive) { onDelete() }
                .font(.caption)
                .buttonStyle(.bordered)
                .tint(.red)
        }
    }
}
