import Foundation

enum SnapshotExporter {
    static func json(_ snapshot: MetricSnapshot, pretty: Bool = true) -> String {
        let payload = Payload(snapshot)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
        guard let data = try? encoder.encode(payload) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private struct Payload: Encodable {
        let timestamp: Date
        let hardware: Hardware
        let cpu: CPU
        let memory: Memory
        let disk: Disk
        let network: Network
        let gpu: GPU
        let battery: Battery
        let sensors: Sensors
        let apps: [App]
        let ports: [Port]
        let agents: [GuardAgent]
        let projects: [Project]
        let tokens: TokenBlock
        let cache: [CacheGuard]
        let orphans: [Orphan]
        let quota: Quota
        let chargeback: [ChargebackDayExport]
        let selfUsage: SelfUse

        init(_ s: MetricSnapshot) {
            timestamp = s.timestamp
            hardware = Hardware(model: s.hardware.model, chip: s.hardware.chip, cores: s.hardware.cores, memoryBytes: s.hardware.memoryBytes, os: s.hardware.osVersion, uptime: s.hardware.uptime)
            cpu = CPU(total: s.cpu.total, user: s.cpu.user, system: s.cpu.system, perCore: s.cpu.perCore, load: [s.cpu.load1, s.cpu.load5, s.cpu.load15])
            memory = Memory(total: s.memory.total, used: s.memory.used, app: s.memory.app, wired: s.memory.wired, compressed: s.memory.compressed, cached: s.memory.cached, free: s.memory.free, swapUsed: s.memory.swapUsed, pressure: s.memory.pressure.rawValue)
            disk = Disk(total: s.disk.total, free: s.disk.free, readBps: s.disk.readBps, writeBps: s.disk.writeBps, volumes: s.disk.volumes.map { Volume(name: $0.name, total: $0.total, free: $0.free) })
            network = Network(downBps: s.network.downBps, upBps: s.network.upBps, interface: s.network.interfaceName, ssid: s.network.ssid, sessionDown: s.network.sessionDown, sessionUp: s.network.sessionUp)
            gpu = GPU(name: s.gpu.name, utilization: s.gpu.utilization, memoryUsed: s.gpu.memoryUsed)
            battery = Battery(present: s.battery.isPresent, charging: s.battery.isCharging, onAC: s.battery.onAC, percent: s.battery.percent, watts: s.battery.powerWatts, health: s.battery.health, cycles: s.battery.cycles)
            sensors = Sensors(
                temperatures: s.sensors.readings.map { Temperature(name: $0.name, celsius: $0.celsius) },
                fans: s.sensors.fans.map { Fan(rpm: $0.rpm, min: $0.minRPM, max: $0.maxRPM) }
            )
            apps = s.apps.prefix(20).map { App(name: $0.name, cpu: $0.cpu, memory: $0.memory, diskRead: $0.diskRead, diskWrite: $0.diskWrite, processes: $0.processCount) }
            ports = s.ports.map { Port(port: $0.port, pid: $0.pid, process: $0.process, project: $0.project, openToNetwork: $0.isPublic) }
            agents = s.agentHealth.map { GuardAgent(pid: $0.pid, agent: $0.agent, project: $0.project, status: $0.status.rawValue, score: $0.score, cpu: $0.cpu, memory: $0.memory, processes: $0.processCount, children: $0.childCount, wallSeconds: $0.wallSeconds, memoryPeak: $0.memoryPeak, growthMBPerMinute: $0.memoryGrowthMBPerMinute, reasons: $0.reasons, ports: $0.ports.map(\.port), tokens: $0.token?.tokens.total, cost: $0.token?.sessionCost, model: $0.token?.model, idleSeconds: $0.idleSeconds, cacheSeconds: $0.cache?.secondsRemaining) }
            projects = s.projects.map { Project(name: $0.name, cpu: $0.cpu, memory: $0.memory, energyWatts: $0.energyWatts, energyWh: $0.energyWh, cost: $0.cost, processes: $0.processCount, agents: $0.agentCount, ports: $0.ports.map(\.port), idleSeconds: $0.idleSeconds, agentTokens: $0.agentTokens, agentCost: $0.agentCost) }
            tokens = TokenBlock(
                total: s.tokenTotals.tokens.total,
                input: s.tokenTotals.tokens.input,
                output: s.tokenTotals.tokens.output,
                cacheRead: s.tokenTotals.tokens.cacheRead,
                cacheWrite: s.tokenTotals.tokens.cacheWrite,
                sessions: s.tokenTotals.sessions,
                costUSD: s.tokenTotals.cost,
                cacheHit: s.tokenTotals.cacheHit,
                byAgent: Dictionary(uniqueKeysWithValues: s.tokenTotals.costByAgent.map { key, cost in
                    (key, TokenUse(cost: cost, tokens: s.tokenTotals.byAgent[key]?.total ?? 0))
                })
            )
            cache = s.cacheSessions.map {
                CacheGuard(
                    id: $0.id,
                    agent: $0.agent,
                    project: $0.project,
                    model: $0.model,
                    ttlSeconds: $0.ttlSeconds,
                    expiresIn: $0.secondsRemaining,
                    cachedPrefixTokens: $0.cachedPrefixTokens,
                    cacheReadRatio: $0.cacheReadRatio,
                    invalidationSuspected: $0.invalidationSuspected,
                    ttlSource: $0.ttlSource.rawValue
                )
            }
            orphans = s.orphanGroups.map {
                Orphan(name: $0.name, pid: $0.root.pid, processes: $0.processes.count, memory: $0.memory, cpu: $0.cpu, detachedSeconds: $0.idleSeconds, ports: $0.ports.map(\.port))
            }
            quota = Quota(
                plan: s.quota.plan.rawValue,
                fiveHourUsed: s.quota.fiveHour.usedTokens,
                fiveHourCap: s.quota.fiveHour.capTokens,
                fiveHourEta: s.quota.fiveHour.timeToWall,
                weeklyUsed: s.quota.weekly.usedTokens,
                weeklyCap: s.quota.weekly.capTokens,
                weeklyEta: s.quota.weekly.timeToWall,
                timeToWall: s.quota.timeToWall,
                anomaly: s.quota.anomaly,
                anomalyRatio: s.quota.anomalyRatio
            )
            chargeback = s.chargebackDays.map { day in
                ChargebackDayExport(
                    date: day.date,
                    projects: day.projects.map {
                        ChargebackProject(name: $0.name, agentTokens: $0.agentTokens, agentCost: $0.agentCost, energyWh: $0.energyWh, energyCost: $0.energyCost, agentHours: $0.agentHours, processes: $0.processes)
                    }
                )
            }
            selfUsage = SelfUse(cpu: s.selfUsage.cpu, memory: s.selfUsage.memory)
        }
    }

    private struct Hardware: Encodable { let model, chip: String; let cores: Int; let memoryBytes: UInt64; let os: String; let uptime: TimeInterval }
    private struct CPU: Encodable { let total, user, system: Double; let perCore: [Double]; let load: [Double] }
    private struct Memory: Encodable { let total, used, app, wired, compressed, cached, free, swapUsed: UInt64; let pressure: String }
    private struct Volume: Encodable { let name: String; let total, free: UInt64 }
    private struct Disk: Encodable { let total, free: UInt64; let readBps, writeBps: Double; let volumes: [Volume] }
    private struct Network: Encodable { let downBps, upBps: Double; let interface: String; let ssid: String?; let sessionDown, sessionUp: UInt64 }
    private struct GPU: Encodable { let name: String; let utilization: Double; let memoryUsed: UInt64 }
    private struct Battery: Encodable { let present, charging, onAC: Bool; let percent, watts, health: Double; let cycles: Int }
    private struct Temperature: Encodable { let name: String; let celsius: Double }
    private struct Fan: Encodable { let rpm, min, max: Double }
    private struct Sensors: Encodable { let temperatures: [Temperature]; let fans: [Fan] }
    private struct App: Encodable { let name: String; let cpu: Double; let memory: UInt64; let diskRead, diskWrite: Double; let processes: Int }
    private struct Port: Encodable { let port: Int; let pid: Int32; let process: String; let project: String?; let openToNetwork: Bool }
    private struct GuardAgent: Encodable {
        let pid: Int32; let agent: String; let project: String?; let status: String; let score: Int
        let cpu: Double; let memory: UInt64; let processes: Int; let children: Int; let wallSeconds: Double
        let memoryPeak: UInt64; let growthMBPerMinute: Double; let reasons: [String]; let ports: [Int]
        let tokens: Int?; let cost: Double?; let model: String?; let idleSeconds: Double; let cacheSeconds: TimeInterval?
    }
    private struct Project: Encodable {
        let name: String; let cpu: Double; let memory: UInt64; let energyWatts: Double; let energyWh: Double
        let cost: Double; let processes: Int; let agents: Int; let ports: [Int]; let idleSeconds: Double
        let agentTokens: Int; let agentCost: Double
    }
    private struct TokenUse: Encodable { let cost: Double; let tokens: Int }
    private struct TokenBlock: Encodable {
        let total, input, output, cacheRead, cacheWrite, sessions: Int
        let costUSD, cacheHit: Double
        let byAgent: [String: TokenUse]
    }
    private struct CacheGuard: Encodable {
        let id, agent: String; let project: String?; let model: String
        let ttlSeconds: TimeInterval; let expiresIn: TimeInterval; let cachedPrefixTokens: Int
        let cacheReadRatio: Double; let invalidationSuspected: Bool; let ttlSource: String
    }
    private struct Orphan: Encodable {
        let name: String; let pid: Int32; let processes: Int; let memory: UInt64; let cpu: Double
        let detachedSeconds: TimeInterval; let ports: [Int]
    }
    private struct Quota: Encodable {
        let plan: String
        let fiveHourUsed, fiveHourCap: Int; let fiveHourEta: TimeInterval?
        let weeklyUsed, weeklyCap: Int; let weeklyEta: TimeInterval?
        let timeToWall: TimeInterval?; let anomaly: Bool; let anomalyRatio: Double
    }
    private struct ChargebackDayExport: Encodable { let date: Date; let projects: [ChargebackProject] }
    private struct ChargebackProject: Encodable {
        let name: String; let agentTokens: Int; let agentCost: Double
        let energyWh: Double; let energyCost: Double; let agentHours: Double; let processes: Int
    }
    private struct SelfUse: Encodable { let cpu: Double; let memory: UInt64 }
}

