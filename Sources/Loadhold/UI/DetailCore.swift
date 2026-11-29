import SwiftUI

// MARK: - Shared detail chrome

struct DetailHeader: View {
    var tab: AppTab
    var subtitle: String
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Eyebrow(index: String(format: "%02d", (AppTab.allCases.firstIndex(of: tab) ?? 0) + 1), title: tab.title)
                .foregroundStyle(palette.color(for: tab.kind))
            Text(tab.title)
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
        }
    }
}

struct StatTile: View {
    var label: String
    var value: String
    var tint: Color?
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 9.5, weight: .medium)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 15, weight: .semibold, design: .rounded)).monospacedDigit()
                .foregroundStyle(tint ?? .primary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.raised.opacity(0.6), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(palette.line, lineWidth: 0.6))
    }
}

struct DetailCard<Content: View>: View {
    var title: String
    var symbol: String
    var tint: Color
    var trailing: String? = nil
    @ViewBuilder var content: Content
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                IconChip(symbol: symbol, tint: tint, size: 22)
                Text(title).font(.system(size: 11.5, weight: .semibold))
                Spacer(minLength: 0)
                if let trailing {
                    Text(trailing).font(.system(size: 10, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
                }
            }
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .panel(radius: 14)
    }
}

struct DetailScaffold<Content: View>: View {
    var tab: AppTab
    var subtitle: String
    @ViewBuilder var content: Content
    @Environment(\.renderMode) private var renderMode

    var body: some View {
        if renderMode {
            stack
        } else {
            ScrollView { stack }
        }
    }

    private var stack: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailHeader(tab: tab, subtitle: subtitle)
            content
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 18)
        .padding(.top, 2)
    }
}

// MARK: - CPU

struct CPUDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        DetailScaffold(tab: .cpu, subtitle: "\(model.snapshot.hardware.chip) · \(model.snapshot.cpu.perCore.count) cores · load \(String(format: "%.2f", model.snapshot.cpu.load1))") {
            HStack(spacing: 12) {
                DetailCard(title: "Processor", symbol: "cpu", tint: palette.cpu, trailing: "avg \(Fmt.percent(model.snapshot.cpu.averageToday))") {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(String(format: "%.0f", model.snapshot.cpu.total))
                            .font(.vitalsNumber(46, palette: palette)).monospacedDigit()
                        Text("%").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                        Spacer()
                        Text("\(model.snapshot.cpu.perCore.count) cores · \(model.snapshot.hardware.performanceCores) P · \(model.snapshot.hardware.efficiencyCores) E")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                    Sparkline(values: model.history.suffix(90).map(\.cpu), tint: palette.cpu)
                        .frame(height: 58)
                    HStack(spacing: 8) {
                        StatTile(label: "User", value: Fmt.percent(model.snapshot.cpu.user), tint: palette.cpu)
                        StatTile(label: "System", value: Fmt.percent(model.snapshot.cpu.system), tint: palette.memory)
                        StatTile(label: "Idle", value: Fmt.percent(model.snapshot.cpu.idle))
                        StatTile(label: "Load 1m", value: String(format: "%.2f", model.snapshot.cpu.load1))
                    }
                }

                DetailCard(title: "Load Average", symbol: "gauge.with.needle", tint: palette.memory) {
                    VStack(spacing: 8) {
                        ForEach([("1 minute", model.snapshot.cpu.load1), ("5 minutes", model.snapshot.cpu.load5), ("15 minutes", model.snapshot.cpu.load15)], id: \.0) { item in
                            let normalized = min(1, item.1 / Double(max(1, model.snapshot.cpu.perCore.count)))
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(item.0).font(.system(size: 10)).foregroundStyle(.secondary)
                                    Spacer()
                                    Text(String(format: "%.2f", item.1)).font(.system(size: 10.5, weight: .semibold)).monospacedDigit()
                                }
                                Meter(fraction: normalized, tint: palette.memory, height: 4)
                            }
                        }
                        Text("Load is the average number of runnable threads. 1.0 per core is fully busy.")
                            .font(.system(size: 9)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(width: 210)
            }

            HStack(alignment: .top, spacing: 12) {
                DetailCard(title: "Cores", symbol: "square.grid.3x3", tint: palette.cpu, trailing: "\(model.snapshot.cpu.perCore.count)") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 6), spacing: 6) {
                        ForEach(Array(model.snapshot.cpu.perCore.enumerated()), id: \.offset) { index, value in
                            VStack(spacing: 3) {
                                ZStack(alignment: .bottom) {
                                    RoundedRectangle(cornerRadius: 3).fill(palette.cpu.opacity(0.10))
                                    RoundedRectangle(cornerRadius: 3).fill(palette.cpu)
                                        .frame(height: max(3, CGFloat(value / 100) * 42))
                                }
                                .frame(height: 42)
                                Text("C\(index)").font(.system(size: 7.5)).foregroundStyle(.tertiary)
                                Text("\(Int(value))").font(.system(size: 8.5, weight: .semibold)).monospacedDigit().foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .frame(width: 300)

                DetailCard(title: "Processes", symbol: "list.bullet.rectangle", tint: palette.cpu, trailing: "\(model.snapshot.processes.count)") {
                    ProcessTable(processes: model.snapshot.processes, tint: palette.cpu) { process in
                        model.inspectorProcess = process
                    }
                    .frame(height: 210)
                }
            }

            DetailCard(title: "Apps by CPU", symbol: "chart.bar", tint: palette.cpu) {
                HStack(alignment: .top, spacing: 18) {
                    ForEach(Array(model.snapshot.apps.sorted { $0.cpu > $1.cpu }.prefix(6).enumerated()), id: \.element.id) { _, app in
                        VStack(spacing: 5) {
                            AppGlyph(name: app.name, bundlePath: app.bundlePath, size: 30)
                            Text(app.name).font(.system(size: 9)).lineLimit(1).frame(maxWidth: 76)
                            Text(Fmt.percent(app.cpu, decimals: 1)).font(.system(size: 10, weight: .semibold)).monospacedDigit()
                            Meter(fraction: min(1, app.cpu / 100), tint: palette.cpu, height: 3).frame(width: 54)
                        }
                    }
                    Spacer()
                }
            }
        }
    }
}

// MARK: - Memory

struct MemoryDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        let memory = model.snapshot.memory
        DetailScaffold(tab: .memory, subtitle: "\(Fmt.memCompact(memory.used)) of \(Fmt.memCompact(memory.total)) · pressure \(memory.pressure.rawValue.lowercased())") {
            HStack(spacing: 12) {
                DetailCard(title: "In Use", symbol: "memorychip", tint: palette.memory) {
                    HStack(spacing: 16) {
                        Donut(segments: segments, lineWidth: 16, center: (Fmt.percent(memory.usedFraction * 100), "of \(Fmt.memCompact(memory.total))"))
                            .frame(width: 132, height: 132)
                        VStack(alignment: .leading, spacing: 7) {
                            legend("App", memory.app, palette.cpu)
                            legend("Wired", memory.wired, palette.disk)
                            legend("Compressed", memory.compressed, palette.memory)
                            legend("Cached", memory.cached, palette.network)
                            legend("Free", memory.free, palette.ink3.opacity(0.4))
                        }
                    }
                }
                .frame(width: 660)

                DetailCard(title: "Pressure", symbol: "gauge.with.needle", tint: palette.memory) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(memory.pressure.rawValue).font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(memory.pressure.isElevated ? palette.red : palette.battery)
                        Text("macOS reports memory pressure, not a single percentage. Swap and compression are included in the app's figure, so the total is not the sum of the rows.")
                            .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 8) {
                            StatTile(label: "Swap", value: Fmt.memCompact(memory.swapUsed))
                            StatTile(label: "Free", value: Fmt.memCompact(memory.free))
                        }
                    }
                }
                .frame(width: 300)
            }

            DetailCard(title: "Memory by App", symbol: "app.badge", tint: palette.memory, trailing: "\(model.snapshot.apps.count) apps") {
                let apps = model.snapshot.apps.sorted { $0.memory > $1.memory }.prefix(6)
                let peak = max(1, apps.map(\.memory).max() ?? 1)
                VStack(spacing: 8) {
                    ForEach(Array(apps)) { app in
                        AppUsageRow(app: app, tint: palette.memory, metric: Fmt.memCompact(app.memory), fraction: Double(app.memory) / Double(peak))
                    }
                }
            }

            DetailCard(title: "Used over time", symbol: "waveform.path.ecg", tint: palette.memory, trailing: Fmt.memCompact(memory.used)) {
                HStack(spacing: 10) {
                    Sparkline(values: model.history.suffix(120).map(\.memory), tint: palette.memory).frame(height: 64)
                    VStack(spacing: 5) {
                        StatTile(label: "Swap used", value: Fmt.memCompact(memory.swapUsed))
                        StatTile(label: "Swap total", value: Fmt.memCompact(memory.swapTotal))
                    }.frame(width: 170)
                }
            }
        }
    }

    private var segments: [DonutSegment] {
        let m = model.snapshot.memory
        return [
            DonutSegment(label: "App", value: Double(m.app), color: palette.cpu),
            DonutSegment(label: "Wired", value: Double(m.wired), color: palette.disk),
            DonutSegment(label: "Compressed", value: Double(m.compressed), color: palette.memory),
            DonutSegment(label: "Cached", value: Double(m.cached), color: palette.network),
            DonutSegment(label: "Free", value: Double(m.free), color: palette.ink3.opacity(0.35))
        ]
    }

    private func legend(_ label: String, _ value: UInt64, _ color: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 1.5).fill(color).frame(width: 7, height: 7)
            Text(label).font(.system(size: 10))
            Spacer(minLength: 10)
            Text(Fmt.bytesShort(value)).font(.system(size: 10, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
        }
    }
}

// MARK: - Disk

struct DiskDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        let disk = model.snapshot.disk
        DetailScaffold(tab: .disk, subtitle: "\(Fmt.bytesShort(disk.free)) free of \(Fmt.bytesShort(disk.total)) · \(disk.volumes.count) volumes") {
            HStack(spacing: 12) {
                DetailCard(title: "Startup Disk", symbol: "internaldrive", tint: palette.disk) {
                    HStack(spacing: 16) {
                        Donut(segments: [
                            DonutSegment(label: "Used", value: Double(disk.used), color: palette.disk),
                            DonutSegment(label: "Free", value: Double(disk.free), color: palette.ink3.opacity(0.25))
                        ], lineWidth: 16, center: (Fmt.percent(Double(disk.free) / Double(max(1, disk.total)) * 100), "free"))
                        .frame(width: 124, height: 124)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(Fmt.bytesShort(disk.free)).font(.system(size: 24, weight: .semibold, design: .rounded)).monospacedDigit()
                            Text("available").font(.system(size: 10)).foregroundStyle(.secondary)
                            Divider().opacity(0.4).frame(width: 140)
                            MiniStat(label: "Used", value: Fmt.bytesShort(disk.used))
                            MiniStat(label: "Written this session", value: Fmt.bytesShort(disk.writtenSession))
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                DetailCard(title: "Throughput", symbol: "arrow.up.arrow.down", tint: palette.disk) {
                    HStack(spacing: 10) {
                        StatTile(label: "Reading", value: Fmt.rate(disk.readBps), tint: palette.disk)
                        StatTile(label: "Writing", value: Fmt.rate(disk.writeBps), tint: palette.memory)
                    }
                    Sparkline(values: model.history.suffix(80).map(\.diskRead), tint: palette.disk)
                        .frame(height: 42)
                    Sparkline(values: model.history.suffix(80).map(\.diskWrite), tint: palette.memory)
                        .frame(height: 32)
                }
                .frame(width: 300)
            }

            HStack(alignment: .top, spacing: 12) {
                DetailCard(title: "Volumes", symbol: "externaldrive", tint: palette.disk, trailing: "\(disk.volumes.count)") {
                    VStack(spacing: 8) {
                        ForEach(disk.volumes) { volume in
                            HStack(spacing: 8) {
                                Image(systemName: volume.isInternal ? "internaldrive" : "externaldrive")
                                    .font(.system(size: 11)).foregroundStyle(palette.disk)
                                Text(volume.name).font(.system(size: 11, weight: .medium)).lineLimit(1)
                                Spacer()
                                Text("\(Fmt.bytesShort(volume.free)) free").font(.system(size: 9.5)).foregroundStyle(.secondary)
                                Meter(fraction: 1 - Double(volume.free) / Double(max(1, volume.total)), tint: palette.disk, height: 4).frame(width: 70)
                            }
                        }
                    }
                }
                .frame(width: 340)

                DetailCard(title: "Apps Writing", symbol: "app.badge", tint: palette.disk) {
                    let apps = model.snapshot.apps.sorted { ($0.diskWrite + $0.diskRead) > ($1.diskWrite + $1.diskRead) }.prefix(6)
                    let peak = max(1, apps.map { $0.diskWrite + $0.diskRead }.max() ?? 1)
                    VStack(spacing: 8) {
                        ForEach(Array(apps)) { app in
                            AppUsageRow(app: app, tint: palette.disk, metric: Fmt.rate(app.diskWrite + app.diskRead), fraction: (app.diskWrite + app.diskRead) / peak)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Network

struct NetworkDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        let network = model.snapshot.network
        DetailScaffold(tab: .network, subtitle: "\(network.interfaceName) · \(network.ssid ?? "no wireless network")") {
            HStack(spacing: 12) {
                rateCard(title: "Download", value: Fmt.rate(network.downBps), symbol: "arrow.down", tint: palette.network, values: model.history.suffix(80).map(\.netDown))
                rateCard(title: "Upload", value: Fmt.rate(network.upBps), symbol: "arrow.up", tint: palette.memory, values: model.history.suffix(80).map(\.netUp))
                DetailCard(title: "This Session", symbol: "clock.arrow.circlepath", tint: palette.network) {
                    VStack(alignment: .leading, spacing: 8) {
                        StatTile(label: "Downloaded", value: Fmt.bytesShort(network.sessionDown))
                        StatTile(label: "Uploaded", value: Fmt.bytesShort(network.sessionUp))
                        StatTile(label: "Primary", value: network.interfaceName)
                    }
                }
                .frame(width: 220)
            }

            DetailCard(title: "Interfaces", symbol: "network", tint: palette.network, trailing: "\(network.interfaces.count)") {
                VStack(spacing: 0) {
                    ForEach(network.interfaces) { interface in
                        HStack(spacing: 8) {
                            Circle().fill(interface.isPrimary ? palette.network : palette.ink3.opacity(0.4)).frame(width: 5, height: 5)
                            Text(interface.name).font(.system(size: 10.5, weight: .semibold)).frame(width: 62, alignment: .leading)
                            Text(interface.address).font(.system(size: 10)).monospacedDigit().foregroundStyle(.secondary).frame(width: 120, alignment: .leading)
                            Spacer()
                            Text("↓ \(Fmt.rate(interface.downBps))").font(.system(size: 10)).monospacedDigit().foregroundStyle(.secondary)
                            Text("↑ \(Fmt.rate(interface.upBps))").font(.system(size: 10)).monospacedDigit().foregroundStyle(.secondary).frame(width: 90, alignment: .trailing)
                            if interface.isPrimary {
                                Text("PRIMARY").font(.system(size: 7.5, weight: .bold)).foregroundStyle(palette.network)
                                    .padding(.horizontal, 4).padding(.vertical, 2)
                                    .background(palette.network.opacity(0.12), in: Capsule())
                            }
                        }
                        .padding(.vertical, 5)
                        Divider().opacity(0.3)
                    }
                }
            }

            DetailCard(title: "Throughput over time", symbol: "waveform.path.ecg", tint: palette.network) {
                VStack(spacing: 8) {
                    Sparkline(values: model.history.suffix(120).map(\.netDown), tint: palette.network).frame(height: 62)
                    Sparkline(values: model.history.suffix(120).map(\.netUp), tint: palette.memory).frame(height: 42)
                }
            }
        }
    }

    private func rateCard(title: String, value: String, symbol: String, tint: Color, values: [Double]) -> some View {
        DetailCard(title: title, symbol: symbol, tint: tint) {
            Text(value).font(.vitalsNumber(30, palette: palette)).monospacedDigit()
            Sparkline(values: values, tint: tint).frame(height: 60)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - GPU

struct GPUDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        let gpu = model.snapshot.gpu
        DetailScaffold(tab: .gpu, subtitle: "\(gpu.name) · \(Fmt.memCompact(gpu.memoryUsed)) in use") {
            HStack(spacing: 12) {
                DetailCard(title: "Utilization", symbol: "cpu.fill", tint: palette.gpu) {
                    HStack(spacing: 18) {
                        Donut(segments: [
                            DonutSegment(label: "Busy", value: gpu.utilization, color: palette.gpu),
                            DonutSegment(label: "Idle", value: max(1, 100 - gpu.utilization), color: palette.ink3.opacity(0.2))
                        ], lineWidth: 15, center: (Fmt.percent(gpu.utilization), "busy"))
                        .frame(width: 124, height: 124)
                        VStack(alignment: .leading, spacing: 8) {
                            StatTile(label: "Renderer", value: Fmt.percent(gpu.rendererUtilization))
                            StatTile(label: "Tiler", value: Fmt.percent(gpu.tilerUtilization))
                            StatTile(label: "Memory", value: Fmt.memCompact(gpu.memoryUsed))
                        }
                        .frame(width: 160)
                    }
                }
                .frame(maxWidth: .infinity)

                DetailCard(title: "History", symbol: "waveform.path.ecg", tint: palette.gpu) {
                    Sparkline(values: model.history.suffix(120).map(\.gpu), tint: palette.gpu).frame(height: 120)
                }
                .frame(width: 380)
            }

            DetailCard(title: "Neural Engine", symbol: "brain", tint: palette.neural) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lock.shield").font(.system(size: 15)).foregroundStyle(palette.neural)
                    Text("macOS publishes no public Neural Engine utilization counter. Loadhold does not invent one. Core ML and Metal Performance Shaders keep the ANE busy without exposing a percentage, so this remains a named limitation rather than a fake chart.")
                        .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }

            DetailCard(title: "About this GPU", symbol: "info.circle", tint: palette.gpu) {
                Text("Utilization and memory come from the accelerator's performance statistics in the IORegistry. macOS does not publish a per-app GPU breakdown without a privileged helper.")
                    .font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Battery

struct BatteryDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        let battery = model.snapshot.battery
        DetailScaffold(tab: .battery, subtitle: battery.isPresent ? "\(Int(battery.percent))% · \(battery.onAC ? "power adapter" : "battery")" : "This Mac runs on AC power") {
            if battery.isPresent {
                HStack(spacing: 12) {
                    DetailCard(title: "Charge", symbol: "battery.75percent", tint: palette.battery) {
                        HStack(spacing: 18) {
                            Donut(segments: [
                                DonutSegment(label: "Charge", value: battery.percent, color: palette.battery),
                                DonutSegment(label: "Empty", value: max(1, 100 - battery.percent), color: palette.ink3.opacity(0.2))
                            ], lineWidth: 15, center: (Fmt.percent(battery.percent), battery.isCharging ? "charging" : "remaining"))
                            .frame(width: 136, height: 136)
                            VStack(alignment: .leading, spacing: 8) {
                                StatTile(label: "Time remaining", value: battery.minutesRemaining.map { "\($0 / 60)h \($0 % 60)m" } ?? "—")
                                StatTile(label: "Power draw", value: String(format: "%.1f W", battery.powerWatts))
                                StatTile(label: "Temperature", value: String(format: "%.1f°C", battery.temperature))
                            }
                            .frame(width: 170)
                        }
                    }
                    DetailCard(title: "Health", symbol: "heart.text.square", tint: palette.battery) {
                        Text(Fmt.percent(battery.health)).font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit()
                        Text("maximum capacity").font(.system(size: 9.5)).foregroundStyle(.secondary)
                        Divider().opacity(0.4)
                        StatTile(label: "Cycle count", value: "\(battery.cycles)")
                        StatTile(label: "Condition", value: battery.health > 80 ? "Normal" : "Service recommended")
                    }
                    .frame(width: 240)
                }
            } else {
                DetailCard(title: "No battery", symbol: "powerplug", tint: palette.battery) {
                    HStack(spacing: 14) {
                        Image(systemName: "desktopcomputer").font(.system(size: 40)).foregroundStyle(palette.battery)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("This Mac is powered by the wall").font(.system(size: 14, weight: .semibold))
                            Text("Battery percentage, cycles and health appear automatically on a MacBook. On a desktop the card stays honest instead of showing a fake 100%.")
                                .font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Fans & temperature

struct FansDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        let sensors = model.snapshot.sensors
        DetailScaffold(tab: .fans, subtitle: sensors.readings.isEmpty ? "SMC sensors unavailable" : "\(sensors.readings.count) sensors · \(sensors.fans.count) fan\(sensors.fans.count == 1 ? "" : "s")") {
            HStack(spacing: 12) {
                DetailCard(title: "Hottest", symbol: "thermometer.high", tint: palette.disk) {
                    Text(sensors.hottest.map { "\(Int($0.celsius))°C" } ?? "—")
                        .font(.vitalsNumber(46, palette: palette)).monospacedDigit()
                    Text(sensors.hottest?.name ?? "No reading").font(.system(size: 10)).foregroundStyle(.secondary)
                    if let fan = sensors.fans.first {
                        Divider().opacity(0.4)
                        HStack {
                            Text("Fan").font(.system(size: 10)).foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int(fan.rpm)) rpm").font(.system(size: 13, weight: .semibold)).monospacedDigit()
                        }
                        Meter(fraction: fan.maxRPM > fan.minRPM ? (fan.rpm - fan.minRPM) / (fan.maxRPM - fan.minRPM) : 0, tint: palette.disk, height: 5)
                    }
                }
                .frame(width: 260)

                DetailCard(title: "Sensors", symbol: "sensor.tag.radiowaves.forward", tint: palette.disk) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                        ForEach(sensors.readings) { reading in
                            HStack {
                                Text(reading.name).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
                                Spacer(minLength: 3)
                                Text("\(Int(reading.celsius))°").font(.system(size: 10, weight: .semibold)).monospacedDigit()
                            }
                            .padding(.horizontal, 7).padding(.vertical, 5)
                            .background(palette.raised.opacity(0.55), in: RoundedRectangle(cornerRadius: 7))
                        }
                    }
                }

                DetailCard(title: "Fans", symbol: "fanblades", tint: palette.disk) {
                    VStack(spacing: 8) {
                        ForEach(sensors.fans) { fan in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Fan \(fan.index + 1)").font(.system(size: 10, weight: .medium))
                                    Spacer()
                                    Text("\(Int(fan.rpm)) rpm").font(.system(size: 12, weight: .semibold)).monospacedDigit()
                                }
                                Meter(fraction: fan.maxRPM > fan.minRPM ? (fan.rpm - fan.minRPM) / (fan.maxRPM - fan.minRPM) : 0, tint: palette.disk, height: 5)
                                Text("\(Int(fan.minRPM))–\(Int(fan.maxRPM)) rpm · target \(Int(fan.targetRPM))").font(.system(size: 8.5)).foregroundStyle(.tertiary)
                            }
                        }
                        if sensors.fans.isEmpty {
                            Text("No fan reported by SMC.").font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(width: 240)
            }

            DetailCard(title: "Fan Curve", symbol: "chart.xyaxis.line", tint: palette.disk, trailing: "Read-only in this build") {
                HStack(alignment: .top, spacing: 16) {
                    FanCurveGraph()
                        .frame(height: 150)
                    VStack(alignment: .leading, spacing: 8) {
                        curveLegend("Quiet", color: palette.network, detail: "Starts gently at 60°C")
                        curveLegend("Cool", color: palette.cpu, detail: "Responds from 45°C")
                        curveLegend("Your own", color: palette.disk, detail: "Set points you choose")
                        Text("Writing fan speeds needs a privileged helper and Apple's thermal monitor to yield. This build reads the fans and shows the curve; it does not pretend to control them.")
                            .font(.system(size: 9)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(width: 330)
                }
            }
        }
    }

    private func curveLegend(_ name: String, color: Color, detail: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(name).font(.system(size: 10.5, weight: .semibold))
            Text(detail).font(.system(size: 9)).foregroundStyle(.secondary)
        }
    }
}

struct FanCurveGraph: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Canvas { context, size in
            let left: CGFloat = 26, bottom = size.height - 18, top: CGFloat = 8, right = size.width - 8
            for index in 0...4 {
                let y = top + (bottom - top) * CGFloat(index) / 4
                var line = Path()
                line.move(to: CGPoint(x: left, y: y))
                line.addLine(to: CGPoint(x: right, y: y))
                context.stroke(line, with: .color(palette.line), lineWidth: 0.5)
            }
            func point(_ temp: Double, _ fraction: Double) -> CGPoint {
                CGPoint(x: left + CGFloat((temp - 25) / 75) * (right - left), y: bottom - CGFloat(fraction) * (bottom - top))
            }
            func curve(_ points: [(Double, Double)], color: Color) {
                var path = Path()
                path.move(to: point(points[0].0, points[0].1))
                for p in points.dropFirst() { path.addLine(to: point(p.0, p.1)) }
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            }
            curve([(25, 0.02), (60, 0.02), (72, 0.28), (82, 0.62), (90, 1), (100, 1)], color: palette.network)
            curve([(25, 0.02), (45, 0.14), (60, 0.44), (72, 0.78), (82, 1), (100, 1)], color: palette.cpu)
            curve([(25, 0.02), (55, 0.2), (70, 0.55), (85, 0.9), (95, 1)], color: palette.disk)

            for (index, label) in ["25°", "50°", "75°", "100°"].enumerated() {
                let x = left + CGFloat(index) / 3 * (right - left)
                context.draw(Text(label).font(.system(size: 7.5)).foregroundColor(palette.ink3), at: CGPoint(x: x, y: size.height - 6))
            }
            context.draw(Text("100%").font(.system(size: 7)).foregroundColor(palette.ink3), at: CGPoint(x: 12, y: top))
            context.draw(Text("0").font(.system(size: 7)).foregroundColor(palette.ink3), at: CGPoint(x: 12, y: bottom))
        }
    }
}
