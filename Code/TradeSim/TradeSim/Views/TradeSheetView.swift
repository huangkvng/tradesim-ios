import SwiftUI
import SwiftData

/// Three-step trade sheet: quantity input → order preview → confirmation receipt.
///
/// Step flow:
///   quantityInput  — user enters quantity; live price polled every 5s
///   orderPreview   — summary with live price badge; user confirms
///   confirmation   — immutable receipt with locked execution price
///
/// Price lock invariant:
///   The displayed price in orderPreview updates every 5s (previewPrice).
///   The execution price in the receipt is captured at the Confirm tap via a
///   fresh actor read in TradeSheetViewModel.confirmTrade() — never reused from preview.
struct TradeSheetView: View {

    // MARK: - Parameters

    let asset: AssetItem
    let side: TradeSide
    let marketDataService: MarketDataService

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - Query

    @Query private var users: [User]

    // MARK: - ViewModel

    @State private var viewModel = TradeSheetViewModel()

    // MARK: - TradingService

    @State private var tradingService: TradingService? = nil

    // MARK: - Init

    init(asset: AssetItem, side: TradeSide, marketDataService: MarketDataService) {
        self.asset = asset
        self.side = side
        self.marketDataService = marketDataService
    }

    // MARK: - Computed

    private var currentUser: User? { users.first }

    private var sideLabel: String { side == .buy ? "Buy" : "Sell" }
    private var sideColor: Color { side == .buy ? .green : .red }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.step {
                case .quantityInput:
                    quantityInputView
                case .orderPreview:
                    orderPreviewView
                case .confirmation:
                    confirmationView
                }
            }
            .navigationTitle("\(sideLabel) \(asset.symbol)")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .onDisappear {
            viewModel.stopPolling()
        }
        .onAppear {
            tradingService = TradingService(context: modelContext)
        }
        .task {
            // Start polling immediately so price is available on quantityInput step
            await viewModel.startPreviewPolling(asset: asset, marketDataService: marketDataService)
        }
    }

    // MARK: - Quantity Input Step

    private var quantityInputView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Asset header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(asset.name)
                            .font(.headline)
                        Text(asset.symbol)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Current Price")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(viewModel.previewPrice, specifier: "%.4f") coins")
                            .font(.subheadline)
                            .bold()
                    }
                }
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                // Quantity input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quantity")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TextField("0.0", text: $viewModel.quantityText)
                        .keyboardType(.decimalPad)
                        .font(.title2)
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                }

                // Cost / proceeds summary
                if viewModel.quantity > 0 {
                    HStack {
                        Text("Total \(side == .buy ? "cost" : "proceeds")")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(viewModel.totalCost, specifier: "%.2f") coins")
                            .bold()
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                }

                // Balance info
                if let user = currentUser {
                    HStack {
                        Text("Your balance")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(user.coinBalance, specifier: "%.2f") coins")
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))

                    // Insufficient funds warning
                    if side == .buy && viewModel.hasInsufficientFunds(for: user) {
                        Label("Insufficient funds", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.subheadline)
                    }
                }

                // Error message
                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .padding()
                        .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                }

                // Preview Order button
                if let user = currentUser {
                    Button("Preview Order") {
                        viewModel.step = .orderPreview
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(sideColor)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                    .disabled(!viewModel.canProceedFromQuantity(side: side, user: user))
                }
            }
            .padding()
        }
    }

    // MARK: - Order Preview Step

    private var orderPreviewView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Live price update badge
                HStack {
                    Spacer()
                    Label("Updating every 5s", systemImage: "arrow.clockwise")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Order summary card
                VStack(spacing: 0) {
                    orderRow(label: "Order Type", value: sideLabel)
                    Divider()
                    orderRow(label: "Asset", value: asset.name)
                    Divider()
                    orderRow(label: "Symbol", value: asset.symbol)
                    Divider()
                    orderRow(label: "Quantity", value: String(format: "%.4f", viewModel.quantity))
                    Divider()
                    orderRow(label: "Live Price", value: String(format: "%.4f coins", viewModel.previewPrice))
                    Divider()
                    orderRow(
                        label: side == .buy ? "Total Cost" : "Total Proceeds",
                        value: String(format: "%.2f coins", viewModel.totalCost)
                    )
                    Divider()
                    orderRow(label: "Fees", value: "No fees")
                }
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                // Disclaimer
                Text("Final execution price will be locked at confirmation — may differ slightly from preview.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                // Error message
                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .padding()
                        .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                }

                // Action buttons
                HStack(spacing: 12) {
                    Button("Back") {
                        viewModel.step = .quantityInput
                    }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())

                    Button("Confirm \(sideLabel)") {
                        guard let user = currentUser, let service = tradingService else { return }
                        Task {
                            await viewModel.confirmTrade(
                                asset: asset,
                                side: side,
                                user: user,
                                tradingService: service,
                                marketDataService: marketDataService,
                                context: modelContext
                            )
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(sideColor)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                    .disabled(viewModel.isConfirming)
                }
            }
            .padding()
        }
    }

    // MARK: - Confirmation Step

    private var confirmationView: some View {
        Group {
            if let receipt = viewModel.receipt {
                ScrollView {
                    VStack(spacing: 20) {

                        // Success icon
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.system(size: 56))
                            .padding(.top)

                        Text("Trade Executed")
                            .font(.title2)
                            .bold()

                        // Receipt card
                        VStack(spacing: 0) {
                            orderRow(label: "Order Type", value: receipt.side == .buy ? "Buy" : "Sell")
                            Divider()
                            orderRow(label: "Asset", value: receipt.assetSymbol)
                            Divider()
                            orderRow(label: "Quantity", value: String(format: "%.4f", receipt.quantity))
                            Divider()
                            orderRow(label: "Execution Price", value: String(format: "%.4f coins", receipt.executionPrice))
                            Divider()
                            orderRow(
                                label: receipt.side == .buy ? "Total Cost" : "Total Proceeds",
                                value: String(format: "%.2f coins", receipt.totalCoins)
                            )
                            Divider()
                            orderRow(label: "New Balance", value: String(format: "%.2f coins", receipt.newCoinBalance))
                            Divider()
                            orderRow(label: "Fees", value: "No fees")
                            Divider()
                            orderRow(
                                label: "Time",
                                value: receipt.timestamp.formatted(date: .omitted, time: .shortened)
                            )
                        }
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                        Text("No fees")
                            .foregroundStyle(.secondary)
                            .font(.caption)

                        Button("Done") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                        .padding(.bottom)
                    }
                    .padding()
                }
            } else {
                ContentUnavailableView("No receipt available", systemImage: "exclamationmark.circle")
            }
        }
    }

    // MARK: - Helpers

    private func orderRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .bold()
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }
}

#Preview {
    let asset = AssetItem(symbol: "BTC", name: "Bitcoin", assetType: .crypto)
    TradeSheetView(asset: asset, side: .buy, marketDataService: MarketDataService())
}
