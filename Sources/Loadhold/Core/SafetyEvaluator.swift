import Foundation

struct SafetyVerdict: Sendable {
    var app: String
    var isSafe: Bool
    var ports: [PortInfo]
    var agents: [AgentSession]
    var processes: Int
    var reason: String
}

enum SafetyEvaluator {
    static func verdicts(for snapshot: MetricSnapshot) -> [SafetyVerdict] {
        let byPID = Dictionary(uniqueKeysWithValues: snapshot.processes.map { ($0.pid, $0) })
        return snapshot.apps.map { app in
            let processes = snapshot.processes.filter { process in
                var cursor = process
                var hops = 0
                while hops < 6 {
                    if let bundle = app.bundlePath {
                        if cursor.bundlePath == bundle { return true }
                    } else if cursor.name == app.name {
                        return true
                    }
                    guard let parent = byPID[cursor.ppid] else { break }
                    cursor = parent
                    hops += 1
                }
                return false
            }
            let pids = Set(processes.map(\.pid))
            let ports = snapshot.ports.filter { pids.contains($0.pid) }
            let agents = snapshot.agents.filter { pids.contains($0.pid) }
            let safe = ports.isEmpty && agents.isEmpty
            let reason: String
            if !agents.isEmpty {
                reason = "\(agents.count) agent session\(agents.count == 1 ? "" : "s") attached"
            } else if !ports.isEmpty {
                reason = "owns port\(ports.count == 1 ? "" : "s") \(ports.prefix(3).map { String($0.port) }.joined(separator: ", "))"
            } else {
                reason = "no listening ports or agent sessions"
            }
            return SafetyVerdict(app: app.name, isSafe: safe, ports: ports, agents: agents, processes: processes.count, reason: reason)
        }
    }

    static func verdict(for name: String, snapshot: MetricSnapshot) -> SafetyVerdict? {
        let needle = name.lowercased()
        return verdicts(for: snapshot).first { $0.app.lowercased().contains(needle) || needle.contains($0.app.lowercased()) }
    }
}
