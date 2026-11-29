import Foundation

/// Collects one coherent snapshot of the machine. Sampling runs away from the
/// main actor; the UI only receives immutable values.
actor SystemSampler {
    private let cpuReader = CPUReader()
    private let memoryReader = MemoryReader()
    private let diskReader = DiskReader()
    private let networkReader = NetworkReader()
    private let gpuReader = GPUReader()
    private let batteryReader = BatteryReader()
    private let smcReader = SMCReader()
    private let processReader = ProcessReader()
    private let portsReader = PortsReader()
    private let agentsReader = AgentsReader()
    private let tokenReader = TokenReader()
    private let tokenUsage = TokenUsageStore()
    private let cacheGuard = CacheGuardReader()
    private let orphanDetector = OrphanDetector()
    private let quotaPacer = QuotaPacer()
    private let chargeback = ChargebackStore()
    private let watchdog = AgentWatchdog()
    private let ledger = ProjectLedger()
    private let securityAuditor = SecurityAuditor()
    private let selfReader = SelfReader()
    private var lastSample: Date?
    private var exposureCache: (date: Date, report: ExposureReport)?

    private var hardware: HardwareInfo?
    private var cpuAverage: [Double] = []
    private var agentUsageCache: (date: Date, value: [AgentUsage])?

    func currentHardware() -> HardwareInfo {
        if let hardware { return hardware }
        let value = HostInfo.hardware()
        hardware = value
        return value
    }

    func sample() -> MetricSnapshot {
        let started = Date()
        let hardware = currentHardware()
        var snapshot = MetricSnapshot(timestamp: started, hardware: hardware)

        let cpu = cpuReader.read()
        let loads = cpuReader.loadAverage()
        cpuAverage.append(cpu.total)
        if cpuAverage.count > 900 { cpuAverage.removeFirst(cpuAverage.count - 900) }
        snapshot.cpu = CPUSnapshot(
            total: cpu.total,
            user: cpu.user,
            system: cpu.system,
            idle: cpu.idle,
            perCore: cpu.cores,
            load1: loads.0,
            load5: loads.1,
            load15: loads.2,
            averageToday: cpuAverage.isEmpty ? cpu.total : cpuAverage.reduce(0, +) / Double(cpuAverage.count)
        )

        let memory = memoryReader.read()
        snapshot.memory = MemorySnapshot(
            total: memory.total,
            app: memory.app,
            wired: memory.wired,
            compressed: memory.compressed,
            cached: memory.cached,
            free: memory.free,
            swapUsed: memory.swapUsed,
            swapTotal: memory.swapTotal,
            pressure: memory.pressure
        )

        let volumes = diskReader.volumes()
        let disk = diskReader.read()
        let primaryVolume = volumes.first(where: \.isInternal) ?? volumes.first
        snapshot.disk = DiskSnapshot(
            total: primaryVolume?.total ?? 0,
            free: primaryVolume?.free ?? 0,
            readBps: disk.readBps,
            writeBps: disk.writeBps,
            volumes: volumes,
            writtenSession: disk.writtenSession
        )

        let network = networkReader.read()
        snapshot.network = NetworkSnapshot(
            downBps: network.down,
            upBps: network.up,
            sessionDown: network.sessionDown,
            sessionUp: network.sessionUp,
            interfaceName: networkReader.wifiInterfaceName() == network.primary ? "Wi-Fi" : network.primary,
            ssid: networkReader.wifiName(),
            interfaces: network.interfaces
        )

        snapshot.gpu = gpuReader.read(chip: hardware.chip)
        snapshot.battery = batteryReader.read()
        snapshot.sensors = smcReader.read()

        let processReading = processReader.read()
        snapshot.processes = processReading.processes
        snapshot.apps = processReading.apps
        snapshot.workingDirectories = processReading.workingDirectories
        snapshot.ports = portsReader.read(workingDirectories: processReading.workingDirectories)
        snapshot.agents = agentsReader.sessions(processes: processReading.processes, workingDirectories: processReading.workingDirectories)

        let elapsed = lastSample.map { max(0.2, started.timeIntervalSince($0)) } ?? 1
        lastSample = started
        snapshot.agentHealth = watchdog.evaluate(
            agents: snapshot.agents,
            processes: snapshot.processes,
            ports: snapshot.ports,
            swapUsed: snapshot.memory.swapUsed,
            now: started,
            interval: elapsed
        )
        snapshot.projects = ledger.evaluate(
            ports: snapshot.ports,
            agents: snapshot.agents,
            processes: snapshot.processes,
            now: started,
            interval: elapsed
        )
        snapshot.selfUsage = selfReader.read()

        // The exposure audit reads config files, checks signatures and scans
        // transcripts, so it runs at most every five minutes.
        if let cache = exposureCache, started.timeIntervalSince(cache.date) < 300 {
            snapshot.exposure = cache.report
        } else {
            let report = securityAuditor.audit(
                agents: snapshot.agents,
                ports: snapshot.ports,
                processes: snapshot.processes,
                now: started
            )
            exposureCache = (started, report)
            snapshot.exposure = report
        }

        let tokenLedger = tokenReader.ledger(now: started)
        tokenUsage.merge(tokenLedger.points, now: started)
        snapshot.tokenSessions = tokenLedger.sessions
        snapshot.tokenTotals = tokenLedger.totals
        snapshot.tokenDays = tokenUsage.dailyTotals(days: 7, now: started)
        attachProjectTokens(to: &snapshot)
        attachTokens(to: &snapshot, now: started)
        let fallbackTTL = max(1, UserDefaults.standard.object(forKey: "cacheFallbackTTLMinutes") as? Double ?? 5) * 60
        snapshot.cacheSessions = cacheGuard.scan(now: started, fallbackTTL: fallbackTTL)
        attachCache(to: &snapshot)
        snapshot.orphanGroups = orphanDetector.detect(
            processes: snapshot.processes,
            agents: snapshot.agentHealth,
            ports: snapshot.ports,
            now: started
        )
        snapshot.quota = quotaPacer.evaluate(
            snapshot: snapshot,
            points: tokenUsage.series(since: started.addingTimeInterval(-8 * 86_400)),
            now: started
        )
        snapshot.chargebackDays = chargeback.ingest(snapshot: snapshot, now: started)

        let now = Date()
        if !tokenLedger.sessions.isEmpty {
            snapshot.agentUsage = usageFromLedger(tokenLedger.totals, live: snapshot.agents)
            agentUsageCache = (now, snapshot.agentUsage)
        } else if let cache = agentUsageCache, now.timeIntervalSince(cache.date) < 90 {
            snapshot.agentUsage = cache.value
        } else {
            let value = agentsReader.usage(sessions: snapshot.agents)
            agentUsageCache = (now, value)
            snapshot.agentUsage = value
        }

        snapshot.alerts = makeAlerts(snapshot)
        return snapshot
    }

    // MARK: - Token attribution

    private func attachProjectTokens(to snapshot: inout MetricSnapshot) {
        guard !snapshot.tokenSessions.isEmpty else { return }
        for index in snapshot.projects.indices {
            let name = snapshot.projects[index].name
            let matches = snapshot.tokenSessions.filter { $0.project == name }
            guard !matches.isEmpty else { continue }
            snapshot.projects[index].agentTokens = matches.map(\.tokens.total).reduce(0, +)
            snapshot.projects[index].agentCost = matches.map(\.dailyCost).reduce(0, +)
        }
    }

    private func attachTokens(to snapshot: inout MetricSnapshot, now: Date) {
        let attributed = tokenReader.attribute(snapshot.agents, to: snapshot.tokenSessions)
        guard !attributed.isEmpty else { return }

        let sessionLimit = max(0, UserDefaults.standard.object(forKey: "agentSessionDollarLimit") as? Double ?? 10)
        let dailyLimit = max(0, UserDefaults.standard.object(forKey: "agentDailyDollarLimit") as? Double ?? 50)
        let agentCosts = snapshot.tokenTotals.costByAgent

        for index in snapshot.agentHealth.indices {
            let pid = snapshot.agentHealth[index].pid
            guard let session = attributed[pid] else { continue }

            let agentCost = agentCosts[session.agent] ?? session.dailyCost
            let useSessionBudget = sessionLimit > 0
            let budget = useSessionBudget ? sessionLimit : dailyLimit
            let spent = useSessionBudget ? session.dailyCost : agentCost
            let fraction = budget > 0 ? spent / budget : 0
            let breach = budget > 0 && fraction >= 1
            let warn = budget > 0 && fraction >= 0.8

            snapshot.agentHealth[index].token = AgentTokenSlice(
                sessionID: session.id,
                model: session.modelLabel,
                tokens: session.tokens,
                dailyCost: session.dailyCost,
                sessionCost: session.sessionCost,
                burnTokensPerMinute: session.burnTokensPerMinute,
                burnUSDPerHour: session.burnUSDPerHour,
                cacheHit: session.tokens.cacheHit,
                budgetUSD: budget,
                budgetFraction: fraction,
                breach: breach,
                warn: warn,
                lastTurn: session.updated
            )

            if breach || warn {
                let label = spendLabel(spent)
                let reason = breach
                    ? "Spend \(label) over \(Fmt.money(budget)) budget"
                    : "\(Int(fraction * 100))% of \(Fmt.money(budget)) budget"
                if snapshot.agentHealth[index].reasons == ["Comfortable"] {
                    snapshot.agentHealth[index].reasons.removeAll()
                }
                snapshot.agentHealth[index].reasons.insert(reason, at: 0)
                snapshot.agentHealth[index].reasons = Array(snapshot.agentHealth[index].reasons.prefix(3))
            }

            let status = snapshot.agentHealth[index].status
            if status != .paused && status != .protected {
                if breach {
                    snapshot.agentHealth[index].status = .runaway
                    snapshot.agentHealth[index].score = max(snapshot.agentHealth[index].score, 60)
                } else if warn && status == .normal {
                    snapshot.agentHealth[index].status = .watch
                    snapshot.agentHealth[index].score = max(snapshot.agentHealth[index].score, 30)
                }
            }
        }
    }

    private func spendLabel(_ value: Double) -> String {
        value < 0.01 ? "<$0.01" : String(format: "$%.2f", value)
    }

    /// Join the cache ledger to the live agent card by the CLI's session id.
    /// Log-only sessions stay in `snapshot.cacheSessions` and are still shown
    /// in the main window, but they cannot be resumed because no process is live.
    private func attachCache(to snapshot: inout MetricSnapshot) {
        guard !snapshot.cacheSessions.isEmpty else { return }
        let byID = Dictionary(snapshot.cacheSessions.map { ($0.id, $0) }, uniquingKeysWith: { first, second in
            first.lastTurn > second.lastTurn ? first : second
        })
        for index in snapshot.agentHealth.indices {
            guard let sessionID = snapshot.agentHealth[index].token?.sessionID,
                  let cache = byID[sessionID]
            else { continue }
            snapshot.agentHealth[index].cache = cache
        }
    }

    private func usageFromLedger(_ totals: TokenTotals, live: [AgentSession]) -> [AgentUsage] {
        let order = ["claude", "codex", "cursor", "gemini", "opencode", "aider", "copilot", "goose"]
        let display = [
            "claude": "Claude", "codex": "Codex", "cursor": "Cursor", "gemini": "Gemini",
            "opencode": "OpenCode", "aider": "Aider", "copilot": "Copilot", "goose": "Goose"
        ]
        var rows: [AgentUsage] = []
        for key in order {
            guard let tokens = totals.byAgent[key], tokens.total > 0 else { continue }
            let count = live.filter { Self.family(for: $0.agent) == key }.count
            rows.append(AgentUsage(
                agent: display[key] ?? key.capitalized,
                sessions: count,
                tokensToday: tokens.total,
                plan: nil,
                limitNote: nil,
                resets: nil,
                costToday: totals.costByAgent[key] ?? 0,
                cacheHit: tokens.cacheHit
            ))
        }
        return rows
    }

    private static func family(for display: String) -> String {
        switch display.lowercased() {
        case "claude": "claude"
        case "codex": "codex"
        case "cursor": "cursor"
        case "gemini": "gemini"
        case "opencode": "opencode"
        case "aider": "aider"
        case "copilot": "copilot"
        case "goose": "goose"
        default: display.lowercased()
        }
    }

    func pauseAgent(_ pid: Int32) { watchdog.pause(pid) }
    func resumeAgent(_ pid: Int32) { watchdog.resume(pid) }

    func stopAgent(_ pid: Int32, force: Bool) {
        guard pid > 0 else { return }
        kill(pid, force ? SIGKILL : SIGTERM)
    }

    func pausePIDs(_ pids: [Int32]) {
        for pid in pids where pid > 0 { kill(pid, SIGSTOP) }
    }

    func resumePIDs(_ pids: [Int32]) {
        for pid in pids where pid > 0 { kill(pid, SIGCONT) }
    }

    func stopPIDs(_ pids: [Int32], force: Bool) {
        for pid in pids where pid > 0 { kill(pid, force ? SIGKILL : SIGTERM) }
    }

    func protectProject(_ project: String, _ value: Bool) {
        watchdog.protect(project, value)
    }

    private func makeAlerts(_ snapshot: MetricSnapshot) -> [AlertNotice] {
        var alerts: [AlertNotice] = []

        for app in snapshot.apps.prefix(4) where app.cpu > 55 {
            alerts.append(AlertNotice(
                title: "\(app.name) is keeping the CPU busy",
                detail: "\(Fmt.percent(app.cpu, decimals: 0)) across \(app.processCount) processes.",
                severity: .warning,
                symbol: "exclamationmark.triangle.fill"
            ))
        }

        let dailyLimit = UserDefaults.standard.object(forKey: "agentDailyDollarLimit") as? Double ?? 50
        if dailyLimit > 0, snapshot.tokenTotals.cost >= dailyLimit {
            alerts.append(AlertNotice(
                title: "Daily agent budget reached",
                detail: "\(Fmt.money(snapshot.tokenTotals.cost)) of \(Fmt.money(dailyLimit)) across \(snapshot.tokenTotals.sessions) sessions.",
                severity: .critical,
                symbol: "dollarsign.circle.fill"
            ))
        }

        for agent in snapshot.agentHealth {
            if let token = agent.token, token.breach {
                alerts.append(AlertNotice(
                    title: "\(agent.agent) hit its token budget",
                    detail: "\(Fmt.money(token.dailyCost)) of \(Fmt.money(token.budgetUSD)) today · \(agent.project ?? "no project")",
                    severity: .critical,
                    symbol: "dollarsign.circle.fill"
                ))
            }
        }

        for agent in snapshot.agentHealth where agent.status == .runaway {
            alerts.append(AlertNotice(
                title: "\(agent.agent) session looks runaway",
                detail: agent.reasons.joined(separator: " · "),
                severity: .critical,
                symbol: "exclamationmark.octagon.fill"
            ))
        }

        let quietEnabled = UserDefaults.standard.object(forKey: "quietAlertEnabled") as? Bool ?? true
        let quietMinutes = max(1, UserDefaults.standard.object(forKey: "quietAlertMinutes") as? Double ?? 10)
        if quietEnabled,
           let quiet = snapshot.agentHealth
            .filter({ $0.isQuiet(now: snapshot.timestamp, thresholdMinutes: quietMinutes) })
            .max(by: { $0.quietSeconds(now: snapshot.timestamp) < $1.quietSeconds(now: snapshot.timestamp) }) {
            let quietFor = quiet.quietSeconds(now: snapshot.timestamp)
            alerts.append(AlertNotice(
                title: "\(quiet.agent) has been quiet for \(Fmt.duration(quietFor))",
                detail: "\(quiet.project ?? "No project") · live process, no CPU or token output. Hold or stop it if it is stalled.",
                severity: .info,
                symbol: "moon.zzz.fill"
            ))
        }

        let cacheWarnMinutes = max(1, UserDefaults.standard.object(forKey: "cacheWarnMinutes") as? Double ?? 2)
        if let cache = snapshot.cacheSessions
            .filter({ $0.secondsRemaining > 0 && $0.secondsRemaining <= cacheWarnMinutes * 60 })
            .min(by: { $0.secondsRemaining < $1.secondsRemaining }) {
            alerts.append(AlertNotice(
                title: "Prompt cache expires in \(Fmt.duration(cache.secondsRemaining))",
                detail: "\(cache.title) · \(Fmt.compactCount(cache.cachedPrefixTokens)) tokens cached · run /compact",
                severity: .warning,
                symbol: "timer"
            ))
        }
        if let cache = snapshot.cacheSessions.first(where: \.invalidationSuspected) {
            alerts.append(AlertNotice(
                title: "Cache prefix is not being reused",
                detail: "\(cache.title) · \(Int(cache.cacheReadRatio * 100))% cache reads across \(cache.recentTurns) turns",
                severity: .warning,
                symbol: "arrow.triangle.2.circlepath"
            ))
        }

        let quota = snapshot.quota
        if let eta = quota.timeToWall, eta < 1800 {
            let window = quota.nearestWindow
            alerts.append(AlertNotice(
                title: "Quota wall in \(Fmt.cacheCountdown(eta))",
                detail: "\(quota.plan.rawValue) · \(window.map { "\(Fmt.compactCount($0.usedTokens)) of \(Fmt.compactCount($0.capTokens)) tokens" } ?? "local cap") · local estimate",
                severity: eta < 600 ? .critical : .warning,
                symbol: "gauge.with.needle"
            ))
        }
        if quota.anomaly {
            alerts.append(AlertNotice(
                title: "Token burn spiked",
                detail: "\(quota.plan.rawValue) · \(String(format: "%.1f", quota.anomalyRatio))x the 15-minute average",
                severity: .warning,
                symbol: "flame"
            ))
        }

        if snapshot.memory.pressure.isElevated {
            alerts.append(AlertNotice(
                title: "Memory pressure is \(snapshot.memory.pressure.rawValue.lowercased())",
                detail: "\(Fmt.bytesShort(snapshot.memory.used)) of \(Fmt.bytesShort(snapshot.memory.total)) in use.",
                severity: .critical,
                symbol: "memorychip.fill"
            ))
        }

        let swapGuard = UserDefaults.standard.object(forKey: "autoSwapGuard") as? Bool ?? true
        let swapLimitGB = max(1, UserDefaults.standard.object(forKey: "autoSwapGB") as? Double ?? 8)
        if swapGuard, Double(snapshot.memory.swapUsed) >= swapLimitGB * 1_073_741_824 {
            alerts.append(AlertNotice(
                title: "Swap pressure guard is armed",
                detail: "\(Fmt.memCompact(snapshot.memory.swapUsed)) swap used, over the \(Int(swapLimitGB)) GB policy. Loadhold parks the least-recently-used idle agent tree.",
                severity: .warning,
                symbol: "memorychip"
            ))
        }

        let idlePorts = snapshot.ports.filter { $0.process == "node" || $0.process == "python" || $0.process == "bun" || $0.process == "deno" }
        if idlePorts.count >= 3 {
            let ports = idlePorts.prefix(4).map { String($0.port) }.joined(separator: ", ")
            alerts.append(AlertNotice(
                title: "\(idlePorts.count) dev servers are listening",
                detail: "Ports \(ports). Check the Developer tab before you stop them.",
                severity: .info,
                symbol: "bolt.horizontal.circle.fill"
            ))
        }

        if snapshot.disk.free > 0, Double(snapshot.disk.free) / Double(max(1, snapshot.disk.total)) < 0.08 {
            alerts.append(AlertNotice(
                title: "Startup disk is almost full",
                detail: "\(Fmt.bytesShort(snapshot.disk.free)) free of \(Fmt.bytesShort(snapshot.disk.total)).",
                severity: .warning,
                symbol: "internaldrive.fill"
            ))
        }

        if let hottest = snapshot.sensors.hottest, hottest.celsius > 90 {
            alerts.append(AlertNotice(
                title: "The Mac is running hot",
                detail: "\(hottest.name) is at \(Int(hottest.celsius))°C.",
                severity: .warning,
                symbol: "thermometer.high"
            ))
        }

        return Array(alerts.prefix(4))
    }

    // MARK: - On-demand developer data

    func homebrew() -> [BrewPackage] {
        guard let output = Shell.run("/opt/homebrew/bin/brew", ["list", "--versions"], timeout: 25)
                ?? Shell.run("/usr/local/bin/brew", ["list", "--versions"], timeout: 25)
        else { return [] }
        return output.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: " ", omittingEmptySubsequences: true)
            guard let name = parts.first.map(String.init) else { return nil }
            return BrewPackage(name: name, version: parts.dropFirst().joined(separator: " "))
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func dockerContainers() -> [DockerContainer] {
        guard let output = Shell.run("/usr/local/bin/docker", ["ps", "--format", "{{json .}}"], timeout: 12)
                ?? Shell.run("/opt/homebrew/bin/docker", ["ps", "--format", "{{json .}}"], timeout: 12)
        else { return [] }
        return output.split(separator: "\n").compactMap { line in
            guard let data = line.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
            return DockerContainer(
                id: object["ID"] as? String ?? UUID().uuidString,
                name: object["Names"] as? String ?? "container",
                image: object["Image"] as? String ?? "",
                status: object["Status"] as? String ?? "",
                ports: object["Ports"] as? String ?? ""
            )
        }
    }

    func bluetoothDevices() -> [BluetoothDevice] {
        guard let output = Shell.run("/usr/sbin/system_profiler", ["SPBluetoothDataType", "-json", "-detailLevel", "mini"], timeout: 15),
              let data = output.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let bluetooth = root["SPBluetoothDataType"] as? [[String: Any]],
              let first = bluetooth.first
        else { return [] }

        var devices: [BluetoothDevice] = []
        for key in ["device_connected", "device_not_connected"] {
            guard let entries = first[key] as? [[String: Any]] else { continue }
            for entry in entries {
                for (name, value) in entry {
                    let info = value as? [String: Any] ?? [:]
                    let battery = (info["device_batteryLevel"] as? String) ?? (info["device_batteryLevelCase"] as? String)
                    devices.append(BluetoothDevice(
                        name: name,
                        battery: battery,
                        connected: key == "device_connected",
                        kind: info["device_type"] as? String ?? ""
                    ))
                }
            }
        }
        return devices.sorted { ($0.connected ? 0 : 1, $0.name) < ($1.connected ? 0 : 1, $1.name) }
    }

    func openFiles(on volume: String) -> [OpenFile] {
        guard let output = Shell.run("/usr/sbin/lsof", ["+c", "0", "+D", volume], timeout: 18) else { return [] }
        var results: [OpenFile] = []
        for line in output.split(separator: "\n").dropFirst() {
            let parts = line.split(separator: " ", omittingEmptySubsequences: true)
            guard parts.count >= 9 else { continue }
            results.append(OpenFile(
                process: String(parts[0]),
                pid: Int32(parts[1]) ?? 0,
                user: String(parts[2]),
                path: parts[8...].joined(separator: " ")
            ))
        }
        return Array(results.prefix(300))
    }
}

// MARK: - Developer models

struct BrewPackage: Identifiable, Sendable, Equatable {
    var name: String
    var version: String
    var id: String { name }
}

struct DockerContainer: Identifiable, Sendable, Equatable {
    var id: String
    var name: String
    var image: String
    var status: String
    var ports: String
}

struct BluetoothDevice: Identifiable, Sendable, Equatable {
    var name: String
    var battery: String?
    var connected: Bool
    var kind: String
    var id: String { name }
}

struct OpenFile: Identifiable, Sendable, Equatable {
    var process: String
    var pid: Int32
    var user: String
    var path: String
    var id: String { "\(pid)-\(path)" }
}
