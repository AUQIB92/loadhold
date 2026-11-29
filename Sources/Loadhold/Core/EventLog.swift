import Foundation

struct LoadholdEvent: Identifiable, Codable, Sendable, Equatable {
    var id = UUID()
    var date: Date
    var title: String
    var detail: String
    var symbol: String
    var tint: String
    var severity: String
}

extension LoadholdEvent {
    static var demo: [LoadholdEvent] {
        let now = Date()
        return [
            LoadholdEvent(date: now.addingTimeInterval(-420), title: "Claude session started", detail: "storefront · 410 MB", symbol: "sparkles", tint: "agents", severity: "info"),
            LoadholdEvent(date: now.addingTimeInterval(-1260), title: "Port 4322 opened", detail: "node · storefront-web", symbol: "network", tint: "projects", severity: "info"),
            LoadholdEvent(date: now.addingTimeInterval(-2460), title: "Memory pressure rose", detail: "warning · 2.1 GB free", symbol: "memorychip", tint: "memory", severity: "warning"),
            LoadholdEvent(date: now.addingTimeInterval(-3600), title: "CPU hit 84%", detail: "Google Chrome · 96 processes", symbol: "cpu", tint: "cpu", severity: "warning"),
            LoadholdEvent(date: now.addingTimeInterval(-10800), title: "Loadhold started watching", detail: "History begins here", symbol: "location.north.circle", tint: "ink", severity: "info")
        ]
    }
}

/// Detects meaningful changes between snapshots and keeps a bounded log that
/// can be replayed. Everything stays in Application Support.
final class EventLog {
    private(set) var events: [LoadholdEvent] = []
    private var previous: MetricSnapshot?
    private var lastScore = 100
    private var lastMark: [String: Date] = [:]
    private let url: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let directory = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("events.json")
        if let data = try? Data(contentsOf: url) {
            events = (try? JSONDecoder().decode([LoadholdEvent].self, from: data)) ?? []
        }
    }

    func ingest(_ snapshot: MetricSnapshot, score: Int) -> [LoadholdEvent] {
        guard let old = previous else {
            previous = snapshot
            lastScore = score
            if events.isEmpty {
                append(LoadholdEvent(date: snapshot.timestamp, title: "Loadhold started watching", detail: "History begins here", symbol: "location.north.circle", tint: "ink", severity: "info"))
            }
            return []
        }

        var fresh: [LoadholdEvent] = []
        let now = snapshot.timestamp

        // Ports
        let oldPorts = Set(old.ports.map(\.id))
        let newPorts = Set(snapshot.ports.map(\.id))
        for port in snapshot.ports where !oldPorts.contains(port.id) {
            fresh.append(LoadholdEvent(date: now, title: "Port \(port.port) opened", detail: "\(port.process)\(port.project.map { " · \($0)" } ?? "")", symbol: "network", tint: "projects", severity: "info"))
        }
        for port in old.ports where !newPorts.contains(port.id) {
            fresh.append(LoadholdEvent(date: now, title: "Port \(port.port) closed", detail: "\(port.process)\(port.project.map { " · \($0)" } ?? "")", symbol: "network.slash", tint: "ink", severity: "info"))
        }

        // Agent sessions
        let oldAgents = Set(old.agents.map(\.pid))
        let newAgents = Set(snapshot.agents.map(\.pid))
        for agent in snapshot.agents where !oldAgents.contains(agent.pid) {
            fresh.append(LoadholdEvent(date: now, title: "\(agent.agent) session started", detail: "\(agent.project ?? "no project") · \(Fmt.memCompact(agent.memory))", symbol: "sparkles", tint: "agents", severity: "info"))
        }
        for agent in old.agents where !newAgents.contains(agent.pid) {
            fresh.append(LoadholdEvent(date: now, title: "\(agent.agent) session ended", detail: agent.project ?? "no project", symbol: "sparkles", tint: "ink", severity: "info"))
        }

        // Memory pressure
        if old.memory.pressure != snapshot.memory.pressure, snapshot.memory.pressure != .normal {
            fresh.append(LoadholdEvent(date: now, title: "Memory pressure \(snapshot.memory.pressure.rawValue.lowercased())", detail: "\(Fmt.memCompact(snapshot.memory.free)) free · \(Fmt.memCompact(snapshot.memory.compressed)) compressed", symbol: "memorychip", tint: "memory", severity: "warning"))
        }

        // Spikes, rate-limited so a busy hour is not 500 rows.
        if snapshot.cpu.total >= 80, allow("cpu", at: now, interval: 300) {
            let app = snapshot.apps.max(by: { $0.cpu < $1.cpu })
            fresh.append(LoadholdEvent(date: now, title: "CPU hit \(Fmt.percent(snapshot.cpu.total))", detail: app.map { "\($0.name) · \(Fmt.percent($0.cpu, decimals: 1))" } ?? "System-wide", symbol: "cpu", tint: "cpu", severity: "warning"))
        }
        if let hottest = snapshot.sensors.hottest, hottest.celsius >= 85, allow("temp", at: now, interval: 300) {
            fresh.append(LoadholdEvent(date: now, title: "Temperature hit \(Int(hottest.celsius))°C", detail: "\(hottest.name) · fan \(snapshot.sensors.fans.first.map { "\(Int($0.rpm)) rpm" } ?? "not reported")", symbol: "thermometer.high", tint: "disk", severity: "warning"))
        }
        if old.battery.onAC, !snapshot.battery.onAC {
            fresh.append(LoadholdEvent(date: now, title: "Switched to battery", detail: "\(Int(snapshot.battery.percent))% · \(snapshot.battery.minutesRemaining.map { "\($0 / 60)h \($0 % 60)m" } ?? "no estimate") left", symbol: "battery.50percent", tint: "battery", severity: "info"))
        }
        if lastScore - score >= 12, allow("score", at: now, interval: 300) {
            fresh.append(LoadholdEvent(date: now, title: "Loadhold score fell to \(score)", detail: "Down \(lastScore - score) points", symbol: "exclamationmark.triangle", tint: "red", severity: "warning"))
        }

        previous = snapshot
        lastScore = score
        for event in fresh { append(event) }
        return fresh
    }

    func record(title: String, detail: String, symbol: String = "hand.raised", tint: String = "red", severity: String = "warning") {
        append(LoadholdEvent(date: Date(), title: title, detail: detail, symbol: symbol, tint: tint, severity: severity))
    }

    func save() {
        guard let data = try? JSONEncoder().encode(Array(events.suffix(400))) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func append(_ event: LoadholdEvent) {
        events.append(event)
        if events.count > 400 { events.removeFirst(events.count - 400) }
    }

    private func allow(_ key: String, at date: Date, interval: TimeInterval) -> Bool {
        if let last = lastMark[key], date.timeIntervalSince(last) < interval { return false }
        lastMark[key] = date
        return true
    }
}
