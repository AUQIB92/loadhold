import Foundation

/// Rolls app/agent/port activity up to the project folder, including estimated
/// energy and electricity cost. Energy is a kernel estimate, not a meter.
final class ProjectLedger {
    private struct State {
        var lastActive: Date
        var wh: Double
        var day: Date
    }

    private struct Persisted: Codable {
        var day: Date
        var wh: Double
    }

    private var states: [String: State] = [:]
    private var persisted: [String: Persisted] = [:]
    private var tick = 0
    private let url: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let directory = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("energy.json")
        if let data = try? Data(contentsOf: url) {
            persisted = (try? JSONDecoder().decode([String: Persisted].self, from: data)) ?? [:]
        }
    }

    func evaluate(ports: [PortInfo], agents: [AgentSession], processes: [ProcessSample], now: Date, interval: TimeInterval) -> [ProjectSummary] {
        let byPID = Dictionary(uniqueKeysWithValues: processes.map { ($0.pid, $0) })
        let childrenByParent = Dictionary(grouping: processes, by: \.ppid)
        let rate = UserDefaults.standard.object(forKey: "electricityRate") as? Double ?? 0.17

        let homeName = FileManager.default.homeDirectoryForCurrentUser.lastPathComponent
        var roots: [String: Set<Int32>] = [:]
        for port in ports {
            if let project = valid(port.project, homeName: homeName) { roots[project, default: []].insert(port.pid) }
        }
        for agent in agents {
            if let project = valid(agent.project, homeName: homeName) { roots[project, default: []].insert(agent.pid) }
        }

        var results: [ProjectSummary] = []
        for (name, rootPIDs) in roots {
            var pids = Set<Int32>()
            var queue = Array(rootPIDs)
            while let pid = queue.popLast() {
                guard pids.insert(pid).inserted else { continue }
                queue.append(contentsOf: (childrenByParent[pid] ?? []).map(\.pid))
            }

            var cpu = 0.0, diskRead = 0.0, diskWrite = 0.0, energy = 0.0
            var memory: UInt64 = 0
            for pid in pids {
                guard let process = byPID[pid] else { continue }
                cpu += process.cpu
                memory &+= process.memory
                diskRead += process.diskReadBps
                diskWrite += process.diskWriteBps
                energy += process.energyWatts
            }
            let projectPorts = ports.filter { pids.contains($0.pid) }
            let agentCount = agents.filter { pids.contains($0.pid) }.count
            let active = cpu > 0.5 || diskRead + diskWrite > 50_000

            let today = Calendar.current.startOfDay(for: now)
            var state = states[name] ?? State(lastActive: now, wh: 0, day: today)
            if state.day != today { state.day = today; state.wh = 0 }
            if let saved = persisted[name], Calendar.current.isDate(saved.day, inSameDayAs: today), state.wh == 0 {
                state.wh = saved.wh
            }
            if active { state.lastActive = now }
            state.wh += energy * interval / 3600
            states[name] = state
            persisted[name] = Persisted(day: today, wh: state.wh)

            let cost = state.wh / 1000 * rate
            results.append(ProjectSummary(
                name: name,
                cpu: cpu,
                memory: memory,
                diskRead: diskRead,
                diskWrite: diskWrite,
                energyWatts: energy,
                energyWh: state.wh,
                cost: cost,
                processCount: pids.count,
                agentCount: agentCount,
                ports: projectPorts,
                idleSeconds: active ? 0 : now.timeIntervalSince(state.lastActive),
                lastActive: state.lastActive
            ))
        }

        states = states.filter { now.timeIntervalSince($0.value.day) < 30 * 86_400 }
        tick += 1
        if tick % 30 == 0 { save() }
        return results.sorted { $0.cost == $1.cost ? $0.memory > $1.memory : $0.cost > $1.cost }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(persisted) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func valid(_ project: String?, homeName: String) -> String? {
        guard let project, !project.isEmpty, project != "/", project != "—", project != homeName else { return nil }
        return project
    }
}
