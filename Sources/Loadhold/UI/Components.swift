import SwiftUI
import AppKit

// MARK: - Surfaces

struct Panel: ViewModifier {
    var radius: CGFloat = 18
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(palette.line, lineWidth: 0.8)
            )
    }
}

extension View {
    func panel(radius: CGFloat = 18) -> some View { modifier(Panel(radius: radius)) }
}

// MARK: - Icon chip

struct IconChip: View {
    var symbol: String
    var tint: Color
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

// MARK: - Sparkline

struct Sparkline: View {
    var values: [Double]
    var tint: Color
    var fill: Bool = true
    var lineWidth: CGFloat = 1.6

    var body: some View {
        Canvas { context, size in
            guard values.count > 1 else { return }
            let minValue = values.min() ?? 0
            let maxValue = values.max() ?? 1
            let span = max(0.0001, maxValue - minValue)
            let stepX = size.width / CGFloat(values.count - 1)

            func point(_ index: Int) -> CGPoint {
                let normalized = (values[index] - minValue) / span
                return CGPoint(x: CGFloat(index) * stepX, y: size.height - CGFloat(normalized) * (size.height - 4) - 2)
            }

            var path = Path()
            path.move(to: point(0))
            for index in 1..<values.count {
                let previous = point(index - 1)
                let current = point(index)
                let mid = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
                path.addQuadCurve(to: mid, control: previous)
                if index == values.count - 1 { path.addLine(to: current) }
            }

            if fill {
                var area = path
                area.addLine(to: CGPoint(x: size.width, y: size.height))
                area.addLine(to: CGPoint(x: 0, y: size.height))
                area.closeSubpath()
                context.fill(area, with: .linearGradient(
                    Gradient(colors: [tint.opacity(0.28), tint.opacity(0.02)]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height)
                ))
            }
            context.stroke(path, with: .color(tint), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
    }
}

struct BarSpark: View {
    var values: [Double]
    var tint: Color

    var body: some View {
        Canvas { context, size in
            guard !values.isEmpty else { return }
            let maxValue = max(0.0001, values.max() ?? 1)
            let gap: CGFloat = 2
            let barWidth = max(1, (size.width - gap * CGFloat(values.count - 1)) / CGFloat(values.count))
            for (index, value) in values.enumerated() {
                let height = max(2, CGFloat(value / maxValue) * size.height)
                let rect = CGRect(x: CGFloat(index) * (barWidth + gap), y: size.height - height, width: barWidth, height: height)
                context.fill(Path(roundedRect: rect, cornerRadius: barWidth * 0.4), with: .color(tint.opacity(0.85)))
            }
        }
    }
}

// MARK: - Meter

struct Meter: View {
    var fraction: Double
    var tint: Color
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.14))
                Capsule().fill(tint).frame(width: max(2, proxy.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Donut

struct DonutSegment: Identifiable {
    var label: String
    var value: Double
    var color: Color
    var id: String { label }
}

struct Donut: View {
    var segments: [DonutSegment]
    var lineWidth: CGFloat = 14
    var center: (String, String)

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.06), lineWidth: lineWidth)
            let total = max(0.0001, segments.map(\.value).reduce(0, +))
            ForEach(Array(segments.enumerated()), id: \.element.id) { index, segment in
                let start = segments.prefix(index).map(\.value).reduce(0, +) / total
                let end = start + segment.value / total
                Circle()
                    .trim(from: start, to: max(start, end - 0.004))
                    .stroke(segment.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 1) {
                Text(center.0).font(.system(size: 20, weight: .semibold, design: .rounded)).monospacedDigit()
                Text(center.1).font(.system(size: 9.5, weight: .medium)).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Small labels

struct MiniStat: View {
    var label: String
    var value: String
    var tint: Color?
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(label).font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
            Text(value).font(.system(size: 12, weight: .semibold)).monospacedDigit().foregroundStyle(tint ?? .primary).lineLimit(1)
        }
    }
}

struct Eyebrow: View {
    var index: String
    var title: String

    var body: some View {
        HStack(spacing: 6) {
            Text(index).monospacedDigit()
            Rectangle().frame(width: 14, height: 1)
            Text(title.uppercased()).tracking(0.8)
        }
        .font(.system(size: 10.5, weight: .semibold))
        .foregroundStyle(.secondary)
    }
}

// MARK: - App icon

enum AppIconCache {
    static let cache = NSCache<NSString, NSImage>()

    static func icon(for bundlePath: String?) -> NSImage? {
        guard let bundlePath else { return nil }
        if let cached = cache.object(forKey: bundlePath as NSString) { return cached }
        let image = NSWorkspace.shared.icon(forFile: bundlePath)
        image.size = NSSize(width: 32, height: 32)
        cache.setObject(image, forKey: bundlePath as NSString)
        return image
    }
}

struct AppGlyph: View {
    var name: String
    var bundlePath: String?
    var size: CGFloat = 20

    var body: some View {
        Group {
            if let image = AppIconCache.icon(for: bundlePath) {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .fill(Color.secondary.opacity(0.16))
                    .overlay(
                        Text(String(name.prefix(1)).uppercased())
                            .font(.system(size: size * 0.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                    )
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - App rows

struct AppUsageRow: View {
    var app: AppUsage
    var tint: Color
    var metric: String
    var fraction: Double
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 9) {
            AppGlyph(name: app.name, bundlePath: app.bundlePath, size: 20)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(app.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                    Text("\(app.processCount)").font(.system(size: 9.5, weight: .medium)).foregroundStyle(.tertiary)
                }
                Meter(fraction: fraction, tint: tint, height: 3.5)
            }
            Spacer(minLength: 6)
            Text(metric).font(.system(size: 11, weight: .semibold)).monospacedDigit().foregroundStyle(.secondary)
        }
    }
}

// MARK: - Process table

final class ProcessTableState: ObservableObject {
    @Published var sortByMemory = false
}

struct ProcessTable: View {
    var processes: [ProcessSample]
    var tint: Color
    var onSelect: (ProcessSample) -> Void
    @Environment(\.palette) private var palette
    @StateObject private var state = ProcessTableState()
    @Environment(\.renderMode) private var renderMode

    var sorted: [ProcessSample] {
        state.sortByMemory ? processes.sorted { $0.memory > $1.memory } : processes.sorted { $0.cpu > $1.cpu }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Process").frame(maxWidth: .infinity, alignment: .leading)
                Button { state.sortByMemory.toggle() } label: {
                    Text(state.sortByMemory ? "Memory" : "CPU").frame(width: 64, alignment: .trailing)
                }
                .buttonStyle(.plain)
                Text("Memory").frame(width: 74, alignment: .trailing)
                Text("PID").frame(width: 54, alignment: .trailing)
            }
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider().opacity(0.5)

            if renderMode {
                rows
            } else {
                ScrollView { rows }
            }
        }
    }

    private var rows: some View {
                LazyVStack(spacing: 0) {
                    ForEach(sorted.prefix(80)) { process in
                        Button { onSelect(process) } label: {
                            HStack(spacing: 8) {
                                AppGlyph(name: process.name, bundlePath: process.bundlePath, size: 18)
                                Text(process.name).font(.system(size: 11.5, weight: .medium)).lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(String(format: "%.1f%%", process.cpu))
                                    .font(.system(size: 11, weight: .semibold)).monospacedDigit()
                                    .foregroundStyle(process.cpu > 20 ? palette.red : .secondary)
                                    .frame(width: 64, alignment: .trailing)
                                Text(Fmt.memCompact(process.memory))
                                    .font(.system(size: 11)).monospacedDigit().foregroundStyle(.secondary)
                                    .frame(width: 74, alignment: .trailing)
                                Text(String(process.pid))
                                    .font(.system(size: 10.5)).monospacedDigit().foregroundStyle(.tertiary)
                                    .frame(width: 54, alignment: .trailing)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if process.id != sorted.prefix(80).last?.id { Divider().opacity(0.35).padding(.leading, 38) }
                    }
                }
    }
}
