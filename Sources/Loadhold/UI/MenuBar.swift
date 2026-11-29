import SwiftUI
import AppKit

struct MenuBarLabel: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var settings = AppSettings.shared
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { Palette.make(id: model.themeID, dark: scheme == .dark) }

    private var metric: String {
        switch settings.menuBarMetric {
        case "memory": Fmt.percent(Double(model.snapshot.memory.used) / Double(max(1, model.snapshot.memory.total)) * 100)
        case "network": Fmt.rate(model.snapshot.network.downBps)
        case "battery": model.snapshot.battery.isPresent ? "\(Int(model.snapshot.battery.percent))%" : "AC"
        case "temperature": model.snapshot.sensors.hottest.map { "\(Int($0.celsius))°" } ?? "—"
        case "score": "\(model.health.score)"
        case "tokens": Fmt.compactCount(model.snapshot.tokenTotals.tokens.total)
        case "cost": Fmt.money(model.snapshot.tokenTotals.cost)
        case "parked": model.parkedMemory > 0 ? Fmt.memCompact(model.parkedMemory) : "0 GB"
        case "cache": model.nearestCache.map { Fmt.cacheCountdown($0.secondsRemaining) } ?? "—"
        case "orphans": model.orphanGroups.isEmpty ? "0" : "\(model.orphanGroups.count)"
        case "quota":
            if let eta = model.snapshot.quota.timeToWall {
                eta <= 0 ? "at wall" : Fmt.cacheCountdown(eta)
            } else {
                "—"
            }
        default: Fmt.percent(model.snapshot.cpu.total)
        }
    }

    private var symbol: String {
        switch settings.menuBarMetric {
        case "memory": "memorychip"
        case "network": "network"
        case "battery": "battery.75percent"
        case "temperature": "thermometer.medium"
        case "score": "location.north"
        case "tokens": "text.word.spacing"
        case "cost": "dollarsign.circle"
        case "parked": "pause.circle"
        case "cache": "timer"
        case "orphans": "exclamationmark.triangle"
        case "quota": "gauge.with.needle"
        default: "cpu"
        }
    }

    private var heldAgent: AgentHealth? {
        model.snapshot.agentHealth.first { $0.status == .paused }
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: heldAgent == nil || settings.menuBarMetric == "cache" || settings.menuBarMetric == "parked" ? symbol : "pause.fill")
            if settings.showMenuBarText {
                let keepMetric = settings.menuBarMetric == "cache" || settings.menuBarMetric == "parked"
                Text(heldAgent == nil || keepMetric ? metric : "HELD \(Fmt.memCompact(model.parkedMemory))").monospacedDigit()
            }
        }
        .font(.system(size: 11, weight: .medium))
    }
}

struct MenuBarPanel: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.palette) private var palette
    @ObservedObject private var settings = AppSettings.shared
    @ObservedObject private var license = LicenseManager.shared
    @Environment(\.colorScheme) private var scheme

    private var activePalette: Palette { Palette.make(id: model.themeID, dark: scheme == .dark) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "location.north.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(activePalette.accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Loadhold").font(.system(size: 12, weight: .semibold))
                    Text("\(model.snapshot.hardware.chip) · up \(Fmt.uptime(model.snapshot.hardware.uptime))")
                        .font(.system(size: 8.5)).foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 4) {
                    Circle().fill(model.isSampling ? activePalette.network : activePalette.ink3).frame(width: 5, height: 5)
                    Text("\(model.health.score)").font(.system(size: 10, weight: .bold, design: .rounded)).monospacedDigit()
                    Text("/100").font(.system(size: 7)).foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(activePalette.card, in: Capsule())
            }

            VStack(spacing: 7) {
                metricRow("CPU", Fmt.percent(model.snapshot.cpu.total), fraction: model.snapshot.cpu.total / 100, tint: activePalette.cpu, values: model.history.suffix(24).map(\.cpu))
                metricRow("Memory", Fmt.memCompact(model.snapshot.memory.used), fraction: model.snapshot.memory.usedFraction, tint: activePalette.memory, values: model.history.suffix(24).map(\.memory))
                metricRow("Network", "↓ \(Fmt.rate(model.snapshot.network.downBps))", fraction: min(1, model.snapshot.network.downBps / 10_000_000), tint: activePalette.network, values: model.history.suffix(24).map(\.netDown))
                if model.snapshot.battery.isPresent {
                    metricRow("Battery", "\(Int(model.snapshot.battery.percent))%", fraction: model.snapshot.battery.percent / 100, tint: activePalette.battery, values: [])
                }
                if let hottest = model.snapshot.sensors.hottest {
                    metricRow("Hottest", "\(Int(hottest.celsius))°C", fraction: min(1, hottest.celsius / 100), tint: activePalette.disk, values: [])
                }
                metricRow(
                    "Agents",
                    "\(Fmt.money(model.snapshot.tokenTotals.cost)) · \(Fmt.compactCount(model.snapshot.tokenTotals.tokens.total)) tok",
                    fraction: min(1, model.snapshot.tokenTotals.cost / max(1, settings.agentDailyDollarLimit)),
                    tint: activePalette.agents,
                    values: []
                )
                if !model.snapshot.cacheSessions.filter({ $0.secondsRemaining > 0 }).isEmpty {
                    ForEach(Array(model.snapshot.cacheSessions.filter { $0.secondsRemaining > 0 }.prefix(3))) { session in
                        metricRow(
                            "Cache",
                            "\(session.title) · \(Fmt.cacheCountdown(session.secondsRemaining))",
                            fraction: min(1, max(0, session.secondsRemaining / max(1, session.ttlSeconds))),
                            tint: session.secondsRemaining < 120 ? activePalette.red : activePalette.disk,
                            values: []
                        )
                    }
                }
                if let window = model.snapshot.quota.nearestWindow {
                    let wall = window.isAtWall ? "at wall" : (window.timeToWall.map { Fmt.cacheCountdown($0) } ?? "stable")
                    metricRow(
                        "Quota",
                        "\(model.snapshot.quota.plan.shortLabel) · \(wall)",
                        fraction: window.fraction,
                        tint: window.isAtWall || (window.timeToWall ?? 99_999) < 1800 ? activePalette.red : activePalette.disk,
                        values: []
                    )
                }
                if model.parkedMemory > 0 {
                    metricRow(
                        "Parked",
                        "\(model.parkedAgents.count) held · \(Fmt.memCompact(model.parkedMemory))",
                        fraction: 1,
                        tint: activePalette.battery,
                        values: []
                    )
                }
                if !model.orphanGroups.isEmpty {
                    let memory = model.orphanGroups.map(\.memory).reduce(0, &+)
                    metricRow(
                        "Orphans",
                        "\(model.orphanGroups.count) groups · \(Fmt.memCompact(memory))",
                        fraction: 1,
                        tint: activePalette.disk,
                        values: []
                    )
                }
            }

            if let finding = model.health.topFindings.first {
                HStack(spacing: 6) {
                    Image(systemName: finding.symbol).font(.system(size: 9)).foregroundStyle(activePalette.disk)
                    Text(finding.title).font(.system(size: 9, weight: .medium)).lineLimit(1)
                    Spacer()
                }
                .padding(7)
                .background(activePalette.disk.opacity(0.10), in: RoundedRectangle(cornerRadius: 7))
            }

            if !model.snapshot.apps.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("BUSIEST RIGHT NOW").font(.system(size: 7.5, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary)
                    ForEach(model.snapshot.apps.sorted { $0.cpu > $1.cpu }.prefix(3)) { app in
                        HStack(spacing: 6) {
                            AppGlyph(name: app.name, bundlePath: app.bundlePath, size: 16)
                            Text(app.name).font(.system(size: 9.5)).lineLimit(1)
                            Spacer()
                            Text(Fmt.percent(app.cpu, decimals: 1)).font(.system(size: 9, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Divider().opacity(0.4)

            if model.cacheAlertsAvoided > 0 || model.reclaimedThisWeek > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").font(.system(size: 8.5)).foregroundStyle(activePalette.accent)
                    Text("Saved \(model.cacheAlertsAvoided) cache alert\(model.cacheAlertsAvoided == 1 ? "" : "s") · \(Fmt.memCompact(model.reclaimedThisWeek)) orphan RAM")
                        .font(.system(size: 8.5, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
                    Spacer()
                }
            }

            HStack(spacing: 6) {
                Image(systemName: license.canUseApp ? "checkmark.seal.fill" : "clock")
                    .font(.system(size: 8.5))
                    .foregroundStyle(license.canUseApp ? activePalette.network : activePalette.disk)
                Text(license.status).font(.system(size: 8.5, weight: .medium))
                Spacer()
                Button {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { model.licenseOpen = true }
                } label: {
                    Text(license.isFoundingCopy ? "Open source" : (license.isLicensed ? "License" : "Activate"))
                        .font(.system(size: 8.5, weight: .semibold)).foregroundStyle(activePalette.accent)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                Button {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "macwindow").font(.system(size: 9))
                        Text("Open Loadhold").font(.system(size: 9.5, weight: .semibold))
                    }
                    .foregroundStyle(activePalette.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(activePalette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    model.toggleHold()
                } label: {
                    Image(systemName: model.snapshot.agentHealth.contains { $0.status == .paused } ? "play.fill" : "pause.fill")
                        .font(.system(size: 9.5))
                        .foregroundStyle(activePalette.agents)
                        .frame(width: 28, height: 24)
                        .background(activePalette.agents.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Hold / resume top agent (⌃⌥⌘H)")

                if !model.parkedAgents.isEmpty {
                    Button {
                        model.resumeAllAgents()
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(activePalette.network)
                            .frame(width: 28, height: 24)
                            .background(activePalette.network.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("Resume all parked agents")
                }

                Button {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { model.settingsOpen = true }
                } label: {
                    Image(systemName: "gearshape").font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 24)
                        .background(activePalette.raised, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power").font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 24)
                        .background(activePalette.raised, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .frame(width: 300)
        .environment(\.palette, activePalette)
    }

    private func metricRow(_ label: String, _ value: String, fraction: Double, tint: Color, values: [Double]) -> some View {
        VStack(spacing: 3) {
            HStack {
                Text(label).font(.system(size: 9.5, weight: .medium)).foregroundStyle(.secondary)
                Spacer()
                Text(value).font(.system(size: 10, weight: .semibold)).monospacedDigit()
            }
            HStack(spacing: 8) {
                Meter(fraction: fraction, tint: tint, height: 3)
                if values.count > 2 {
                    Sparkline(values: values, tint: tint, fill: false, lineWidth: 1).frame(width: 60, height: 12)
                }
            }
        }
    }
}
