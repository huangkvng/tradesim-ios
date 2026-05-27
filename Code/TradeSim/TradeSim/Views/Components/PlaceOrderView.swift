import SwiftUI
import SwiftData

struct PlaceOrderView: View {
    let asset: AssetItem
    let currentPrice: Double

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var orderType: PendingOrder.OrderType = .limitBuy
    @State private var targetPriceText: String = ""
    @State private var quantityText: String = ""
    @State private var errorMessage: String? = nil

    private let ownerID = GuestUserService.getOrCreateGuestID()

    var body: some View {
        NavigationStack {
            Form {
                Section("Order Type") {
                    Picker("Type", selection: $orderType) {
                        Text("Limit Buy").tag(PendingOrder.OrderType.limitBuy)
                        Text("Limit Sell").tag(PendingOrder.OrderType.limitSell)
                        Text("Stop Loss").tag(PendingOrder.OrderType.stopLoss)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Details") {
                    LabeledContent("Current Price") {
                        Text(String(format: "%.2f", currentPrice))
                            .foregroundStyle(.secondary)
                    }
                    TextField(orderType == .stopLoss ? "Stop Price" : "Limit Price", text: $targetPriceText)
                        .keyboardType(.decimalPad)
                    TextField("Quantity", text: $quantityText)
                        .keyboardType(.decimalPad)
                }

                // Execution note
                Section {
                    Text(orderType == .stopLoss
                         ? "Executes at market price when price drops below stop level."
                         : "Executes at your limit price when market reaches target.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let error = errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red).font(.caption)
                    }
                }
            }
            .navigationTitle("Place Order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Place") { placeOrder() }
                }
            }
        }
    }

    private func placeOrder() {
        guard let targetPrice = Double(targetPriceText), targetPrice > 0,
              let quantity = Double(quantityText), quantity > 0 else {
            errorMessage = "Enter a valid price and quantity."
            return
        }
        let order = PendingOrder(
            assetSymbol: asset.symbol,
            assetType: asset.assetType,
            orderType: orderType.rawValue,
            quantity: quantity,
            targetPrice: targetPrice,
            ownerID: ownerID
        )
        context.insert(order)
        try? context.save()
        NotificationCenter.default.post(name: .ordersDidChange, object: nil)
        dismiss()
    }
}
