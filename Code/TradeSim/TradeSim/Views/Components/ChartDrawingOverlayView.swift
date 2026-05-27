import SwiftUI

// MARK: - DrawingTool

enum DrawingTool: String, CaseIterable, Identifiable {
    case trendline = "Trendline"
    case horizontalLine = "S/R Line"
    case fibonacci = "Fibonacci"
    var id: String { rawValue }
}

// MARK: - DrawingAnnotation

/// Session-transient drawing annotation (NOT a SwiftData @Model — stored in @State only).
/// All points are normalized (0...1) relative to the overlay size for resolution independence.
struct DrawingAnnotation: Identifiable {
    let id = UUID()
    var tool: DrawingTool
    /// Normalized start point (x / width, y / height)
    var startPoint: CGPoint
    /// Normalized end point — same as startPoint for horizontal lines
    var endPoint: CGPoint

    /// Fibonacci retracement level ratios (7 levels from 0% to 100%)
    static let fibRatios: [Double] = [0.0, 0.236, 0.382, 0.5, 0.618, 0.786, 1.0]
}

// MARK: - ChartDrawingOverlayView

/// Transparent Canvas overlay that sits on top of CandlestickChartView when drawing mode is active.
/// Accepts bindings from ChartViewModel and renders completed + in-progress annotations.
struct ChartDrawingOverlayView: View {

    @Binding var annotations: [DrawingAnnotation]
    var activeTool: DrawingTool
    var onClear: () -> Void

    // In-progress drag state
    @State private var dragStart: CGPoint? = nil
    @State private var dragCurrent: CGPoint? = nil

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size

            ZStack(alignment: .topLeading) {

                // MARK: Canvas — renders committed annotations + in-progress annotation
                Canvas { ctx, canvasSize in

                    // Render committed annotations
                    for annotation in annotations {
                        render(annotation: annotation, in: canvasSize, context: &ctx, opacity: 1.0)
                    }

                    // Render in-progress annotation while drag is ongoing
                    if let start = dragStart, let current = dragCurrent {
                        let normStart = normalize(start, in: canvasSize)
                        let normCurrent = normalize(current, in: canvasSize)
                        let inProgress = DrawingAnnotation(
                            tool: activeTool,
                            startPoint: normStart,
                            endPoint: normCurrent
                        )
                        render(annotation: inProgress, in: canvasSize, context: &ctx, opacity: 0.5)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // MARK: Clear button — bottom-right corner, only shown when there are annotations
                if !annotations.isEmpty {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button(action: onClear) {
                                Text("Clear")
                                    .font(.caption2)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.red.opacity(0.7))
                                    .clipShape(Capsule())
                            }
                            .padding(8)
                        }
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        if dragStart == nil {
                            dragStart = value.startLocation
                        }
                        if activeTool == .horizontalLine {
                            // Snap end to same Y, full width
                            dragCurrent = CGPoint(x: value.location.x, y: value.startLocation.y)
                        } else {
                            dragCurrent = value.location
                        }
                    }
                    .onEnded { value in
                        guard let start = dragStart else { return }
                        let endLocation: CGPoint
                        if activeTool == .horizontalLine {
                            endLocation = CGPoint(x: value.location.x, y: start.y)
                        } else {
                            endLocation = value.location
                        }
                        let normStart = normalize(start, in: size)
                        let normEnd = normalize(endLocation, in: size)
                        let annotation = DrawingAnnotation(
                            tool: activeTool,
                            startPoint: normStart,
                            endPoint: normEnd
                        )
                        annotations.append(annotation)
                        dragStart = nil
                        dragCurrent = nil
                    }
            )
        }
    }

    // MARK: - Rendering Helpers

    private func render(annotation: DrawingAnnotation,
                        in size: CGSize,
                        context: inout GraphicsContext,
                        opacity: Double) {
        switch annotation.tool {
        case .trendline:
            renderTrendline(annotation: annotation, in: size, context: &context, opacity: opacity)
        case .horizontalLine:
            renderHorizontalLine(annotation: annotation, in: size, context: &context, opacity: opacity)
        case .fibonacci:
            renderFibonacci(annotation: annotation, in: size, context: &context, opacity: opacity)
        }
    }

    private func renderTrendline(annotation: DrawingAnnotation,
                                  in size: CGSize,
                                  context: inout GraphicsContext,
                                  opacity: Double) {
        var path = Path()
        path.move(to: denorm(annotation.startPoint, size: size))
        path.addLine(to: denorm(annotation.endPoint, size: size))
        context.stroke(
            path,
            with: .color(.yellow.opacity(opacity)),
            lineWidth: 1.5
        )
    }

    private func renderHorizontalLine(annotation: DrawingAnnotation,
                                       in size: CGSize,
                                       context: inout GraphicsContext,
                                       opacity: Double) {
        let y = annotation.startPoint.y * size.height
        var path = Path()
        path.move(to: CGPoint(x: 0, y: y))
        path.addLine(to: CGPoint(x: size.width, y: y))
        context.stroke(
            path,
            with: .color(.cyan.opacity(opacity)),
            lineWidth: 1.5
        )
    }

    private func renderFibonacci(annotation: DrawingAnnotation,
                                  in size: CGSize,
                                  context: inout GraphicsContext,
                                  opacity: Double) {
        let startY = annotation.startPoint.y * size.height
        let endY = annotation.endPoint.y * size.height
        let rangeY = endY - startY

        for ratio in DrawingAnnotation.fibRatios {
            let y = startY + rangeY * ratio
            var path = Path()
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(
                path,
                with: .color(.orange.opacity(0.7 * opacity)),
                lineWidth: 1.5
            )

            // Label for each level
            let label = Text(String(format: "%.3f", ratio))
                .font(.system(size: 9))
                .foregroundStyle(Color.orange.opacity(0.9 * opacity))
            let resolved = context.resolve(label)
            context.draw(resolved, at: CGPoint(x: size.width - 30, y: y - 8))
        }
    }

    // MARK: - Coordinate Helpers

    private func normalize(_ point: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: point.x / size.width, y: point.y / size.height)
    }

    private func denorm(_ point: CGPoint, size: CGSize) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }
}
