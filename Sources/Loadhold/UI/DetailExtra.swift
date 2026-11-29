import UserNotifications
import SwiftUI
import AppKit
import Security

// MARK: - Sound

struct SoundDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @StateObject private var audio = AudioReader()

    var body: some View {
        DetailScaffold(tab: .sound, subtitle: "System output · \(audio.deviceName)") {
            HStack(spacing: 12) {
                DetailCard(title: "Output", symbol: "speaker.wave.2", tint: palette.sound) {
                    HStack(spacing: 14) {
                        Image(systemName: audio.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(palette.sound)
                            .frame(width: 52, height: 52)
                            .background(palette.sound.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        VStack(alignment: .leading, spacing: 6) {
                            Text(audio.deviceName).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                            Text("Default output device").font(.system(size: 9.5)).foregroundStyle(.secondary)
                            HStack {
                                LoadholdSlider(value: Binding(get: { audio.volume }, set: { audio.setVolume($0) }), tint: palette.sound)
                                Text(Fmt.percent(audio.volume * 100)).font(.system(size: 10, weight: .semibold)).monospacedDigit().frame(width: 34, alignment: .trailing)
                            }
                        }
                    }
                    Divider().opacity(0.4).padding(.vertical, 2)
                    HStack {
                        Text("Mute").font(.system(size: 10.5))
                        LoadholdToggle(isOn: audio.muted) { audio.setMuted(!audio.muted) }
                        Spacer()
                        PillButton(title: "Refresh", tint: palette.sound) { audio.refresh() }
                    }
                }
                .frame(maxWidth: .infinity)

                DetailCard(title: "Devices", symbol: "hifispeaker.2", tint: palette.bluetooth) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(audio.outputs, id: \.self) { device in
                            HStack(spacing: 6) {
                                Circle().fill(device == audio.deviceName ? palette.sound : palette.ink3.opacity(0.4)).frame(width: 5, height: 5)
                                Text(device).font(.system(size: 10.5)).lineLimit(1)
                                Spacer()
                                if device == audio.deviceName {
                                    Text("DEFAULT").font(.system(size: 7.5, weight: .bold)).foregroundStyle(palette.sound)
                                        .padding(.horizontal, 4).padding(.vertical, 2).background(palette.sound.opacity(0.12), in: Capsule())
                                }
                            }
                        }
                        if audio.outputs.isEmpty { Text("No output devices found").font(.system(size: 10)).foregroundStyle(.secondary) }
                    }
                }
                .frame(width: 260)
            }

            DetailCard(title: "Per-app volume", symbol: "slider.horizontal.3", tint: palette.sound) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Not faked in this build").font(.system(size: 12, weight: .semibold))
                    Text("The original app installs a small audio tap so it can attenuate each app without recording it. That needs a system audio capture entitlement and a privileged installer. This clone controls the default output and says so instead of showing sliders that do nothing.")
                        .font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        ForEach(["Music", "Zoom", "Chrome", "Slack"], id: \.self) { name in
                            HStack(spacing: 6) {
                                Image(systemName: "speaker.wave.1").font(.system(size: 9)).foregroundStyle(.tertiary)
                                Text(name).font(.system(size: 9.5)).foregroundStyle(.tertiary)
                                StaticSlider(value: 0.6, tint: palette.sound).frame(width: 62)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 5)
                            .background(palette.cardHi.opacity(0.5), in: Capsule())
                        }
                    }
                }
            }
        }
        .onAppear { audio.refresh() }
    }
}

// MARK: - Bluetooth

struct BluetoothDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        DetailScaffold(tab: .bluetooth, subtitle: "\(model.bluetoothDevices.filter(\.connected).count) connected · \(model.bluetoothDevices.count) known") {
            DetailCard(title: "Devices", symbol: "dot.radiowaves.left.and.right", tint: palette.bluetooth, trailing: model.loadingDeveloperData ? "Scanning…" : "\(model.bluetoothDevices.count)") {
                if model.bluetoothDevices.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "dot.radiowaves.left.and.right").font(.system(size: 26)).foregroundStyle(palette.bluetooth.opacity(0.7))
                        Text(model.loadingDeveloperData ? "Reading Bluetooth…" : "No Bluetooth devices reported").font(.system(size: 11, weight: .medium))
                        Button("Scan again") { model.loadDeveloperData() }.controlSize(.small)
                    }
                    .frame(maxWidth: .infinity, minHeight: 140)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 8)], spacing: 8) {
                        ForEach(model.bluetoothDevices) { device in
                            HStack(spacing: 9) {
                                Image(systemName: device.connected ? "dot.radiowaves.left.and.right" : "dot.radiowaves.left.and.right.slash")
                                    .font(.system(size: 12))
                                    .foregroundStyle(device.connected ? palette.bluetooth : palette.ink3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(device.name).font(.system(size: 11, weight: .medium)).lineLimit(1)
                                    Text(device.connected ? "Connected" : "Paired, away").font(.system(size: 9)).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if let battery = device.battery {
                                    Text(battery).font(.system(size: 10, weight: .semibold)).monospacedDigit().foregroundStyle(.secondary)
                                }
                            }
                            .padding(9)
                            .background(palette.raised.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
            }

            DetailCard(title: "How this is read", symbol: "info.circle", tint: palette.bluetooth) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "dot.radiowaves.left.and.right").font(.system(size: 17)).foregroundStyle(palette.bluetooth)
                    Text("Device names, connection state and battery levels come from system_profiler's Bluetooth report on demand. Nothing is paired, connected or changed by Loadhold. Headphone batteries show independently for the left, right and case when the accessory reports them.")
                        .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .onAppear { if model.bluetoothDevices.isEmpty { model.loadDeveloperData() } }
    }
}

// MARK: - Developer

struct DeveloperView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        DetailScaffold(tab: .developer, subtitle: "\(model.snapshot.ports.count) ports · \(model.snapshot.projects.count) projects · \(Fmt.bytesShort(model.snapshot.projects.map(\.memory).reduce(0, &+))) in dev stacks") {
            HStack(spacing: 2) {
                ForEach(DeveloperSection.allCases) { section in
                    Button {
                        model.developerSection = section
                    } label: {
                        Text(section.rawValue)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(model.developerSection == section ? palette.projects : palette.ink2)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(model.developerSection == section ? palette.projects.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
            .fixedSize()

            switch model.developerSection {
            case .projects: projectsView
            case .ports: portsView
            case .openFiles: openFilesView
            case .homebrew: homebrewView
            case .docker: dockerView
            }
        }
    }

    private var projects: [String] {
        Array(Set(model.snapshot.ports.compactMap(\.project))).sorted()
    }

    private var projectsView: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                DetailCard(title: "Project Ledger", symbol: "folder", tint: palette.projects, trailing: "\(model.snapshot.projects.count)") {
                    if model.snapshot.projects.isEmpty {
                        empty("No project folders linked to listening ports or agents", symbol: "folder")
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 8)], spacing: 8) {
                            ForEach(model.snapshot.projects) { project in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "folder.fill").font(.system(size: 11)).foregroundStyle(palette.projects)
                                        Text(project.name).font(.system(size: 11, weight: .semibold)).lineLimit(1)
                                        Spacer()
                                        if project.idleSeconds > 1800 {
                                            Text("IDLE \(Fmt.duration(project.idleSeconds))")
                                                .font(.system(size: 6.5, weight: .bold)).tracking(0.4)
                                                .foregroundStyle(palette.disk)
                                                .padding(.horizontal, 5).padding(.vertical, 2)
                                                .background(palette.disk.opacity(0.12), in: Capsule())
                                        } else {
                                            Text("WORKING").font(.system(size: 6.5, weight: .bold)).tracking(0.4)
                                                .foregroundStyle(palette.network)
                                        }
                                    }
                                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                                        Text(Fmt.memCompact(project.memory)).font(.system(size: 17, weight: .semibold, design: .rounded)).monospacedDigit()
                                        Text("\(Fmt.percent(project.cpu, decimals: 1)) CPU").font(.system(size: 8.5)).foregroundStyle(.secondary)
                                        Spacer()
                                        if project.agentCost > 0 {
                                            Text("\(Fmt.money(project.agentCost)) tokens · \(Fmt.money(project.cost)) energy")
                                                .font(.system(size: 9, weight: .semibold)).monospacedDigit().foregroundStyle(palette.projects)
                                        } else {
                                            Text(project.cost < 0.001 ? "<$0.001 energy" : String(format: "$%.3f energy", project.cost))
                                                .font(.system(size: 9, weight: .semibold)).monospacedDigit().foregroundStyle(palette.projects)
                                        }
                                    }
                                    HStack(spacing: 8) {
                                        Text("\(project.processCount) proc")
                                        Text("\(project.agentCount) agents")
                                        if project.agentTokens > 0 { Text("\(Fmt.compactCount(project.agentTokens)) tokens") }
                                        Text(String(format: "%.1f W", project.energyWatts))
                                        Text(String(format: "%.1f Wh", project.energyWh))
                                    }
                                    .font(.system(size: 8)).foregroundStyle(.tertiary)

                                    HStack(spacing: 4) {
                                        ForEach(project.ports.prefix(4)) { port in
                                            Text("\(port.port)").font(.system(size: 8.5, weight: .medium)).monospacedDigit()
                                                .padding(.horizontal, 5).padding(.vertical, 2)
                                                .background(palette.cardHi.opacity(0.7), in: Capsule())
                                        }
                                        Spacer()
                                        PillButton(title: "Stop…", tint: palette.projects) { model.previewStop(.project(project)) }
                                    }
                                }
                                .padding(9)
                                .background(palette.raised.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.line, lineWidth: 0.6))
                            }
                        }
                    }
                }
                DetailCard(title: "Ports in use", symbol: "point.3.connected.trianglepath.dotted", tint: palette.projects, trailing: "\(model.snapshot.ports.count)") {
                    VStack(spacing: 4) {
                        ForEach(model.snapshot.ports.prefix(8)) { port in
                            HStack(spacing: 6) {
                                Text("\(port.port)").font(.system(size: 10, weight: .semibold)).monospacedDigit().frame(width: 46, alignment: .leading)
                                Text(port.process).font(.system(size: 9.5)).foregroundStyle(.secondary).frame(width: 70, alignment: .leading)
                                Text(port.project ?? "—").font(.system(size: 9.5)).lineLimit(1)
                                Spacer()
                                if port.isPublic { Text("NETWORK").font(.system(size: 7, weight: .bold)).foregroundStyle(palette.projects) }
                            }
                        }
                    }
                }
                .frame(width: 300)
            }
            chargebackExportCard
            JunkCard()
            portsTable
            DetailCard(title: "Homebrew", symbol: "mug", tint: palette.projects, trailing: model.brewPackages.isEmpty ? "" : "\(model.brewPackages.count) packages") {
                if model.brewPackages.isEmpty {
                    HStack(spacing: 8) {
                        Text("Read installed formulae on demand.").font(.system(size: 9.5)).foregroundStyle(.secondary)
                        Button("Load packages") { model.loadDeveloperData() }.controlSize(.small)
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 4)], spacing: 4) {
                        ForEach(model.brewPackages.prefix(10)) { package in
                            HStack {
                                Text(package.name).font(.system(size: 9.5)).lineLimit(1)
                                Spacer()
                                Text(package.version).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary).lineLimit(1)
                            }
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .background(palette.raised.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
            }
        }
    }

    private var chargebackExportCard: some View {
        let summary = model.chargebackSummary(model.chargebackRange)
        return DetailCard(title: "Invoice-ready export", symbol: "doc.text", tint: palette.projects, trailing: "\(summary.lines.count) projects · \(summary.dayCount) days") {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Chargeback pack").font(.system(size: 11.5, weight: .semibold))
                    Text("Grouped by project folder. Includes agent tokens, API-equivalent cost, active agent hours, energy and estimated energy cost. Written locally as CSV or PDF.")
                        .font(.system(size: 9)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Add a business/client name in Settings → Chargeback.")
                        .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 7) {
                    LoadholdSegmented(
                        options: ChargebackRange.allCases.map { ($0, $0.shortLabel) },
                        selection: $model.chargebackRange
                    )
                    .frame(width: 220)
                    HStack(spacing: 6) {
                        PillButton(title: "CSV", tint: palette.projects) { model.exportChargeback(model.chargebackRange, format: .csv) }
                        PillButton(title: "PDF", tint: palette.accent) { model.exportChargeback(model.chargebackRange, format: .pdf) }
                    }
                }
            }
            HStack(spacing: 8) {
                StatTile(label: "Token cost", value: Fmt.money(summary.totalAgentCost), tint: palette.agents)
                StatTile(label: "Energy cost", value: Fmt.money(summary.totalEnergyCost), tint: palette.projects)
                StatTile(label: "Total", value: Fmt.money(summary.totalCost), tint: palette.disk)
                StatTile(label: "Agent hours", value: String(format: "%.1f h", summary.totalAgentHours))
                StatTile(label: "Tokens", value: Fmt.compactCount(summary.totalTokens))
            }
        }
    }

    private var portsTable: some View {
        DetailCard(title: "Listening Ports", symbol: "network", tint: palette.projects, trailing: "\(model.snapshot.ports.count)") {
            VStack(spacing: 0) {
                ForEach(model.snapshot.ports) { port in
                    HStack(spacing: 8) {
                        Text("\(port.port)").font(.system(size: 10.5, weight: .semibold)).monospacedDigit().foregroundStyle(palette.projects).frame(width: 52, alignment: .leading)
                        Text(port.process).font(.system(size: 10)).frame(width: 76, alignment: .leading)
                        Text(port.project ?? "—").font(.system(size: 10)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                        if let proc = process(for: port) {
                            Text(Fmt.percent(proc.cpu, decimals: 1)).font(.system(size: 9.5)).monospacedDigit().foregroundStyle(.secondary).frame(width: 46, alignment: .trailing)
                            Text(Fmt.memCompact(proc.memory)).font(.system(size: 9.5)).monospacedDigit().foregroundStyle(.secondary).frame(width: 56, alignment: .trailing)
                        } else {
                            Text("—").frame(width: 46, alignment: .trailing)
                            Text("—").frame(width: 56, alignment: .trailing)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(port.isPublic ? palette.projects : palette.ink3.opacity(0.4)).frame(width: 4, height: 4)
                            Text(port.isPublic ? "Open to the network" : "This Mac").font(.system(size: 9)).foregroundStyle(.secondary)
                        }.frame(width: 150, alignment: .leading)
                        PillButton(title: "Stop…", tint: palette.projects) { model.previewStop(.port(port)) }.frame(width: 48)
                    }
                    .padding(.vertical, 5)
                    Divider().opacity(0.25)
                }
            }
        }
    }

    private var portsView: some View {
        DetailCard(title: "Listening Ports", symbol: "network", tint: palette.projects, trailing: "\(model.snapshot.ports.count)") {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("Port").frame(width: 52, alignment: .leading)
                    Text("Process").frame(width: 76, alignment: .leading)
                    Text("Project").frame(maxWidth: .infinity, alignment: .leading)
                    Text("CPU").frame(width: 46, alignment: .trailing)
                    Text("Memory").frame(width: 56, alignment: .trailing)
                    Text("Bound to").frame(width: 140, alignment: .leading)
                    Text("").frame(width: 46)
                }
                .font(.system(size: 9, weight: .semibold)).foregroundStyle(.tertiary)
                .padding(.vertical, 5)
                Divider().opacity(0.4)
                if model.snapshot.ports.isEmpty {
                    empty("Nothing is listening right now", symbol: "network.slash")
                }
                ForEach(model.snapshot.ports) { port in
                    HStack(spacing: 8) {
                        Text("\(port.port)").font(.system(size: 10.5, weight: .semibold)).monospacedDigit().foregroundStyle(palette.projects).frame(width: 52, alignment: .leading)
                        Text(port.process).font(.system(size: 10)).frame(width: 76, alignment: .leading).lineLimit(1)
                        Text(port.project ?? "—").font(.system(size: 10)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).lineLimit(1)
                        if let proc = process(for: port) {
                            Text(Fmt.percent(proc.cpu, decimals: 1)).font(.system(size: 9.5)).monospacedDigit().foregroundStyle(.secondary).frame(width: 46, alignment: .trailing)
                            Text(Fmt.memCompact(proc.memory)).font(.system(size: 9.5)).monospacedDigit().foregroundStyle(.secondary).frame(width: 56, alignment: .trailing)
                        } else {
                            Text("—").frame(width: 46, alignment: .trailing)
                            Text("—").frame(width: 56, alignment: .trailing)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(port.isPublic ? palette.projects : palette.ink3.opacity(0.4)).frame(width: 4, height: 4)
                            Text(port.isPublic ? "Network" : "This Mac").font(.system(size: 9)).foregroundStyle(.secondary)
                        }.frame(width: 140, alignment: .leading)
                        PillButton(title: "Stop…", tint: palette.projects) { model.previewStop(.port(port)) }
                            .frame(width: 46)
                    }
                    .padding(.vertical, 5)
                    Divider().opacity(0.25)
                }
            }
        }
    }

    private var openFilesView: some View {
        DetailCard(title: "Open Files", symbol: "externaldrive.badge.exclamationmark", tint: palette.projects, trailing: model.scanningFiles ? "Scanning…" : (model.openFiles.isEmpty ? "" : "\(model.openFiles.count) files")) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("Pick a volume that will not eject, then scan. The scan uses lsof and may take a few seconds.")
                        .font(.system(size: 9.5)).foregroundStyle(.secondary)
                    Spacer()
                }
                HStack(spacing: 8) {
                    ForEach(model.snapshot.disk.volumes) { volume in
                        Button(volume.name) { model.scanOpenFiles(on: "/Volumes/\(volume.name)") }
                            .controlSize(.small)
                    }
                    if model.scanningFiles { ProgressView().controlSize(.small) }
                }
                if model.openFiles.isEmpty {
                    empty(model.openFilesVolume == nil ? "No volume scanned yet" : "No open files reported", symbol: "doc")
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(model.openFiles.prefix(200)) { file in
                                HStack(spacing: 8) {
                                    Text(file.process).font(.system(size: 9.5, weight: .medium)).frame(width: 130, alignment: .leading).lineLimit(1)
                                    Text(String(file.pid)).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary).frame(width: 46, alignment: .leading)
                                    Text(file.user).font(.system(size: 9)).foregroundStyle(.secondary).frame(width: 70, alignment: .leading)
                                    Text(file.path).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
                                }
                                .padding(.vertical, 3)
                                Divider().opacity(0.2)
                            }
                        }
                    }
                    .frame(height: 360)
                }
            }
        }
    }

    private var homebrewView: some View {
        DetailCard(title: "Homebrew", symbol: "mug", tint: palette.projects, trailing: model.brewPackages.isEmpty ? "" : "\(model.brewPackages.count) packages") {
            VStack(alignment: .leading, spacing: 8) {
                if model.brewPackages.isEmpty {
                    HStack(spacing: 8) {
                        Text("Homebrew packages are read on demand, so launch stays instant.").font(.system(size: 9.5)).foregroundStyle(.secondary)
                        Button("Load packages") { model.loadDeveloperData() }.controlSize(.small)
                    }
                }
                if !model.brewPackages.isEmpty {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 4)], spacing: 4) {
                            ForEach(model.brewPackages) { package in
                                HStack {
                                    Text(package.name).font(.system(size: 9.5)).lineLimit(1)
                                    Spacer()
                                    Text(package.version).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary).lineLimit(1)
                                }
                                .padding(.horizontal, 7).padding(.vertical, 4)
                                .background(palette.raised.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
                            }
                        }
                    }
                    .frame(height: 340)
                }
            }
        }
    }

    private var dockerView: some View {
        DetailCard(title: "Docker", symbol: "shippingbox", tint: palette.projects, trailing: model.dockerContainers.isEmpty ? "" : "\(model.dockerContainers.count) running") {
            VStack(alignment: .leading, spacing: 8) {
                if model.dockerContainers.isEmpty {
                    HStack(spacing: 8) {
                        Text("No running containers, or Docker is not installed.").font(.system(size: 9.5)).foregroundStyle(.secondary)
                        Button("Scan containers") { model.loadDeveloperData() }.controlSize(.small)
                    }
                }
                ForEach(model.dockerContainers) { container in
                    HStack(spacing: 8) {
                        Image(systemName: "shippingbox.fill").font(.system(size: 10)).foregroundStyle(palette.projects)
                        Text(container.name).font(.system(size: 10.5, weight: .medium))
                        Text(container.image).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                        Text(container.status).font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .padding(8)
                    .background(palette.raised.opacity(0.4), in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    private func process(for port: PortInfo) -> ProcessSample? {
        model.snapshot.processes.first { $0.pid == port.pid }
    }

    private func empty(_ text: String, symbol: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(.tertiary)
            Text(text).font(.system(size: 10)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 100)
    }
}

// MARK: - Agent watch

struct AgentsDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    private var health: [AgentHealth] { model.snapshot.agentHealth }
    private var runaway: [AgentHealth] { health.filter { $0.status == .runaway } }
    private var memory: UInt64 { health.map(\.memory).reduce(0, &+) }
    private var tokens: TokenTotals { model.snapshot.tokenTotals }
    private var cache: [CacheGuardSession] { model.snapshot.cacheSessions }
    private var orphans: [OrphanGroup] { model.orphanGroups }
    private var activeHealth: [AgentHealth] { health.filter { $0.status != .paused } }
    private var agentMemory: UInt64 { activeHealth.map(\.memory).reduce(0, &+) }
    private var concurrencyRisk: Bool {
        guard activeHealth.count >= 3 else { return false }
        let memory = model.snapshot.memory
        guard memory.total > 0 else { return false }
        let share = Double(agentMemory) / Double(memory.total)
        let pressure = memory.pressure.isElevated || memory.swapUsed > 2_000_000_000
        return share > 0.45 || (pressure && share > 0.20)
    }

    var body: some View {
        DetailScaffold(tab: .agents, subtitle: "\(health.count) sessions · \(runaway.count) runaway · \(Fmt.memCompact(memory)) held · \(Fmt.money(tokens.cost)) of tokens today") {
            HStack(spacing: 8) {
                StatTile(label: "Sessions", value: "\(health.count)")
                StatTile(label: "Runaway", value: "\(runaway.count)", tint: runaway.isEmpty ? nil : palette.red)
                StatTile(label: "Memory", value: Fmt.memCompact(memory))
                StatTile(label: "Tokens today", value: Fmt.compactCount(tokens.tokens.total), tint: palette.agents)
                StatTile(label: "Agent spend", value: Fmt.money(tokens.cost), tint: tokens.cost > 0 ? palette.disk : nil)
                PillButton(title: "Hold top (⌃⌥⌘H)", tint: palette.agents) { model.toggleHold() }
                PillButton(title: "Pause all", tint: palette.red) { model.pauseAllAgents() }
                Spacer()
                Text("Observe → hold → stop. Loadhold never kills an agent without your action.")
                    .font(.system(size: 8.5)).foregroundStyle(.tertiary).frame(maxWidth: 250, alignment: .trailing)
            }
            HStack(spacing: 8) {
                StatTile(label: "Parked", value: model.parkedMemory > 0 ? "\(model.parkedAgents.count) · \(Fmt.memCompact(model.parkedMemory))" : "None", tint: model.parkedMemory > 0 ? palette.battery : nil)
                StatTile(label: "Nearest cache", value: model.nearestCache.map { Fmt.cacheCountdown($0.secondsRemaining) } ?? "None", tint: model.nearestCache.map { $0.secondsRemaining < 120 ? palette.red : palette.disk })
                StatTile(label: "Saved this week", value: model.reclaimedThisWeek > 0 ? Fmt.memCompact(model.reclaimedThisWeek) : "—", tint: model.reclaimedThisWeek > 0 ? palette.network : nil)
                StatTile(label: "Orphans", value: orphans.isEmpty ? "None" : "\(orphans.count) · \(Fmt.memCompact(orphans.map(\.memory).reduce(0, &+)))", tint: orphans.isEmpty ? nil : palette.disk)
                Spacer()
            }

            if concurrencyRisk {
                DetailCard(title: "Concurrency guard", symbol: "person.3.sequence", tint: palette.disk) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(activeHealth.count) agent sessions are sharing \(Fmt.memCompact(agentMemory))")
                                .font(.system(size: 11, weight: .semibold))
                            Text("\(Fmt.memCompact(model.snapshot.memory.free)) free · swap \(Fmt.memCompact(model.snapshot.memory.swapUsed)) · pressure \(model.snapshot.memory.pressure.rawValue.lowercased()). Adding another session is likely to push this Mac into swap.")
                                .font(.system(size: 9)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        PillButton(title: "Hold quietest", tint: palette.battery) { model.holdQuietestAgent() }
                    }
                }
            }

            if health.isEmpty {
                DetailCard(title: "No coding agents running", symbol: "sparkles", tint: palette.agents) {
                    VStack(spacing: 8) {
                        Image(systemName: "location.north.circle").font(.system(size: 28)).foregroundStyle(palette.agents.opacity(0.7))
                        Text("Start Claude, Codex or OpenCode. Loadhold maps the session tree, its ports, memory growth and budgets here.")
                            .font(.system(size: 10.5)).foregroundStyle(.secondary)
                        Text("Ask Loadhold and the menu bar will warn you before a session drives the Mac into swap.")
                            .font(.system(size: 9)).foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 150)
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(health) { agent in
                        AgentWatchCard(agent: agent)
                    }
                }
            }

            DetailCard(title: "Prompt-cache expiry", symbol: "timer", tint: palette.disk, trailing: cache.isEmpty ? "no Claude logs" : "\(cache.count) sessions") {
                if cache.isEmpty {
                    Text("No Claude Code usage rows found today. When a session writes cache classes to ~/.claude/projects, its TTL countdown appears here and in the menu bar.")
                        .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 0) {
                        ForEach(cache) { session in
                            cacheRow(session)
                            Divider().opacity(0.2)
                        }
                    }
                }
            }

            DetailCard(title: "Parked sessions", symbol: "pause.circle", tint: palette.battery, trailing: model.parkedMemory > 0 ? "\(model.parkedAgents.count) · \(Fmt.memCompact(model.parkedMemory))" : "none") {
                if model.parkedAgents.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.seal").font(.system(size: 12)).foregroundStyle(palette.battery)
                        Text("No sessions are parked. Idle and swap policies use SIGSTOP, so parked work is preserved and resumes instantly.")
                            .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(model.parkedAgents) { agent in
                            HStack(spacing: 8) {
                                Image(systemName: "pause.fill").font(.system(size: 9)).foregroundStyle(palette.battery).frame(width: 16)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(agent.agent) · \(agent.project ?? "no project")").font(.system(size: 9.5, weight: .medium)).lineLimit(1)
                                    Text("Idle \(Fmt.duration(agent.idleSeconds)) · \(Fmt.memCompact(agent.memory)) parked · work preserved")
                                        .font(.system(size: 8)).foregroundStyle(.tertiary)
                                }
                                Spacer()
                                PillButton(title: "Resume", tint: palette.network) { model.performStop(.agent(agent), mode: .resume) }
                            }
                            .padding(.vertical, 4)
                            Divider().opacity(0.2)
                        }
                        HStack {
                            Text("Parked memory is real RSS held by SIGSTOPped trees.")
                                .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            Spacer()
                            PillButton(title: "Resume all", tint: palette.network) { model.resumeAllAgents() }
                        }
                    }
                }
            }

            if !orphans.isEmpty {
                DetailCard(
                    title: "Orphans & Zombies",
                    symbol: "exclamationmark.triangle",
                    tint: palette.disk,
                    trailing: "\(orphans.count) groups · \(Fmt.memCompact(orphans.map(\.memory).reduce(0, &+)))"
                ) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Detached editor helpers, language servers and node/python trees whose parent is gone. A group appears after 30 minutes detached. Stop goes through the Safe-Stop preview, so an active dev server is not a one-click accident.")
                            .font(.system(size: 8.5)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        ForEach(orphans) { group in
                            HStack(spacing: 8) {
                                AppGlyph(name: group.name, bundlePath: group.root.bundlePath, size: 18)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(group.name).font(.system(size: 9.5, weight: .medium)).lineLimit(1)
                                    Text("PID \(group.root.pid) · \(group.processes.count) proc · detached \(Fmt.duration(group.idleSeconds))\(group.ports.isEmpty ? "" : " · ports \(group.ports.map { String($0.port) }.joined(separator: ", "))")")
                                        .font(.system(size: 8)).monospacedDigit().foregroundStyle(.tertiary).lineLimit(1)
                                }
                                Spacer()
                                Text(Fmt.percent(group.cpu, decimals: 1)).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary)
                                Text(Fmt.memCompact(group.memory)).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary)
                                PillButton(title: "Stop…", tint: palette.red) { model.previewStop(.process(group.root)) }
                            }
                            .padding(.vertical, 4)
                            Divider().opacity(0.22)
                        }
                        HStack {
                            Text("Saved this week: \(Fmt.memCompact(model.reclaimedThisWeek)) across \(model.reclaimedProcessesThisWeek) processes")
                                .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            Spacer()
                        }
                    }
                }
            }

            DetailCard(title: "How the guard decides", symbol: "shield.lefthalf.filled", tint: palette.agents) {
                HStack(alignment: .top, spacing: 14) {
                    bullet("A session is the agent process and every child it started: node, language servers, test runners, browsers.", symbol: "point.3.connected.trianglepath.dotted")
                    bullet("Runaway = a score of 60+ from sustained CPU, memory slope, swap, child count, or a broken budget.", symbol: "gauge.with.needle")
                    bullet("Budgets live in Settings. Pause uses SIGSTOP, Stop uses SIGTERM, Force uses SIGKILL — each with a preview.", symbol: "hand.raised")
                }
            }

            DetailCard(title: "Current policy", symbol: "shield.checkered", tint: palette.agents) {
                HStack(spacing: 7) {
                    StatTile(label: "Memory cap", value: "\(Int(AppSettings.shared.agentMemoryLimitGB)) GB")
                    StatTile(label: "CPU cap", value: "\(Int(AppSettings.shared.agentCPUMinutesLimit)) min")
                    StatTile(label: "Runtime cap", value: "\(Int(AppSettings.shared.agentWallHoursLimit)) h")
                    StatTile(label: "Session spend", value: AppSettings.shared.agentSessionDollarLimit > 0 ? Fmt.money(AppSettings.shared.agentSessionDollarLimit) : "Off")
                    StatTile(label: "Daily spend", value: AppSettings.shared.agentDailyDollarLimit > 0 ? Fmt.money(AppSettings.shared.agentDailyDollarLimit) : "Off")
                    StatTile(label: "Idle pause", value: AppSettings.shared.autoIdlePause ? "\(Int(AppSettings.shared.autoIdleMinutes))m" : "Off")
                    StatTile(label: "Quiet alert", value: AppSettings.shared.quietAlertEnabled ? "\(Int(AppSettings.shared.quietAlertMinutes))m" : "Off")
                    StatTile(label: "Swap guard", value: AppSettings.shared.autoSwapGuard ? "\(Int(AppSettings.shared.autoSwapGB)) GB" : "Off")
                    StatTile(label: "On breach", value: (AppSettings.shared.autoPauseRunaway || AppSettings.shared.autoPauseOnBudget) ? "Pause" : "Ask")
                    Text("Change limits in Settings → Agent guard. Every auto-pause is SIGSTOP and reversible; nothing is killed without a click.")
                        .font(.system(size: 8.5)).foregroundStyle(.tertiary).frame(maxWidth: 250, alignment: .leading)
                }
            }

            DetailCard(title: "Recent guard activity", symbol: "clock.arrow.circlepath", tint: palette.agents) {
                let relevant = model.events.filter { event in
                    health.contains { $0.agent == event.detail || event.title.contains($0.agent) }
                        || event.title.contains("Paused") || event.title.contains("Stopped")
                        || event.title.contains("Protected") || event.title.contains("session")
                        || event.title.contains("budget") || event.title.contains("Auto-paused")
                        || event.title.contains("Cache") || event.title.contains("cache")
                        || event.title.contains("parked") || event.title.contains("orphan")
                }
                if relevant.isEmpty {
                    Text("No guard actions yet. Start an agent and Loadhold will map it here.")
                        .font(.system(size: 9.5)).foregroundStyle(.secondary)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(relevant.prefix(4))) { event in
                            HStack(spacing: 8) {
                                Image(systemName: event.symbol).font(.system(size: 9)).foregroundStyle(palette.agents).frame(width: 18)
                                Text(event.title).font(.system(size: 10, weight: .medium))
                                Text(event.detail).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
                                Spacer()
                                Text(event.date.formatted(date: .omitted, time: .shortened)).font(.system(size: 8.5)).monospacedDigit().foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                            Divider().opacity(0.2)
                        }
                    }
                }
            }
        }
    }

    private func cacheRow(_ cache: CacheGuardSession) -> some View {
        let live = model.snapshot.agentHealth.first { $0.token?.sessionID == cache.id }
        let color: Color = cache.invalidationSuspected
            ? palette.red
            : (cache.secondsRemaining <= 120 ? palette.disk : palette.network)
        return HStack(spacing: 8) {
            Image(systemName: cache.secondsRemaining <= 0 ? "timer" : "timer.circle")
                .font(.system(size: 11)).foregroundStyle(color).frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(cache.title).font(.system(size: 9.5, weight: .medium)).lineLimit(1)
                    if cache.invalidationSuspected {
                        Text("CACHE MISS").font(.system(size: 6.5, weight: .bold)).tracking(0.4)
                            .foregroundStyle(palette.red)
                            .padding(.horizontal, 4).padding(.vertical, 1)
                            .background(palette.red.opacity(0.12), in: Capsule())
                    }
                }
                Text("\(cache.agent) · \(cache.model) · \(cache.ttlSource.rawValue) · \(Fmt.compactCount(cache.cachedPrefixTokens)) cached")
                    .font(.system(size: 8)).foregroundStyle(.tertiary).lineLimit(1)
            }
            Spacer()
            Text(Fmt.cacheCountdown(cache.secondsRemaining))
                .font(.system(size: 9.5, weight: .semibold)).monospacedDigit()
                .foregroundStyle(color)
                .frame(width: 58, alignment: .trailing)
            if let live, live.status != .paused {
                PillButton(title: "Copy /compact", tint: palette.accent) { model.copy("/compact") }
            } else {
                Text("log only").font(.system(size: 8)).foregroundStyle(.tertiary).frame(width: 82, alignment: .trailing)
            }
        }
        .padding(.vertical, 4)
    }

    private func bullet(_ text: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: symbol).font(.system(size: 10)).foregroundStyle(palette.agents).frame(width: 14)
            Text(text).font(.system(size: 9)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AgentWatchCard: View {
    var agent: AgentHealth
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    private var color: Color {
        switch agent.status {
        case .runaway: palette.red
        case .watch: palette.disk
        case .paused: palette.ink3
        case .protected: palette.battery
        case .normal: palette.network
        }
    }

    private var isQuiet: Bool {
        agent.isQuiet(thresholdMinutes: AppSettings.shared.quietAlertMinutes)
    }

    private var quietLabel: String {
        "QUIET \(Fmt.duration(agent.quietSeconds()))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                IconChip(symbol: agent.agent == "Codex" ? "chevron.left.forwardslash.chevron.right" : "sparkles", tint: color, size: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(agent.agent).font(.system(size: 11.5, weight: .semibold))
                    Text(agent.project ?? "No project folder").font(.system(size: 8.5)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Text(agent.status.rawValue.uppercased())
                    .font(.system(size: 7, weight: .bold)).tracking(0.5)
                    .foregroundStyle(color)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(color.opacity(0.12), in: Capsule())
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(Fmt.memCompact(agent.memory)).font(.vitalsNumber(24, palette: palette)).monospacedDigit()
                Text("\(Fmt.percent(agent.cpu, decimals: 1)) CPU").font(.system(size: 9.5, weight: .medium)).foregroundStyle(.secondary)
                Spacer()
                Text("\(Fmt.percent(Double(agent.score), decimals: 0)) risk").font(.system(size: 8.5)).foregroundStyle(color)
            }

            Sparkline(values: agent.memoryTrend, tint: color).frame(height: 34)

            if let token = agent.token {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Fmt.money(token.sessionCost))
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(token.breach ? palette.red : palette.ink)
                        Text("\(Fmt.compactCount(token.tokens.total)) tok · \(token.model)")
                            .font(.system(size: 8)).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(token.burnUSDPerHour > 0.01 ? "\(Fmt.money(token.burnUSDPerHour))/h" : "idle")
                            .font(.system(size: 10, weight: .semibold)).monospacedDigit()
                            .foregroundStyle(token.burnUSDPerHour > 0.01 ? color : palette.ink3)
                        Text("\(Int(token.cacheHit * 100))% cache · \(Fmt.tokensPerMinute(token.burnTokensPerMinute))")
                            .font(.system(size: 7.5)).foregroundStyle(.tertiary).lineLimit(1)
                    }
                }
                budgetRow("Spend", value: token.budgetFraction,
                          label: "\(Fmt.money(token.dailyCost)) / \(Fmt.money(token.budgetUSD))")
                if token.burnUSDPerHour > 0.01, token.budgetUSD > token.dailyCost {
                    let remaining = token.budgetUSD - token.dailyCost
                    Text("At \(Fmt.money(token.burnUSDPerHour))/hour, this session's budget is \(Fmt.duration(remaining / token.burnUSDPerHour * 3600)) away.")
                        .font(.system(size: 7.5)).foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            if let cache = agent.cache {
                HStack(spacing: 5) {
                    Image(systemName: "timer").font(.system(size: 8.5))
                        .foregroundStyle(cache.secondsRemaining <= 120 ? palette.red : palette.disk)
                    Text("Cache \(Fmt.cacheCountdown(cache.secondsRemaining))")
                        .font(.system(size: 8.5, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(cache.secondsRemaining <= 120 ? palette.red : palette.disk)
                    Text("· \(Fmt.compactCount(cache.cachedPrefixTokens)) tokens · \(cache.ttlSource.rawValue)")
                        .font(.system(size: 8)).foregroundStyle(.tertiary).lineLimit(1)
                    Spacer()
                    if cache.invalidationSuspected {
                        Text("CACHE MISS").font(.system(size: 6.5, weight: .bold)).foregroundStyle(palette.red)
                    } else {
                        PillButton(title: "Copy /compact", tint: palette.accent) { model.copy("/compact") }
                    }
                }
            }

            HStack(spacing: 4) {
                if isQuiet {
                    Text(quietLabel).font(.system(size: 8, weight: .semibold)).foregroundStyle(palette.battery)
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(palette.battery.opacity(0.12), in: Capsule())
                } else if agent.idleSeconds >= 60 {
                    Text("Idle \(Fmt.duration(agent.idleSeconds))").font(.system(size: 8)).foregroundStyle(.secondary)
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(palette.cardHi.opacity(0.6), in: Capsule())
                }
                ForEach(agent.reasons.prefix(2), id: \.self) { reason in
                    Text(reason).font(.system(size: 8)).foregroundStyle(.secondary)
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(palette.cardHi.opacity(0.6), in: Capsule())
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }

            budgetRow("Memory", value: agent.memoryBudgetGB > 0 ? Double(agent.memory) / (agent.memoryBudgetGB * 1_073_741_824) : 0,
                      label: "\(Fmt.memCompact(agent.memory)) / \(Int(agent.memoryBudgetGB)) GB")
            budgetRow("CPU time", value: agent.cpuSeconds / max(1, agent.cpuBudgetMinutes * 60),
                      label: "\(Int(agent.cpuSeconds / 60)) / \(Int(agent.cpuBudgetMinutes)) min")
            budgetRow("Runtime", value: agent.wallSeconds / max(1, agent.wallBudgetHours * 3600),
                      label: "\(Fmt.duration(agent.wallSeconds)) / \(Int(agent.wallBudgetHours))h")
            budgetRow("Idle", value: AppSettings.shared.autoIdlePause ? agent.idleSeconds / max(60, AppSettings.shared.autoIdleMinutes * 60) : 0,
                      label: AppSettings.shared.autoIdlePause ? "\(Fmt.duration(agent.idleSeconds)) / \(Int(AppSettings.shared.autoIdleMinutes))m" : "guard off")

            HStack(spacing: 5) {
                if agent.status == .paused {
                    PillButton(title: "Resume", tint: palette.network) { model.performStop(.agent(agent), mode: .resume) }
                } else {
                    PillButton(title: "Pause", tint: palette.disk) { model.performStop(.agent(agent), mode: .pause) }
                }
                PillButton(title: "Stop…", tint: palette.red) { model.previewStop(.agent(agent)) }
                PillButton(title: agent.protected ? "Unprotect" : "Protect", tint: agent.protected ? palette.battery : palette.ink2) {
                    model.toggleProtect(agent)
                }
                PillButton(title: "Receipt", tint: palette.accent) { model.shareReceipt(for: agent) }
                Spacer()
                Text("\(agent.processCount) proc · \(agent.ports.count) ports · \(String(format: "%.1f", agent.energyWatts)) W")
                    .font(.system(size: 8)).foregroundStyle(.tertiary).lineLimit(1)
            }
        }
        .padding(10)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(agent.status == .runaway ? color.opacity(0.45) : palette.line, lineWidth: 0.8))
    }

    private func budgetRow(_ label: String, value: Double, label valueLabel: String) -> some View {
        HStack(spacing: 6) {
            Text(label).font(.system(size: 7.5)).foregroundStyle(.tertiary).frame(width: 42, alignment: .leading)
            Meter(fraction: min(1, max(0, value)), tint: value > 1 ? palette.red : color, height: 3)
            Text(valueLabel).font(.system(size: 7.5)).monospacedDigit().foregroundStyle(.secondary).frame(width: 92, alignment: .trailing)
        }
    }
}

// MARK: - Stop preview

struct StopPreviewView: View {
    var target: StopTarget
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.renderMode) private var renderMode

    private var processes: [ProcessSample] { model.affectedProcesses(for: target) }
    private var ports: [PortInfo] { model.affectedPorts(for: target) }
    private var agent: AgentHealth? {
        if case .agent(let a) = target { return a }
        return nil
    }

    private var details: some View {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 7) {
                        StatTile(label: "Memory", value: Fmt.memCompact(model.memoryFreed(for: target)), tint: palette.memory)
                        StatTile(label: "Processes", value: "\(processes.count)")
                        StatTile(label: "Ports", value: ports.isEmpty ? "None" : ports.map { String($0.port) }.joined(separator: ", "))
                        if let agent { StatTile(label: "Agent risk", value: "\(agent.score)/100", tint: agent.status == .runaway ? palette.red : palette.disk) }
                    }

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundStyle(palette.disk)
                        Text("This ends work. Unsaved edits, running tests and open connections will stop. Loadhold confirms the process tree first; nothing is killed silently.")
                            .font(.system(size: 9)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(9)
                    .background(palette.disk.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

                    if !processes.isEmpty {
                        Text("PROCESSES").font(.system(size: 7.5, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary)
                        VStack(spacing: 0) {
                            ForEach(processes.prefix(6)) { process in
                                HStack(spacing: 7) {
                                    AppGlyph(name: process.name, bundlePath: process.bundlePath, size: 16)
                                    Text(process.name).font(.system(size: 9.5, weight: .medium)).lineLimit(1)
                                    Text("PID \(process.pid)").font(.system(size: 8.5)).monospacedDigit().foregroundStyle(.tertiary)
                                    Spacer()
                                    Text(Fmt.memCompact(process.memory)).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                                Divider().opacity(0.25)
                            }
                        }
                    }

                    if !ports.isEmpty {
                        HStack(spacing: 4) {
                            Text("PORTS").font(.system(size: 7.5, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary)
                            ForEach(ports) { port in
                                Text(String(port.port)).font(.system(size: 8.5, weight: .medium)).monospacedDigit()
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(palette.cardHi, in: Capsule())
                            }
                        }
                    }
                }
                .padding(14)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                IconChip(symbol: "hand.raised", tint: palette.red, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(target.title).font(.system(size: 14, weight: .semibold))
                    Text(target.subtitle).font(.system(size: 9)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 10)).foregroundStyle(.secondary) }.buttonStyle(.plain)
            }
            .padding(14)
            Divider()
            Group {
                if renderMode {
                    details
                } else {
                    ScrollView { details }
                }
            }
            .frame(height: 300)
            Divider()
            HStack(spacing: 7) {
                if let agent, agent.status == .paused {
                    Button("Resume") { model.performStop(target, mode: .resume); dismiss() }
                } else if agent != nil {
                    Button("Pause first") { model.performStop(target, mode: .pause); dismiss() }
                }
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Stop") { model.performStop(target, mode: .graceful); dismiss() }
                    .keyboardShortcut(.defaultAction)
                Button("Force stop") { model.performStop(target, mode: .force); dismiss() }
                    .foregroundStyle(palette.red)
            }
            .controlSize(.small)
            .padding(12)
        }
        .background(palette.bg)
        .frame(width: 600, height: 500, alignment: .top)
    }
}

// MARK: - Process inspector

final class InspectorState: ObservableObject {
    @Published var arguments: [String] = []
    @Published var signature: ProcessReader.Signature?
    @Published var loaded = false
}

struct ProcessInspectorView: View {
    var process: ProcessSample
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @StateObject private var state = InspectorState()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                AppGlyph(name: process.name, bundlePath: process.bundlePath, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(process.name).font(.system(size: 16, weight: .semibold))
                    Text(process.bundlePath ?? process.path).font(.system(size: 9.5)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark") }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
            .padding(16)
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        StatTile(label: "CPU", value: Fmt.percent(process.cpu, decimals: 1), tint: palette.cpu)
                        StatTile(label: "Memory", value: Fmt.bytesShort(process.memory), tint: palette.memory)
                        StatTile(label: "Threads", value: "\(process.threads)")
                        StatTile(label: "Running", value: Fmt.duration(Date().timeIntervalSince(process.startDate)))
                    }

                    section("Identity") {
                        row("Process ID", "\(process.pid)")
                        row("Parent process", "\(process.ppid)")
                        row("User", process.user)
                        row("Started", process.startDate.formatted(date: .abbreviated, time: .shortened))
                        row("Executable", process.path)
                    }

                    section("Dependents") {
                        let children = model.snapshot.processes.filter { $0.ppid == process.pid }
                        let ports = model.snapshot.ports.filter { $0.pid == process.pid }
                        let agents = model.snapshot.agents.filter { $0.pid == process.pid }
                        row("Safe to quit", quitVerdict(children: children, ports: ports, agents: agents))
                        row("Child processes", children.isEmpty ? "None" : "\(children.count) · \(children.prefix(3).map(\.name).joined(separator: ", "))")
                        row("Listening ports", ports.isEmpty ? "None" : ports.map { "\($0.port)" }.joined(separator: ", "))
                        row("Agent session", agents.isEmpty ? "No" : "\(agents[0].agent) in \(agents[0].project ?? "no project")")
                    }

                    section("App") {
                        row("Bundle", process.bundlePath ?? "—")
                        row("Bundle ID", Bundle(url: URL(fileURLWithPath: process.bundlePath ?? ""))?.bundleIdentifier ?? "—")
                    }

                    section("Security") {
                        row("Signature", state.signature?.authority ?? state.signature?.identifier ?? (state.loaded ? "Unsigned or unavailable" : "Reading…"))
                        row("Team ID", state.signature?.teamID ?? "—")
                        row("Hardened runtime", state.signature.map { $0.hardenedRuntime ? "Yes" : "No" } ?? "—")
                        row("Sandbox", state.signature.map { $0.sandboxed ? "Yes" : "No" } ?? "—")
                    }

                    section("Command line") {
                        Text(state.arguments.isEmpty ? (state.loaded ? "Not available for this process" : "Reading…") : state.arguments.joined(separator: " "))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.raised.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                    }

                    section("Disk") {
                        row("Read", Fmt.rate(process.diskReadBps))
                        row("Write", Fmt.rate(process.diskWriteBps))
                    }
                }
                .padding(16)
            }

            Divider()
            HStack(spacing: 8) {
                Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: process.path)])
                }
                Button("Copy path") { model.copy(process.path) }
                Button("Ask Loadhold") {
                    model.askPrompt = "Is it safe to quit \(process.name)? What depends on it?"
                    model.askOpen = true
                    dismiss()
                }
                Spacer()
                Button("Quit", role: .destructive) {
                    guard process.pid > 0 else { return }
                    kill(process.pid, SIGTERM)
                    dismiss()
                }
                Button("Force Quit", role: .destructive) {
                    guard process.pid > 0 else { return }
                    kill(process.pid, SIGKILL)
                    dismiss()
                }
            }
            .controlSize(.small)
            .padding(12)
        }
        .background(palette.bg)
        .task {
            let reader = ProcessReader()
            let pid = process.pid
            let args = await Task.detached(priority: .userInitiated) { reader.arguments(for: pid) }.value
            let sig = await Task.detached(priority: .userInitiated) { reader.signature(for: pid) }.value
            await MainActor.run {
                state.arguments = args
                state.signature = sig
                state.loaded = true
            }
        }
    }

    private func quitVerdict(children: [ProcessSample], ports: [PortInfo], agents: [AgentSession]) -> String {
        if !agents.isEmpty { return "Ask first — an agent session is attached" }
        if !ports.isEmpty { return "Ask first — it owns \(ports.count) listening port\(ports.count == 1 ? "" : "s")" }
        if children.contains(where: { $0.cpu > 1 }) { return "Ask first — \(children.count) child processes are working" }
        return "Safe — nothing is listening or running under it"
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.system(size: 8.5, weight: .semibold)).tracking(0.7).foregroundStyle(.tertiary)
            VStack(spacing: 5) { content() }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label).font(.system(size: 10)).foregroundStyle(.secondary).frame(width: 108, alignment: .leading)
            Text(value).font(.system(size: 10)).textSelection(.enabled).lineLimit(3)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Settings

final class SettingsUIState: ObservableObject { @Published var notificationAsked = false }

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var settings = AppSettings.shared
    @ObservedObject private var license = LicenseManager.shared
    @StateObject private var ui = SettingsUIState()
    @Environment(\.renderMode) private var renderMode

    var body: some View {
        if renderMode {
            content.frame(width: 560, height: 1600, alignment: .top).clipped()
        } else {
            ScrollView { content }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Settings").font(.system(size: 15, weight: .semibold))
                Spacer()
                Button { model.settingsOpen = false } label: { Image(systemName: "xmark") }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
            .padding(16)
            Divider()

                VStack(alignment: .leading, spacing: 18) {
                    group("Appearance") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            ForEach(Palette.themes, id: \.id) { theme in
                                themeSwatch(theme.id, theme.name)
                            }
                        }
                    }

                    group("Menu bar") {
                        HStack {
                            Text("Show").font(.system(size: 11))
                            Spacer()
                            LoadholdSegmented(options: [("score", "Score"), ("cpu", "CPU"), ("memory", "Memory"), ("network", "Network"), ("battery", "Battery"), ("temperature", "Temp"), ("tokens", "Tokens"), ("cost", "Cost"), ("cache", "Cache"), ("parked", "Parked"), ("quota", "Wall")], selection: $settings.menuBarMetric)
                                .frame(width: 520)
                        }
                        HStack {
                            Text("Show a number beside the icon").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.showMenuBarText) { settings.showMenuBarText.toggle() }
                        }
                    }

                    group("Sampling") {
                        HStack {
                            Text("Refresh every").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [1, 2, 3, 5, 10], selection: $settings.sampleInterval)
                        }
                        Text("Two seconds matches Activity Monitor. One second is smoother at a small CPU cost; five seconds is kinder on battery.")
                            .font(.system(size: 9)).foregroundStyle(.tertiary)
                    }

                    group("Agent guard") {
                        HStack {
                            Text("Memory budget per session").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [4, 8, 12, 16, 32], selection: $settings.agentMemoryLimitGB, suffix: " GB", width: 42)
                        }
                        HStack {
                            Text("CPU-minutes budget").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [30, 60, 120, 240], selection: $settings.agentCPUMinutesLimit, suffix: "m", width: 44)
                        }
                        HStack {
                            Text("Runtime budget").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [2, 4, 6, 12], selection: $settings.agentWallHoursLimit, suffix: "h", width: 40)
                        }
                        HStack {
                            Text("Session spend budget").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [0, 5, 10, 20, 50], selection: $settings.agentSessionDollarLimit, suffix: "", prefix: "$", decimals: 0, width: 34)
                        }
                        HStack {
                            Text("Daily spend budget (all agents)").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [0, 25, 50, 100, 200], selection: $settings.agentDailyDollarLimit, suffix: "", prefix: "$", decimals: 0, width: 42)
                        }
                        Text("Cost is API-equivalent from local token logs and the local price table. $0 turns a budget off; 80% warns, 100% flags the session.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("Auto-pause runaway sessions").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.autoPauseRunaway) { settings.autoPauseRunaway.toggle() }
                        }
                        HStack {
                            Text("Auto-pause on token budget").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.autoPauseOnBudget) { settings.autoPauseOnBudget.toggle() }
                        }
                        Text((settings.autoPauseRunaway || settings.autoPauseOnBudget) ? "A breached session is paused with SIGSTOP — reversible, no work lost. Stop and Force stop always require your click." : "Observe-only. Loadhold flags breached sessions and asks before pausing or stopping. Recommended.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("Token prices (editable JSON)").font(.system(size: 11))
                            Spacer()
                            Button {
                                if !FileManager.default.fileExists(atPath: PriceTable.fileURL.path) {
                                    PriceTable.writeDefaults()
                                }
                                NSWorkspace.shared.activateFileViewerSelecting([PriceTable.fileURL])
                            } label: {
                                Text("Reveal prices.json").font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.accent)
                            }
                            .buttonStyle(.plain)
                        }
                        Text("Unknown models are shown as unpriced. Nothing is fetched; edit the file to match your plan or vendor rates.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("Electricity rate for project cost").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [0.10, 0.15, 0.20, 0.25, 0.30], selection: $settings.electricityRate, suffix: "", prefix: "$", decimals: 2, width: 48)
                        }
                    }

                    group("Cache & idle guard") {
                        HStack {
                            Text("Prompt-cache expiry guard").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.cacheGuardEnabled) { settings.cacheGuardEnabled.toggle() }
                        }
                        HStack {
                            Text("Fallback TTL when the log has no hint").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [5, 60], selection: $settings.cacheFallbackTTLMinutes, suffix: "m", width: 42)
                        }
                        HStack {
                            Text("Warn before cache expiry").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [1, 2, 5, 10], selection: $settings.cacheWarnMinutes, suffix: "m", width: 38)
                        }
                        Text("Claude Code writes the real 5-minute or 1-hour hint in its usage rows. This fallback is only used for older logs that omit it. A macOS notification is sent inside the warning window.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("Auto-pause idle agent sessions").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.autoIdlePause) { settings.autoIdlePause.toggle() }
                        }
                        HStack {
                            Text("Idle after").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [10, 20, 30, 60], selection: $settings.autoIdleMinutes, suffix: "m", width: 40)
                        }
                        HStack {
                            Text("Alert when an agent goes quiet").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.quietAlertEnabled) { settings.quietAlertEnabled.toggle() }
                        }
                        HStack {
                            Text("Quiet after").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [5, 10, 20, 30], selection: $settings.quietAlertMinutes, suffix: "m", width: 38)
                        }
                        Text("A quiet session has a live process but no CPU or token output. Loadhold logs it and sends one notification, then re-arms after 30 minutes. It never pauses from this alert alone.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("Swap-pressure guard").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.autoSwapGuard) { settings.autoSwapGuard.toggle() }
                        }
                        HStack {
                            Text("Swap threshold").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [4, 6, 8, 12, 16], selection: $settings.autoSwapGB, suffix: " GB", width: 44)
                        }
                        Text("Idle and swap guards are on by default and only SIGSTOP the least-recently-used unprotected tree. Resume all is one click in the menu bar; quitting Loadhold also resumes every parked PID.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    group("Plan & quota") {
                        HStack {
                            Text("Quota pacing").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.quotaPacingEnabled) { settings.quotaPacingEnabled.toggle() }
                        }
                        HStack {
                            Text("Plan tier").font(.system(size: 11))
                            Spacer()
                            LoadholdSegmented(
                                options: QuotaPlanTier.allCases.map { ($0.rawValue, $0.shortLabel) },
                                selection: $settings.quotaPlanTier
                            )
                            .frame(width: 320)
                        }
                        HStack {
                            Text("5-hour cap, millions of tokens").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [0, 1, 2, 3, 5, 10, 20, 50], selection: $settings.quotaFiveHourCapMillions, suffix: "M", width: 32)
                        }
                        HStack {
                            Text("Weekly cap, millions of tokens").font(.system(size: 11))
                            Spacer()
                            StepPicker(values: [0, 5, 10, 25, 50, 100, 200], selection: $settings.quotaWeeklyCapMillions, suffix: "M", width: 38)
                        }
                        HStack {
                            Text("Alert on a 3x burn-rate spike").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.quotaAnomalyEnabled) { settings.quotaAnomalyEnabled.toggle() }
                        }
                        Text("Caps are local estimates. Loadhold never calls a vendor quota API and never guesses a plan limit. Use 0 to turn a window off; Time to Wall appears in the menu bar and Tokens page.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    group("Chargeback") {
                        HStack {
                            Text("Business or your name").font(.system(size: 11))
                            Spacer()
                            LoadholdTextField(text: $settings.chargebackBusinessName, placeholder: "Optional", width: 220)
                        }
                        HStack {
                            Text("Client or project account").font(.system(size: 11))
                            Spacer()
                            LoadholdTextField(text: $settings.chargebackClientName, placeholder: "Optional", width: 220)
                        }
                        HStack(alignment: .top) {
                            Text("Invoice note").font(.system(size: 11))
                            Spacer()
                            LoadholdTextField(text: $settings.chargebackNote, placeholder: "Optional note shown on the PDF", width: 220)
                        }
                        Text("Project Ledger → Invoice-ready export writes CSV or PDF to Downloads. Token cost is API-equivalent; energy is estimated. Nothing is uploaded.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    group("Alerts") {
                        HStack {
                            Text("Show findings in Overview").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.showAlertsInOverview) { settings.showAlertsInOverview.toggle() }
                        }
                        HStack {
                            Text("Send macOS notifications").font(.system(size: 11))
                            Spacer()
                            LoadholdToggle(isOn: settings.notificationsEnabled) {
                                let value = !settings.notificationsEnabled
                                settings.notificationsEnabled = value
                                if value && !ui.notificationAsked {
                                    ui.notificationAsked = true
                                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
                                }
                            }
                        }
                    }

                    group("License") {
                        HStack(spacing: 9) {
                            IconChip(symbol: license.canUseApp ? "checkmark.seal.fill" : "clock", tint: license.canUseApp ? palette.network : palette.disk, size: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(license.status).font(.system(size: 11, weight: .semibold))
                                Text(license.isFoundingCopy
                                     ? "Open source · GPLv3 · no key needed"
                                     : (license.isLicensed ? "Offline key · no account" : "Open source · GPLv3"))
                                    .font(.system(size: 8.5)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            PillButton(title: license.isFoundingCopy ? "About this copy" : (license.isLicensed ? "License details" : "Manage license"), tint: palette.accent) {
                                model.licenseOpen = true
                            }
                        }
                        Text(license.isFoundingCopy
                             ? "Loadhold is GPLv3 free software. Download the signed build or build it from source."
                             : "Loadhold never contacts a license server. A signed key is verified on this Mac; Personal includes up to 3 Macs, Studio up to 5 seats.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    group("About") {
                        HStack {
                            Image(systemName: "location.north.circle.fill")
                                .font(.system(size: 26)).foregroundStyle(palette.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Loadhold").font(.system(size: 12, weight: .semibold))
                                Text("A local-first diagnostic monitor · real data, no account, no analytics").font(.system(size: 9)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("1.0").font(.system(size: 9)).foregroundStyle(.tertiary)
                        }
                        Text("Built from public APIs: Mach, libproc, IOKit, SMC, CoreAudio, CoreWLAN. Nothing is sent anywhere.")
                            .font(.system(size: 9)).foregroundStyle(.tertiary)
                        HStack(spacing: 8) {
                            PillButton(title: "★ Star on GitHub", tint: palette.accent) {
                                NSWorkspace.shared.open(LicenseManager.repositoryURL)
                            }
                            PillButton(title: "Pull requests", tint: palette.accent) {
                                NSWorkspace.shared.open(LicenseManager.newPullRequestURL)
                            }
                        }
                        Text("The only ask is a star. Features go in as pull requests.")
                            .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                    }
                }
                .padding(16)
        }
        .background(palette.bg)
        .environment(\.palette, Palette.make(id: settings.themeID, dark: scheme == .dark))
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased()).font(.system(size: 8.5, weight: .semibold)).tracking(0.8).foregroundStyle(.tertiary)
            content()
        }
    }

    private func themeSwatch(_ id: String, _ name: String) -> some View {
        let p = Palette.make(id: id, dark: scheme == .dark)
        let selected = settings.themeID == id
        return Button {
            withAnimation(.snappy) { model.changeTheme(id) }
        } label: {
            VStack(spacing: 4) {
                HStack(spacing: 2) {
                    ForEach([p.cpu, p.memory, p.gpu, p.disk], id: \.self) { color in
                        RoundedRectangle(cornerRadius: 1).fill(color).frame(width: 5, height: 14)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 26)
                .background(p.bg, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text(name).font(.system(size: 8.5, weight: selected ? .semibold : .regular)).lineLimit(1)
            }
            .padding(5)
            .background(selected ? p.accent.opacity(0.12) : palette.raised.opacity(0.5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(selected ? p.accent.opacity(0.5) : palette.line, lineWidth: 0.7))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Command palette

struct PaletteCommand: Identifiable {
    var id = UUID()
    var title: String
    var subtitle: String
    var symbol: String
    var tint: Color
    var shortcut: String? = nil
    var run: () -> Void
}

final class PaletteState: ObservableObject {
    @Published var query = ""
    @Published var index = 0
}

struct CommandPalette: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode
    @StateObject private var ui = PaletteState()
    @FocusState private var focused: Bool

    private var commands: [PaletteCommand] {
        var items: [PaletteCommand] = []
        for (index, tab) in AppTab.allCases.enumerated() {
            items.append(PaletteCommand(
                title: "Open \(tab.title)",
                subtitle: "Tab",
                symbol: tab.symbol,
                tint: palette.color(for: tab.kind),
                shortcut: index < 9 ? "⌘\(index + 1)" : nil
            ) {
                model.open(tab)
            })
        }
        for theme in Palette.themes {
            items.append(PaletteCommand(title: "Theme: \(theme.name)", subtitle: "Appearance", symbol: "paintpalette", tint: palette.accent) {
                model.changeTheme(theme.id)
                model.paletteOpen = false
            })
        }
        items.append(PaletteCommand(title: "Ask Loadhold…", subtitle: "On-device assistant", symbol: "sparkles", tint: palette.agents, shortcut: "⌘J") {
            model.paletteOpen = false
            model.askOpen = true
        })
        items.append(PaletteCommand(title: "Refresh now", subtitle: "Sampling", symbol: "arrow.clockwise", tint: palette.network, shortcut: "⌘R") {
            model.refreshNow(); model.paletteOpen = false
        })
        items.append(PaletteCommand(title: "Copy snapshot as JSON", subtitle: "Export", symbol: "doc.on.doc", tint: palette.memory, shortcut: "⇧⌘C") {
            model.copySnapshotJSON(); model.paletteOpen = false
        })
        items.append(PaletteCommand(title: "Keyboard Shortcuts…", subtitle: "Help", symbol: "keyboard", tint: palette.accent, shortcut: "⌘/") {
            model.paletteOpen = false
            model.shortcutsOpen = true
        })
        items.append(PaletteCommand(title: "Open Settings", subtitle: "App", symbol: "gearshape", tint: palette.ink2, shortcut: "⌘,") {
            model.paletteOpen = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { model.settingsOpen = true }
        })
        return items
    }

    private var filtered: [PaletteCommand] {
        guard !ui.query.isEmpty else { return commands }
        let needle = ui.query.lowercased()
        return commands
            .map { command -> (PaletteCommand, Int) in
                let title = command.title.lowercased()
                var score = 0
                if title.hasPrefix(needle) { score += 6 }
                if title.contains(needle) { score += 3 }
                if command.subtitle.lowercased().contains(needle) { score += 1 }
                return (command, score)
            }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.24)
                .ignoresSafeArea()
                .onTapGesture { model.paletteOpen = false }

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").font(.system(size: 12)).foregroundStyle(.secondary)
                    if renderMode {
                        Text("Jump to a tab, theme or action").font(.system(size: 13)).foregroundStyle(.tertiary)
                        Spacer()
                    } else {
                        TextField("Jump to a tab, theme or action", text: $ui.query)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                            .focused($focused)
                            .onSubmit { runSelected() }
                            .onKeyPress(.upArrow) { ui.index = max(0, ui.index - 1); return .handled }
                            .onKeyPress(.downArrow) { ui.index = min(max(0, filtered.count - 1), ui.index + 1); return .handled }
                            .onKeyPress(.escape) { model.paletteOpen = false; return .handled }
                    }
                    Text("esc").font(.system(size: 9, weight: .medium)).foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                Divider().opacity(0.5)

                if renderMode {
                    VStack(spacing: 1) {
                        ForEach(Array(filtered.prefix(8).enumerated()), id: \.element.id) { offset, command in
                            commandRow(command, offset: offset)
                        }
                    }
                    .padding(6)
                } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 1) {
                            ForEach(Array(filtered.enumerated()), id: \.element.id) { offset, command in
                                commandRow(command, offset: offset)
                                    .id(offset)
                            }
                        }
                        .padding(6)
                    }
                    .frame(height: 320)
                    .onChange(of: ui.index) { _, value in withAnimation(.snappy) { proxy.scrollTo(value, anchor: .center) } }
                }
                }
            }
            .frame(width: 520)
            .background(palette.raised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(palette.line, lineWidth: 0.8))
            .shadow(color: .black.opacity(0.3), radius: 30, y: 12)
            .offset(y: -80)
        }
        .onAppear { focused = true; ui.index = 0 }
        .onChange(of: ui.query) { _, _ in ui.index = 0 }
    }

    private func commandRow(_ command: PaletteCommand, offset: Int) -> some View {
        Button {
            ui.index = offset
            runSelected()
        } label: {
            HStack(spacing: 9) {
                IconChip(symbol: command.symbol, tint: command.tint, size: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(command.title).font(.system(size: 11.5, weight: .medium))
                    Text(command.subtitle).font(.system(size: 8.5)).foregroundStyle(.secondary)
                }
                Spacer()
                if let shortcut = command.shortcut {
                    KeyCap(text: shortcut)
                        .opacity(offset == ui.index ? 1 : 0.7)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(offset == ui.index ? palette.accent.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func runSelected() {
        guard filtered.indices.contains(ui.index) else { return }
        filtered[ui.index].run()
    }
}
