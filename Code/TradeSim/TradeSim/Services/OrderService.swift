import Foundation
import SwiftData

@MainActor
class OrderService {
    private let tradingService: TradingService
    private let notificationService: NotificationService

    init(tradingService: TradingService, notificationService: NotificationService) {
        self.tradingService = tradingService
        self.notificationService = notificationService
    }

    // Called from TradeSimApp after each price update.
    // ownerID: GuestUserService.getOrCreateGuestID()
    func checkOrders(prices: [String: MarketPrice], context: ModelContext, ownerID: String) {
        checkPendingOrders(prices: prices, context: context, ownerID: ownerID)
        checkPriceAlerts(prices: prices, context: context, ownerID: ownerID)
    }

    private func checkPendingOrders(prices: [String: MarketPrice], context: ModelContext, ownerID: String) {
        let descriptor = FetchDescriptor<PendingOrder>(
            predicate: #Predicate { $0.status == "pending" && $0.ownerID == ownerID }
        )
        guard let orders = try? context.fetch(descriptor) else { return }

        for order in orders {
            guard let marketPrice = prices[order.assetSymbol] else { continue }
            let live = marketPrice.currentPrice

            let shouldExecute: Bool
            switch order.orderType {
            case "limitBuy":  shouldExecute = live <= order.targetPrice
            case "limitSell": shouldExecute = live >= order.targetPrice
            case "stopLoss":  shouldExecute = live <= order.targetPrice
            default:          shouldExecute = false
            }

            guard shouldExecute else { continue }

            // Mutate status IMMEDIATELY before executing trade — prevents double-fire on next poll.
            order.status = "executed"
            order.executedAt = Date()
            // limitBuy/limitSell fill at targetPrice; stopLoss fills at live market price (realism).
            let fillPrice = order.orderType == "stopLoss" ? live : order.targetPrice
            order.executionPrice = fillPrice

            do {
                switch order.orderType {
                case "limitBuy":
                    try tradingService.buy(
                        symbol: order.assetSymbol,
                        assetType: order.assetType,
                        quantity: order.quantity,
                        price: fillPrice,
                        ownerID: ownerID
                    )
                case "limitSell", "stopLoss":
                    try tradingService.sell(
                        symbol: order.assetSymbol,
                        quantity: order.quantity,
                        price: fillPrice,
                        ownerID: ownerID
                    )
                default:
                    break
                }
                try? context.save()
                NotificationCenter.default.post(name: .ordersDidChange, object: nil)
            } catch {
                // Revert status if trade failed (e.g. insufficient holdings for sell)
                order.status = "pending"
                order.executedAt = nil
                order.executionPrice = nil
            }
        }
    }

    private func checkPriceAlerts(prices: [String: MarketPrice], context: ModelContext, ownerID: String) {
        let descriptor = FetchDescriptor<PriceAlert>(
            predicate: #Predicate { $0.isTriggered == false && $0.ownerID == ownerID }
        )
        guard let alerts = try? context.fetch(descriptor) else { return }

        for alert in alerts {
            guard let marketPrice = prices[alert.assetSymbol] else { continue }
            let live = marketPrice.currentPrice
            let triggered = alert.direction == "above" ? live >= alert.targetPrice
                                                       : live <= alert.targetPrice
            guard triggered else { continue }
            alert.isTriggered = true
            alert.triggeredAt = Date()
            try? context.save()
            notificationService.scheduleImmediate(for: alert)
        }
    }
}
