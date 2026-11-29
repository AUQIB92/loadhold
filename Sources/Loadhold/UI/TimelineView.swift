import SwiftUI

final class TimelineState: ObservableObject {
    @Published var range: HistoryRange = .hour
    @Published var position: Double = 1
}

struct TimelineDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @StateObject private var state = TimelineState()

    private var cutoff: Date { Date().addingTimeInterval(-state.range.seconds) }

    private var points: [HistoryPoint] {
        model.history(for: state.range)
    }

    private var selected: HistoryPoint? {
        guard !points.isEmpty else { return nil }
        let index = min(points.count - 1, max(0, Int(round(state.position * Double(points.count - 1)))))
        return points[index]
    }

    private var rangeEvents: [LoadholdEvent] {
        model.events.filter { $0.date >= cutoff }.sorted { $0.date > $1.date }
    }

    var body: some View {
        DetailScaffold(tab: .timeline, subtitle: "\(model.events.count) events · \(model.history.count) readings kept on this Mac") {
            HStack(alignment: .top, spacing: 12) {
                DetailCard(title: "Replay", symbol: "clock.arrow.circlepath", tint: palette.memory, trailing: "\(points.count) readings") {
                    HStack(spacing: 8) {
                        LoadholdSegmented(options: [(HistoryRange.hour, "1h"), (.day, "24h"), (.week, "7d"), (.month, "30d")], selection: $state.range)
                            .frame(width: 224)
                        Spacer()
                        Text(rangeLabel).font(.system(size: 9)).foregroundStyle(.tertiary)
                    }
                    TimelineChart(points: points, position: state.position, cpu: palette.cpu, memory: palette.memory, line: palette.line)
                        .frame(height: 148)
                    HStack(spacing: 10) {
                        Text(points.first?.t.formatted(date: .omitted, time: .shortened) ?? "—")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary).frame(width: 56, alignment: .leading)
                        LoadholdSlider(value: $state.position, tint: palette.memory)
                        Text("now").font(.system(size: 8.5)).foregroundStyle(.tertiary).frame(width: 30, alignment: .trailing)
                    }
                    Text(points.isEmpty ? "History begins the first time Loadhold runs. Keep it open and this fills in." : "Drag to replay. The marker shows the nearest stored reading; events on the right happened in this span.")
                        .font(.system(size: 9)).foregroundStyle(.tertiary)
                }

                DetailCard(title: "At this moment", symbol: "scope", tint: palette.cpu) {
                    if let selected {
                        Text(selected.t.formatted(date: .abbreviated, time: .shortened))
                            .font(.system(size: 11, weight: .semibold))
                        VStack(spacing: 6) {
                            HStack(spacing: 6) {
                                StatTile(label: "CPU", value: Fmt.percent(selected.cpu), tint: palette.cpu)
                                StatTile(label: "Memory", value: Fmt.percent(selected.memory), tint: palette.memory)
                            }
                            HStack(spacing: 6) {
                                StatTile(label: "GPU", value: Fmt.percent(selected.gpu), tint: palette.gpu)
                                StatTile(label: "Hottest", value: selected.temp > 0 ? "\(Int(selected.temp))°C" : "—", tint: palette.disk)
                            }
                        }
                        HStack(spacing: 6) {
                            Circle().fill(selected.cpu > 70 ? palette.red : palette.battery).frame(width: 5, height: 5)
                            Text(verb(for: selected)).font(.system(size: 9)).foregroundStyle(.secondary)
                        }
                        PillButton(title: "Jump to now", tint: palette.memory) {
                            withAnimation(.snappy) { state.position = 1 }
                        }
                    } else {
                        Text("No reading yet").font(.system(size: 12, weight: .medium))
                        Text("Loadhold stores one point every sample. The first appears after a second.")
                            .font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 250)
            }

            DetailCard(title: "What changed", symbol: "list.bullet.rectangle", tint: palette.memory, trailing: "\(rangeEvents.count)") {
                if rangeEvents.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "clock.badge.questionmark").font(.system(size: 20)).foregroundStyle(.tertiary)
                        Text("No events in this span").font(.system(size: 10, weight: .medium))
                        Text("Ports opening, agents starting, pressure changes and spikes land here.")
                            .font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 110)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(rangeEvents.prefix(8).enumerated()), id: \.element.id) { index, event in
                            HStack(spacing: 9) {
                                Image(systemName: event.symbol)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(color(for: event.tint))
                                    .frame(width: 22, height: 22)
                                    .background(color(for: event.tint).opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(event.title).font(.system(size: 10.5, weight: .medium))
                                    Text(event.detail).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer()
                                Text(event.date.formatted(date: .omitted, time: .shortened))
                                    .font(.system(size: 9)).monospacedDigit().foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 5)
                            if index < min(8, rangeEvents.count) - 1 { Divider().opacity(0.25) }
                        }
                    }
                }
            }
        }
        .onChange(of: state.range) { _, _ in
            withAnimation(.snappy) { state.position = 1 }
        }
    }

    private var rangeLabel: String {
        switch state.range {
        case .hour: "last hour"
        case .day: "last 24 hours"
        case .week: "last 7 days"
        case .month: "last 30 days · hourly rollups"
        }
    }

    private func verb(for point: HistoryPoint) -> String {
        if point.cpu > 70 { return "Heavy CPU load" }
        if point.memory > 88 { return "Memory pressure" }
        if point.temp > 85 { return "Running hot" }
        return "Normal range"
    }

    private func color(for tint: String) -> Color {
        switch tint {
        case "cpu": palette.cpu
        case "memory": palette.memory
        case "gpu": palette.gpu
        case "network": palette.network
        case "disk": palette.disk
        case "agents": palette.agents
        case "projects": palette.projects
        case "battery": palette.battery
        case "red": palette.red
        default: palette.ink2
        }
    }
}

struct TimelineChart: View {
    var points: [HistoryPoint]
    var position: Double
    var cpu: Color
    var memory: Color
    var line: Color

    var body: some View {
        Canvas { context, size in
            guard points.count > 1 else { return }
            let inset: CGFloat = 4
            let width = size.width - inset * 2
            let height = size.height - inset * 2

            for index in 0...3 {
                let y = inset + height * CGFloat(index) / 3
                var grid = Path()
                grid.move(to: CGPoint(x: inset, y: y))
                grid.addLine(to: CGPoint(x: size.width - inset, y: y))
                context.stroke(grid, with: .color(line.opacity(0.5)), lineWidth: 0.5)
            }

            func point(_ index: Int, _ value: Double) -> CGPoint {
                CGPoint(
                    x: inset + width * CGFloat(index) / CGFloat(points.count - 1),
                    y: inset + height - height * CGFloat(min(100, max(0, value)) / 100)
                )
            }

            func path(_ keyPath: KeyPath<HistoryPoint, Double>) -> Path {
                var path = Path()
                path.move(to: point(0, points[0][keyPath: keyPath]))
                for index in 1..<points.count {
                    path.addLine(to: point(index, points[index][keyPath: keyPath]))
                }
                return path
            }

            let memoryPath = path(\.memory)
            context.stroke(memoryPath, with: .color(memory.opacity(0.45)), style: StrokeStyle(lineWidth: 1, lineCap: .round))

            var cpuPath = path(\.cpu)
            cpuPath.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset))
            cpuPath.addLine(to: CGPoint(x: inset, y: size.height - inset))
            cpuPath.closeSubpath()
            context.fill(cpuPath, with: .linearGradient(
                Gradient(colors: [cpu.opacity(0.22), cpu.opacity(0.01)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            ))
            context.stroke(path(\.cpu), with: .color(cpu), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))

            let markerX = inset + width * CGFloat(min(1, max(0, position)))
            var marker = Path()
            marker.move(to: CGPoint(x: markerX, y: inset))
            marker.addLine(to: CGPoint(x: markerX, y: size.height - inset))
            context.stroke(marker, with: .color(cpu.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

            let index = min(points.count - 1, max(0, Int(round(position * Double(points.count - 1)))))
            let dot = point(index, points[index].cpu)
            context.fill(Path(ellipseIn: CGRect(x: dot.x - 3.5, y: dot.y - 3.5, width: 7, height: 7)), with: .color(cpu))
            context.fill(Path(ellipseIn: CGRect(x: dot.x - 1.5, y: dot.y - 1.5, width: 3, height: 3)), with: .color(.white))
        }
    }
}
