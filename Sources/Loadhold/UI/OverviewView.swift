import SwiftUI

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode

    private let columns = Array(repeating: GridItem(.flexible(minimum: 190), spacing: 12), count: 4)

    var body: some View {
        if renderMode {
            content
        } else {
            ScrollView { content }
        }
    }

    private var content: some View {
            VStack(alignment: .leading, spacing: 10) {
                header
                loadholdCard
                LazyVGrid(columns: columns, spacing: 12) {
                    cpuCard
                    memoryCard
                    gpuCard
                    diskCard
                    networkCard
                    batteryCard
                    timelineCard
                    agentsCard
                }
                HStack(spacing: 12) {
                    memoryTypeCard
                    memoryAppsCard
                    diskAppsCard
                    securityCard
                }
                .frame(height: 188)
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 18)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Overview")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                Text("\(model.snapshot.hardware.chip) · \(model.snapshot.hardware.cores) cores · \(Fmt.memCompact(model.snapshot.hardware.memoryBytes)) · up \(Fmt.uptime(model.snapshot.hardware.uptime))")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            livePill
            Button { model.paletteOpen = true } label: {
                HStack(spacing: 5) {
                    Image(systemName: "command")
                    Text("K").font(.system(size: 10, weight: .semibold))
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(palette.raised, in: Capsule())
                .overlay(Capsule().strokeBorder(palette.line, lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Command palette (⌘K)")
        }
    }

    private var livePill: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(model.isSampling ? palette.network : palette.ink3)
                .frame(width: 6, height: 6)
            Text(model.isSampling ? "Live" : "Paused")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(palette.raised, in: Capsule())
        .overlay(Capsule().strokeBorder(palette.line, lineWidth: 0.8))
    }

    private var loadholdCard: some View {
        let report = model.health
        let color = scoreColor(report.score)
        return HStack(spacing: 12) {
            ZStack {
                Circle().stroke(color.opacity(0.14), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: CGFloat(report.score) / 100)
                    .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(report.score)")
                        .font(.vitalsNumber(19, palette: palette)).monospacedDigit()
                    Text("/100").font(.system(size: 6.5, weight: .medium)).foregroundStyle(.tertiary)
                }
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 2) {
                Text("LOADHOLD SCORE").font(.system(size: 7.5, weight: .semibold)).tracking(0.7).foregroundStyle(.tertiary)
                Text(report.verdict).font(.system(size: 11.5, weight: .semibold)).lineLimit(1)
                Text("\(report.findings.count) signal\(report.findings.count == 1 ? "" : "s") · \(model.events.count) events · updated \(model.snapshot.timestamp.formatted(date: .omitted, time: .shortened))")
                    .font(.system(size: 8.5)).foregroundStyle(.tertiary).lineLimit(1)
            }
            .frame(width: 300, alignment: .leading)

            Rectangle().fill(palette.line).frame(width: 0.7, height: 42)

            if AppSettings.shared.showAlertsInOverview {
                if report.topFindings.isEmpty {
                    HStack(spacing: 7) {
                        IconChip(symbol: "checkmark.seal.fill", tint: palette.battery, size: 22)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Nothing needs attention").font(.system(size: 10, weight: .semibold))
                            Text("Every signal is in its normal range.").font(.system(size: 8.5)).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ForEach(report.topFindings) { finding in
                        HStack(spacing: 7) {
                            IconChip(symbol: finding.symbol, tint: severityColor(finding.severity), size: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(finding.title).font(.system(size: 10, weight: .semibold)).lineLimit(1)
                                Text(finding.detail).font(.system(size: 8.5)).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            if case .open(let tab) = finding.action {
                                PillButton(title: "Open", tint: severityColor(finding.severity)) { model.open(tab) }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    if report.topFindings.count < 2, let busiest = model.snapshot.apps.max(by: { $0.cpu < $1.cpu }) {
                        HStack(spacing: 7) {
                            IconChip(symbol: "chart.bar", tint: palette.cpu, size: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Busiest: \(busiest.name)").font(.system(size: 10, weight: .semibold)).lineLimit(1)
                                Text("\(Fmt.percent(busiest.cpu, decimals: 1)) across \(busiest.processCount) processes").font(.system(size: 8.5)).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                Spacer(minLength: 0)
            }

            Button { model.askOpen = true } label: {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles").font(.system(size: 9, weight: .semibold))
                    Text("Ask").font(.system(size: 9.5, weight: .semibold))
                }
                .foregroundStyle(palette.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(palette.accent.opacity(0.12), in: Capsule())
                .overlay(Capsule().strokeBorder(palette.accent.opacity(0.18), lineWidth: 0.6))
            }
            .buttonStyle(.plain)
            .help("Ask Loadhold about this Mac")
        }
        .padding(11)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(palette.line, lineWidth: 0.8))
    }

    private func scoreColor(_ score: Int) -> Color {
        if score >= 85 { return palette.battery }
        if score >= 65 { return palette.disk }
        return palette.red
    }

    private func severityColor(_ severity: LoadholdFinding.Severity) -> Color {
        switch severity {
        case .critical: palette.red
        case .warning: palette.disk
        case .info: palette.accent
        case .good: palette.battery
        }
    }

    // MARK: - Cards

    private var cpuCard: some View {
        MetricCard(
            title: "CPU", symbol: "cpu", tint: palette.cpu, tab: .cpu,
            caption: "Now",
            value: String(format: "%.0f", model.snapshot.cpu.total), unit: "%",
            badge: nil,
            stats: [
                ("User", Fmt.percent(model.snapshot.cpu.user)),
                ("System", Fmt.percent(model.snapshot.cpu.system)),
                ("Average", Fmt.percent(model.snapshot.cpu.averageToday))
            ],
            footer: "\(String(format: "%.2f", model.snapshot.cpu.load1)) load · \(model.snapshot.cpu.perCore.count) cores",
            chart: .spark(values: model.history.suffix(60).map(\.cpu), tint: palette.cpu)
        )
    }

    private var memoryCard: some View {
        MetricCard(
            title: "Memory", symbol: "memorychip", tint: palette.memory, tab: .memory,
            caption: "In use of \(Fmt.memCompact(model.snapshot.memory.total))",
            value: Fmt.memParts(model.snapshot.memory.used).0,
            unit: Fmt.memParts(model.snapshot.memory.used).1,
            badge: model.snapshot.memory.pressure.rawValue,
            stats: [
                ("App", Fmt.memCompact(model.snapshot.memory.app)),
                ("Wired", Fmt.memCompact(model.snapshot.memory.wired)),
                ("Compressed", Fmt.memCompact(model.snapshot.memory.compressed))
            ],
            footer: "Swap \(Fmt.bytesShort(model.snapshot.memory.swapUsed))",
            chart: .spark(values: model.history.suffix(60).map(\.memory), tint: palette.memory)
        )
    }

    private var gpuCard: some View {
        MetricCard(
            title: "GPU", symbol: "cpu.fill", tint: palette.gpu, tab: .gpu,
            caption: model.snapshot.gpu.name,
            value: String(format: "%.0f", model.snapshot.gpu.utilization), unit: "%",
            badge: nil,
            stats: [
                ("Memory", Fmt.bytesShort(model.snapshot.gpu.memoryUsed)),
                ("Average", Fmt.percent(averageHistory(\.gpu))),
                ("Peak", Fmt.percent(peakHistory(\.gpu)))
            ],
            footer: "Renderer \(Fmt.percent(model.snapshot.gpu.rendererUtilization))",
            chart: .spark(values: model.history.suffix(60).map(\.gpu), tint: palette.gpu)
        )
    }

    private var diskCard: some View {
        MetricCard(
            title: "Disk", symbol: "internaldrive", tint: palette.disk, tab: .disk,
            caption: "Free of \(Fmt.bytesShort(model.snapshot.disk.total))",
            value: Fmt.bytesShort(model.snapshot.disk.free).replacingOccurrences(of: " GB", with: "").replacingOccurrences(of: " MB", with: ""),
            unit: model.snapshot.disk.free > 1_000_000_000 ? "GB" : "MB",
            badge: nil,
            stats: [
                ("Reading", Fmt.rate(model.snapshot.disk.readBps)),
                ("Writing", Fmt.rate(model.snapshot.disk.writeBps)),
                ("Written", Fmt.bytesShort(model.snapshot.disk.writtenSession))
            ],
            footer: "\(model.snapshot.disk.volumes.count) volume\(model.snapshot.disk.volumes.count == 1 ? "" : "s")",
            chart: .bars(values: model.history.suffix(34).map(\.diskWrite), tint: palette.disk)
        )
    }

    private var networkCard: some View {
        MetricCard(
            title: "Network", symbol: "network", tint: palette.network, tab: .network,
            caption: "Downloading",
            value: Fmt.rate(model.snapshot.network.downBps).split(separator: " ").first.map(String.init) ?? "0",
            unit: Fmt.rate(model.snapshot.network.downBps).split(separator: " ").last.map(String.init) ?? "B/s",
            badge: nil,
            stats: [
                ("Uploading", Fmt.rate(model.snapshot.network.upBps)),
                ("Today", Fmt.bytesShort(model.snapshot.network.sessionDown)),
                ("Interface", model.snapshot.network.interfaceName)
            ],
            footer: "\(model.snapshot.network.interfaceName) · \(model.snapshot.network.ssid ?? "SSID needs Location access")",
            chart: .bars(values: model.history.suffix(34).map(\.netDown), tint: palette.network)
        )
    }

    private var batteryCard: some View {
        MetricCard(
            title: "Battery", symbol: "battery.75percent", tint: palette.battery, tab: .battery,
            caption: model.snapshot.battery.isPresent ? (model.snapshot.battery.onAC ? "On Power Adapter" : "On Battery") : "Desktop Mac",
            value: model.snapshot.battery.isPresent ? String(format: "%.0f", model.snapshot.battery.percent) : "—",
            unit: model.snapshot.battery.isPresent ? "%" : "",
            badge: nil,
            stats: model.snapshot.battery.isPresent ? [
                ("Remaining", model.snapshot.battery.minutesRemaining.map { "\($0 / 60)h \($0 % 60)m" } ?? "—"),
                ("Power", String(format: "%.1f W", model.snapshot.battery.powerWatts)),
                ("Health", Fmt.percent(model.snapshot.battery.health))
            ] : [
                ("Cycles", "—"),
                ("Power", "AC"),
                ("Health", "—")
            ],
            footer: model.snapshot.battery.isPresent ? "\(model.snapshot.battery.cycles) cycles" : "No battery on this Mac",
            chart: model.snapshot.battery.isPresent ? .meter(fraction: model.snapshot.battery.percent / 100, tint: palette.battery) : .spark(values: [], tint: palette.battery)
        )
    }

    private var timelineCard: some View {
        let events = model.events
        return MetricCard(
            title: "Timeline", symbol: "clock.arrow.circlepath", tint: palette.memory, tab: .timeline,
            caption: "Replay the last hour",
            value: "\(events.count)", unit: events.count == 1 ? "event" : "events",
            badge: nil,
            stats: [
                ("Now", Fmt.percent(model.snapshot.cpu.total) + " CPU"),
                ("Peak", Fmt.percent(peakHistory(\.cpu))),
                ("Temp", model.snapshot.sensors.hottest.map { "\(Int($0.celsius))°" } ?? "—")
            ],
            footer: events.first.map { $0.date.formatted(date: .omitted, time: .shortened) + " · " + $0.title } ?? "Scrub what changed",
            chart: .spark(values: model.history.suffix(60).map(\.cpu), tint: palette.memory)
        )
    }

    private var agentsCard: some View {
        let health = model.snapshot.agentHealth
        let runaway = health.filter { $0.status == .runaway }
        let sessions = health.isEmpty ? model.snapshot.agents.count : health.count
        return MetricCard(
            title: "Agents", symbol: "sparkles", tint: runaway.isEmpty ? palette.agents : palette.red, tab: .agents,
            caption: runaway.isEmpty ? "Coding agents" : "\(runaway.count) runaway",
            value: "\(sessions)", unit: sessions == 1 ? "session" : "sessions",
            badge: runaway.isEmpty ? nil : "GUARD",
            stats: [
                ("Runaway", "\(runaway.count)"),
                ("Parked", model.parkedMemory > 0 ? Fmt.memCompact(model.parkedMemory) : "None"),
                ("Cache", model.nearestCache.map { Fmt.cacheCountdown($0.secondsRemaining) } ?? "None")
            ],
            footer: model.nearestCache.map { "\($0.title) cache \(Fmt.cacheCountdown($0.secondsRemaining)) · \(Fmt.compactCount($0.cachedPrefixTokens)) tokens" }
                ?? runaway.first.map { $0.reasons.first ?? "Needs attention" }
                ?? (model.snapshot.tokenTotals.tokens.total > 0
                    ? "\(Fmt.compactCount(model.snapshot.tokenTotals.tokens.total)) tokens today · \(Int(model.snapshot.tokenTotals.cacheHit * 100))% cache"
                    : (health.first.map { $0.reasons.first ?? "Comfortable" } ?? "Nothing running right now")),
            chart: .spark(values: health.first?.memoryTrend.map { $0 / 1_073_741_824 } ?? model.history.suffix(30).map { _ in 0 }, tint: runaway.isEmpty ? palette.agents : palette.red)
        )
    }

    private var securityCard: some View {
        let exposure = model.snapshot.exposure
        let tint = !exposure.checked ? palette.ink2 : (exposure.score < 70 ? palette.red : palette.network)
        let worst = exposure.findings.first
        return InsightCard(
            title: "Exposure",
            tint: tint,
            trailing: exposure.checked ? "\(exposure.score)/100" : "—"
        ) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(exposure.checked ? "\(exposure.score)" : "—")
                        .font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
                    Text(exposure.checked ? exposure.grade : "auditing")
                        .font(.system(size: 9)).foregroundStyle(.secondary)
                    Spacer()
                    if exposure.findings.contains(where: { $0.level == .critical }) {
                        Text("RISK")
                            .font(.system(size: 7.5, weight: .bold)).tracking(0.4)
                            .foregroundStyle(palette.red)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(palette.red.opacity(0.12), in: Capsule())
                    }
                }
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(exposure.credentialCount)").font(.system(size: 13, weight: .semibold)).monospacedDigit()
                        Text("credentials").font(.system(size: 8)).foregroundStyle(.tertiary)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(exposure.mcpServers.count)").font(.system(size: 13, weight: .semibold)).monospacedDigit()
                        Text("MCP").font(.system(size: 8)).foregroundStyle(.tertiary)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(exposure.leakCount)").font(.system(size: 13, weight: .semibold)).monospacedDigit()
                        Text("leaks").font(.system(size: 8)).foregroundStyle(.tertiary)
                    }
                    Spacer()
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.line.opacity(0.5))
                        Capsule().fill(tint)
                            .frame(width: geo.size.width * CGFloat(max(0.04, Double(exposure.score) / 100)))
                    }
                }
                .frame(height: 5)
                Text(worst.map { "\($0.title)" }
                     ?? (exposure.checked ? "Config, credentials, MCP servers and local logs checked." : "Reading agent config and local logs…"))
                    .font(.system(size: 8.5)).foregroundStyle(.secondary).lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: - Insight cards
    private var memoryTypeCard: some View {
        InsightCard(title: "Memory by Type", tint: palette.memory) {
            HStack(spacing: 12) {
                Donut(segments: [
                    DonutSegment(label: "App", value: Double(model.snapshot.memory.app), color: palette.cpu),
                    DonutSegment(label: "Wired", value: Double(model.snapshot.memory.wired), color: palette.disk),
                    DonutSegment(label: "Compressed", value: Double(model.snapshot.memory.compressed), color: palette.memory),
                    DonutSegment(label: "Cached", value: Double(model.snapshot.memory.cached), color: palette.network),
                    DonutSegment(label: "Free", value: Double(model.snapshot.memory.free), color: palette.ink3.opacity(0.35))
                ], lineWidth: 11, center: (Fmt.percent(model.snapshot.memory.usedFraction * 100), "in use"))
                .frame(width: 92, height: 92)

                VStack(alignment: .leading, spacing: 5) {
                    legend("App", model.snapshot.memory.app, palette.cpu)
                    legend("Wired", model.snapshot.memory.wired, palette.disk)
                    legend("Compressed", model.snapshot.memory.compressed, palette.memory)
                    legend("Cached", model.snapshot.memory.cached, palette.network)
                    legend("Free", model.snapshot.memory.free, palette.ink3.opacity(0.4))
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 4)
        }
    }

    private var memoryAppsCard: some View {
        InsightCard(title: "Memory by App", tint: palette.memory, trailing: Fmt.memCompact(model.snapshot.memory.used)) {
            VStack(spacing: 7) {
                ForEach(Array(model.snapshot.apps.sorted { $0.memory > $1.memory }.prefix(5).enumerated()), id: \.element.id) { _, app in
                    AppUsageRow(app: app, tint: palette.memory, metric: Fmt.memCompact(app.memory), fraction: Double(app.memory) / Double(max(1, model.snapshot.apps.prefix(5).map(\.memory).max() ?? 1)))
                }
            }
            .padding(.top, 4)
        }
    }

    private var diskAppsCard: some View {
        let apps = model.snapshot.apps.sorted { ($0.diskWrite + $0.diskRead) > ($1.diskWrite + $1.diskRead) }
        let peak = max(1, apps.prefix(5).map { $0.diskWrite + $0.diskRead }.max() ?? 1)
        return InsightCard(title: "Disk by App", tint: palette.disk, trailing: Fmt.rate(model.snapshot.disk.writeBps)) {
            VStack(spacing: 7) {
                ForEach(Array(apps.prefix(5).enumerated()), id: \.element.id) { _, app in
                    AppUsageRow(app: app, tint: palette.disk, metric: Fmt.rate(app.diskWrite + app.diskRead), fraction: (app.diskWrite + app.diskRead) / peak)
                }
            }
            .padding(.top, 4)
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: "location.north.circle")
            Text("Loadhold \(Fmt.percent(model.snapshot.selfUsage.cpu, decimals: 1)) · \(Fmt.bytesShort(model.snapshot.selfUsage.memory)) · samples every \(Int(AppSettings.shared.sampleInterval))s, all local.")
            Spacer()
            Text("Updated \(model.snapshot.timestamp.formatted(date: .omitted, time: .standard))")
                .monospacedDigit()
        }
        .font(.system(size: 9.5))
        .foregroundStyle(.tertiary)
        .padding(.top, 2)
    }

    // MARK: - Helpers

    private func legend(_ label: String, _ value: UInt64, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 5, height: 5)
            Text(label).font(.system(size: 9.5))
            Spacer(minLength: 2)
            Text(Fmt.memCompact(value)).font(.system(size: 9.5, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
        }
    }

    private func averageHistory(_ keyPath: KeyPath<HistoryPoint, Double>) -> Double {
        let values = model.history.suffix(120).map { $0[keyPath: keyPath] }
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    private func peakHistory(_ keyPath: KeyPath<HistoryPoint, Double>) -> Double {
        model.history.suffix(120).map { $0[keyPath: keyPath] }.max() ?? 0
    }

    private var thermalLabel: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: "Nominal"
        case .fair: "Fair"
        case .serious: "Serious"
        case .critical: "Critical"
        @unknown default: "—"
        }
    }
}

// MARK: - Metric card

final class HoverState: ObservableObject { @Published var hovered = false }

struct MetricCard: View {
    enum Chart {
        case spark(values: [Double], tint: Color)
        case bars(values: [Double], tint: Color)
        case meter(fraction: Double, tint: Color)
    }

    var title: String
    var symbol: String
    var tint: Color
    var tab: AppTab
    var caption: String
    var value: String
    var unit: String
    var badge: String?
    var stats: [(String, String)]
    var footer: String
    var chart: Chart

    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @StateObject private var hover = HoverState()

    var body: some View {
        Button { model.open(tab) } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 7) {
                    IconChip(symbol: symbol, tint: tint, size: 24)
                    Text(title).font(.system(size: 12, weight: .semibold))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.quaternary)
                }
                .padding(.bottom, 9)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(caption).font(.system(size: 9.5)).foregroundStyle(.secondary).lineLimit(1)
                    Spacer(minLength: 4)
                    if let badge {
                        Text(badge)
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(palette.battery)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(palette.battery.opacity(0.12), in: Capsule())
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.vitalsNumber(27, palette: palette))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                    Text(unit)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.top, 1)

                HStack(alignment: .top, spacing: 10) {
                    ForEach(stats.prefix(3), id: \.0) { stat in
                        MiniStat(label: stat.0, value: stat.1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, 7)

                Spacer(minLength: 6)

                chartView
                    .frame(height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))

                Text(footer)
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .padding(.top, 6)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(hover.hovered ? tint.opacity(0.35) : palette.line, lineWidth: 0.8)
            )
            .shadow(color: hover.hovered ? tint.opacity(0.12) : .clear, radius: 12, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover.hovered = $0 }
        .animation(.easeOut(duration: 0.18), value: hover.hovered)
    }

    @ViewBuilder private var chartView: some View {
        switch chart {
        case .spark(let values, let color):
            Sparkline(values: values, tint: color)
        case .bars(let values, let color):
            BarSpark(values: values, tint: color)
        case .meter(let fraction, let color):
            VStack {
                Spacer(minLength: 0)
                Meter(fraction: fraction, tint: color, height: 6)
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Insight card

struct InsightCard<Content: View>: View {
    var title: String
    var tint: Color
    var trailing: String? = nil
    @ViewBuilder var content: Content
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                IconChip(symbol: "chart.pie", tint: tint, size: 20)
                Text(title).font(.system(size: 11, weight: .semibold))
                Spacer(minLength: 0)
                if let trailing {
                    Text(trailing).font(.system(size: 10, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
                }
            }
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(palette.line, lineWidth: 0.8))
    }
}
