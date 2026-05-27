import SwiftUI
import SwiftData

struct PriceAlertFormView: View {
    let asset: AssetItem
    let currentPrice: Double

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(NotificationService.self) private var notificationService

    @State private var direction: PriceAlert.Direction = .above
    @State private var targetPriceText: String = ""
    @State private var errorMessage: String? = nil

    private let ownerID = GuestUserService.getOrCreateGuestID()

    var body: some View {
        NavigationStack {
            Form {
                Section("Alert When Price Is") {
                    Picker("Direction", selection: $direction) {
                        Text("Above").tag(PriceAlert.Direction.above)
                        Text("Below").tag(PriceAlert.Direction.below)
                    }
                    .pickerStyle(.segmented)
                    TextField("Target Price", text: $targetPriceText)
                        .keyboardType(.decimalPad)
                    LabeledContent("Current Price") {
                        Text(String(format: "%.2f", currentPrice))
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    Text("Alerts fire when the app is open or in the background. Notification permission required.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let error = errorMessage {
                    Section { Text(error).foregroundStyle(.red).font(.caption) }
                }
            }
            .navigationTitle("Set Price Alert")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Set Alert") { saveAlert() } }
            }
        }
    }

    private func saveAlert() {
        guard let targetPrice = Double(targetPriceText), targetPrice > 0 else {
            errorMessage = "Enter a valid target price."
            return
        }
        Task {
            await notificationService.requestAuthorization()
        }
        let alert = PriceAlert(
            assetSymbol: asset.symbol,
            direction: direction.rawValue,
            targetPrice: targetPrice,
            ownerID: ownerID
        )
        context.insert(alert)
        try? context.save()
        dismiss()
    }
}
