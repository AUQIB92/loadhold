import Foundation

/// Detects runaway coding-agent sessions from the process tree, not from the
/// agent's own claims. It never terminates anything by itself.
final class AgentWatchdog {
    private struct State {
        var firstSeen: Date
        var lastSeen: Date
        var lastActive: Date
        var lastChildren: Int = 0
        var highSince: Date?
        var memorySamples: [(Date, UInt64)] = []
        var memoryTrend: [Double] = []
        var cpuTrend: [Double] = []
        var cpuSeconds: Double = 0
        var peak: UInt64 = 0
        var paused = false
    }

    private var states: [Int32: State] = [:]
    private var pausedPIDs = Set<Int32>()
    private var protectedProjects = Set<String>()

    init() {
        protectedProjects = Set(UserDefaults.standard.stringArray(forKey: "protectedAgentProjects") ?? [])
    }

    func evaluate(agents: [AgentSession], processes: [ProcessSample], ports: [PortInfo], swapUsed: UInt64, now: Date, interval: TimeInterval) -> [AgentHealth] {
        let byPID = Dictionary(uniqueKeysWithValues: processes.map { ($0.pid, $0) })
        let childrenByParent = Dictionary(grouping: processes, by: \.ppid)

        var results: [AgentHealth] = []
        var seen = Set<Int32>()

        let memoryLimit = max(1, UserDefaults.standard.object(forKey: "agentMemoryLimitGB") as? Double ?? 8)
        let cpuLimitMinutes = max(1, UserDefaults.standard.object(forKey: "agentCPUMinutesLimit") as? Double ?? 120)
        let wallLimitHours = max(1, UserDefaults.standard.object(forKey: "agentWallHoursLimit") as? Double ?? 6)

        for agent in agents {
            seen.insert(agent.pid)
            var tree: [ProcessSample] = []
            var queue = [agent.pid]
            var visited = Set<Int32>()
            while let pid = queue.popLast() {
                guard visited.insert(pid).inserted else { continue }
                if let process = byPID[pid] { tree.append(process) }
                queue.append(contentsOf: (childrenByParent[pid] ?? []).map(\.pid))
            }
            if tree.isEmpty, let own = byPID[agent.pid] { tree = [own] }

            let cpu = min(100, tree.map(\.cpu).reduce(0, +))
            let memory = tree.map(\.memory).reduce(0, &+)
            let diskRead = tree.map(\.diskReadBps).reduce(0, +)
            let diskWrite = tree.map(\.diskWriteBps).reduce(0, +)
            let energy = tree.map(\.energyWatts).reduce(0, +)
            let pids = Set(tree.map(\.pid))
            let agentPorts = ports.filter { pids.contains($0.pid) }
            let children = max(0, tree.count - 1)
            let wall = now.timeIntervalSince(agent.startDate)
            let project = agent.project

            var state = states[agent.pid] ?? State(firstSeen: now, lastSeen: now, lastActive: now)
            state.lastSeen = now
            state.peak = max(state.peak, memory)
            state.cpuSeconds += cpu / 100 * interval
            state.highSince = cpu >= 35 ? (state.highSince ?? now) : nil
            if cpu >= 0.5 || diskRead + diskWrite >= 30_000 {
                state.lastActive = now
            }
            let idleSeconds = max(0, now.timeIntervalSince(state.lastActive))
            state.memorySamples.append((now, memory))
            state.memorySamples.removeAll { now.timeIntervalSince($0.0) > 600 }
            state.memoryTrend.append(Double(memory))
            state.memoryTrend = Array(state.memoryTrend.suffix(40))
            state.cpuTrend.append(cpu)
            state.cpuTrend = Array(state.cpuTrend.suffix(40))
            state.paused = pausedPIDs.contains(agent.pid)
            states[agent.pid] = state

            let growthPerMinute: Double
            if let first = state.memorySamples.first, now.timeIntervalSince(first.0) > 30 {
                growthPerMinute = max(0, Double(Int64(memory) - Int64(first.1)) / 1_048_576 / max(1, now.timeIntervalSince(first.0) / 60))
            } else {
                growthPerMinute = 0
            }

            var score = 0
            var reasons: [String] = []

            if cpu >= 35 {
                score += min(30, Int(cpu / 4))
                let minutes = state.highSince.map { Int(now.timeIntervalSince($0) / 60) } ?? 0
                reasons.append("CPU \(Fmt.percent(cpu))" + (minutes > 0 ? " for \(minutes)m" : ""))
            }
            let memoryGB = Double(memory) / 1_073_741_824
            if memoryGB >= 4 {
                score += min(25, Int((memoryGB - 4) / 4 * 25))
                reasons.append("Memory \(Fmt.memCompact(memory))")
            }
            if growthPerMinute >= 100 {
                score += min(20, Int(growthPerMinute / 10))
                reasons.append("Growing \(Int(growthPerMinute)) MB/min")
            }
            if children >= 20 {
                score += min(10, (children - 20) / 4)
                reasons.append("\(children) child processes")
            }
            let activeSession = cpu > 2.5 || memoryGB > 2
            if activeSession && wall >= 4 * 3600 {
                score += 5
                reasons.append("Running \(Fmt.duration(wall))")
            }
            if swapUsed > 2_000_000_000, memoryGB > 4 {
                score += 10
                reasons.append("Swap \(Fmt.memCompact(swapUsed))")
            }

            let overMemory = Double(memory) > memoryLimit * 1_073_741_824
            let overCPU = state.cpuSeconds > cpuLimitMinutes * 60
            let overWall = wall > wallLimitHours * 3600
            if overMemory { reasons.append("Over \(Int(memoryLimit)) GB budget") }
            if overCPU { reasons.append("Over \(Int(cpuLimitMinutes)) CPU-min budget") }
            if overWall && activeSession { reasons.append("Over \(Int(wallLimitHours))h budget") }

            let isProtected = project.map { protectedProjects.contains($0) } ?? false
            let status: AgentStatus
            if state.paused {
                status = .paused
            } else if isProtected {
                status = .protected
            } else if score >= 60 || overMemory || overCPU {
                status = .runaway
            } else if score >= 30 || (overWall && activeSession) {
                status = .watch
            } else {
                status = .normal
            }

            if reasons.isEmpty { reasons.append("Comfortable") }

            results.append(AgentHealth(
                pid: agent.pid,
                agent: agent.agent,
                project: project,
                status: status,
                score: min(100, score),
                reasons: Array(reasons.prefix(3)),
                cpu: cpu,
                memory: memory,
                diskRead: diskRead,
                diskWrite: diskWrite,
                energyWatts: energy,
                processCount: tree.count,
                childCount: children,
                ports: agentPorts,
                wallSeconds: wall,
                memoryPeak: state.peak,
                memoryGrowthMBPerMinute: growthPerMinute,
                cpuHighSeconds: state.highSince.map { now.timeIntervalSince($0) } ?? 0,
                memoryTrend: state.memoryTrend,
                cpuTrend: state.cpuTrend,
                protected: isProtected,
                cpuSeconds: state.cpuSeconds,
                idleSeconds: idleSeconds,
                lastActive: state.lastActive
            ))
        }

        states = states.filter { seen.contains($0.key) }
        return results.sorted { $0.score > $1.score }
    }

    func pause(_ pid: Int32) {
        guard pid > 0 else { return }
        guard kill(pid, SIGSTOP) == 0 else { return }
        pausedPIDs.insert(pid)
        states[pid]?.paused = true
    }

    func resume(_ pid: Int32) {
        guard pid > 0 else { return }
        guard kill(pid, SIGCONT) == 0 else { return }
        pausedPIDs.remove(pid)
        states[pid]?.paused = false
    }

    func protect(_ project: String, _ value: Bool) {
        if value { protectedProjects.insert(project) } else { protectedProjects.remove(project) }
        UserDefaults.standard.set(Array(protectedProjects), forKey: "protectedAgentProjects")
    }

    var protectedList: [String] { Array(protectedProjects).sorted() }
}

extension AgentHealth {
    var memoryBudgetGB: Double { max(1, UserDefaults.standard.object(forKey: "agentMemoryLimitGB") as? Double ?? 8) }
    var cpuBudgetMinutes: Double { max(1, UserDefaults.standard.object(forKey: "agentCPUMinutesLimit") as? Double ?? 120) }
    var wallBudgetHours: Double { max(1, UserDefaults.standard.object(forKey: "agentWallHoursLimit") as? Double ?? 6) }
}
