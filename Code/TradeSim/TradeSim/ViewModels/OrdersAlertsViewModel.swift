import SwiftUI
import SwiftData

@MainActor
@Observable
class OrdersAlertsViewModel {
    var activeOrders: [PendingOrder] = []
    var executedOrders: [PendingOrder] = []
    var activeAlerts: [PriceAlert] = []
    var triggeredAlerts: [PriceAlert] = []

    func load(assetSymbol: String, context: ModelContext, ownerID: String) {
        let orderDescriptor = FetchDescriptor<PendingOrder>(
            predicate: #Predicate { $0.assetSymbol == assetSymbol && $0.ownerID == ownerID },
            sortBy: [SortDescriptor(\PendingOrder.createdAt, order: .reverse)]
        )
        let allOrders = (try? context.fetch(orderDescriptor)) ?? []
        activeOrders = allOrders.filter { $0.status == "pending" }
        executedOrders = allOrders.filter { $0.status == "executed" }

        let alertDescriptor = FetchDescriptor<PriceAlert>(
            predicate: #Predicate { $0.assetSymbol == assetSymbol && $0.ownerID == ownerID },
            sortBy: [SortDescriptor(\PriceAlert.createdAt, order: .reverse)]
        )
        let allAlerts = (try? context.fetch(alertDescriptor)) ?? []
        activeAlerts = allAlerts.filter { !$0.isTriggered }
        triggeredAlerts = allAlerts.filter { $0.isTriggered }
    }

    func cancelOrder(_ order: PendingOrder, context: ModelContext) {
        order.status = "cancelled"
        try? context.save()
        NotificationCenter.default.post(name: .ordersDidChange, object: nil)
    }

    func deleteAlert(_ alert: PriceAlert, context: ModelContext) {
        context.delete(alert)
        try? context.save()
    }
}
