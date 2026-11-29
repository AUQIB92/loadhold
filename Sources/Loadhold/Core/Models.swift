import Foundation

// MARK: - Tabs

enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case overview, timeline, cpu, memory, disk, network, gpu, battery, fans, sound, bluetooth, developer, agents, tokens

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .timeline: "Timeline"
        case .cpu: "CPU"
        case .memory: "Memory"
        case .disk: "Disk"
        case .network: "Network"
        case .gpu: "GPU"
        case .battery: "Battery"
        case .fans: "Fans"
        case .sound: "Sound"
        case .bluetooth: "Bluetooth"
        case .developer: "Developer"
        case .agents: "Agents"
        case .tokens: "Tokens"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .timeline: "clock.arrow.circlepath"
        case .cpu: "cpu"
        case .memory: "memorychip"
        case .disk: "internaldrive"
        case .network: "network"
        case .gpu: "cpu.fill"
        case .battery: "battery.75percent"
        case .fans: "fan"
        case .sound: "speaker.wave.2"
        case .bluetooth: "dot.radiowaves.left.and.right"
        case .developer: "hammer"
        case .agents: "sparkles"
        case .tokens: "creditcard"
        }
    }

    var kind: MetricKind {
        switch self {
        case .overview: .cpu
        case .timeline: .memory
        case .cpu: .cpu
        case .memory: .memory
        case .disk: .disk
        case .network: .network
        case .gpu: .gpu
        case .battery: .battery
        case .fans: .fans
        case .sound: .sound
        case .bluetooth: .bluetooth
        case .developer: .projects
        case .agents: .agents
        case .tokens: .agents
        }
    }
}

enum MetricKind: String, Sendable {
    case cpu, memory, gpu, disk, network, neural, battery, agents, projects, fans, sound, bluetooth
}

// MARK: - Hardware

struct HardwareInfo: Sendable, Equatable {
    var model: String = "Mac"
    var chip: String = "Apple silicon"
    var cores: Int = 0
    var performanceCores: Int = 0
    var efficiencyCores: Int = 0
    var memoryBytes: UInt64 = 0
    var osVersion: String = ""
    var hostname: String = ""
    var uptime: TimeInterval = 0
    var architecture: String = "arm64"
}

// MARK: - CPU

struct CPUSnapshot: Sendable, Equatable {
    var total: Double = 0
    var user: Double = 0
    var system: Double = 0
    var idle: Double = 100
    var perCore: [Double] = []
    var load1: Double = 0
    var load5: Double = 0
    var load15: Double = 0
    var averageToday: Double = 0
}

// MARK: - Memory

struct AppUsage: Identifiable, Sendable, Equatable {
    var name: String
    var bundlePath: String?
    var cpu: Double
    var memory: UInt64
    var diskRead: Double = 0
    var diskWrite: Double = 0
    var processCount: Int
    var id: String { name }
}

struct MemorySnapshot: Sendable, Equatable {
    var total: UInt64 = 0
    var app: UInt64 = 0
    var wired: UInt64 = 0
    var compressed: UInt64 = 0
    var cached: UInt64 = 0
    var free: UInt64 = 0
    var swapUsed: UInt64 = 0
    var swapTotal: UInt64 = 0
    var pressure: MemoryPressure = .normal
    var apps: [AppUsage] = []

    var used: UInt64 { app &+ wired &+ compressed }
    var usedFraction: Double { total == 0 ? 0 : min(1, Double(used) / Double(total)) }
}

enum MemoryPressure: String, Sendable {
    case normal = "Normal", warning = "Warning", critical = "Critical", unknown = "—"

    var isElevated: Bool { self == .warning || self == .critical }
}

// MARK: - Disk

struct DiskVolume: Identifiable, Sendable, Equatable {
    var name: String
    var total: UInt64
    var free: UInt64
    var isInternal: Bool
    var id: String { name }
}

struct DiskSnapshot: Sendable, Equatable {
    var total: UInt64 = 0
    var free: UInt64 = 0
    var readBps: Double = 0
    var writeBps: Double = 0
    var volumes: [DiskVolume] = []
    var apps: [AppUsage] = []
    var writtenSession: UInt64 = 0

    var used: UInt64 { total > free ? total - free : 0 }
}

// MARK: - Network

struct NetworkInterface: Identifiable, Sendable, Equatable {
    var name: String
    var address: String
    var downBps: Double
    var upBps: Double
    var isPrimary: Bool
    var id: String { name }
}

struct NetworkSnapshot: Sendable, Equatable {
    var downBps: Double = 0
    var upBps: Double = 0
    var sessionDown: UInt64 = 0
    var sessionUp: UInt64 = 0
    var interfaceName: String = "—"
    var ssid: String?
    var interfaces: [NetworkInterface] = []
}

// MARK: - GPU

struct GPUSnapshot: Sendable, Equatable {
    var name: String = "Apple GPU"
    var utilization: Double = 0
    var memoryUsed: UInt64 = 0
    var rendererUtilization: Double = 0
    var tilerUtilization: Double = 0
}

// MARK: - Battery

struct BatterySnapshot: Sendable, Equatable {
    var percent: Double = 0
    var isCharging: Bool = false
    var onAC: Bool = true
    var minutesRemaining: Int?
    var powerWatts: Double = 0
    var health: Double = 0
    var cycles: Int = 0
    var temperature: Double = 0
    var isPresent: Bool = false
}

// MARK: - Sensors

struct TempReading: Identifiable, Sendable, Equatable {
    var name: String
    var celsius: Double
    var id: String { name }
}

struct FanReading: Identifiable, Sendable, Equatable {
    var index: Int
    var rpm: Double
    var minRPM: Double
    var maxRPM: Double
    var targetRPM: Double
    var id: Int { index }
}

struct SensorsSnapshot: Sendable, Equatable {
    var readings: [TempReading] = []
    var fans: [FanReading] = []
    var cpuTemp: Double?
    var gpuTemp: Double?

    var hottest: TempReading? {
        let thermal = readings.filter { $0.name != "Memory" }
        return (thermal.isEmpty ? readings : thermal).max(by: { $0.celsius < $1.celsius })
    }
}

// MARK: - Processes

struct SelfUsage: Sendable, Equatable {
    var cpu: Double = 0
    var memory: UInt64 = 0
}

enum AgentStatus: String, Sendable, Equatable {
    case normal = "Normal"
    case watch = "Watch"
    case runaway = "Runaway"
    case paused = "Paused"
    case protected = "Protected"

    var isProblem: Bool { self == .runaway || self == .watch }
}

struct AgentHealth: Identifiable, Sendable, Equatable {
    var pid: Int32
    var agent: String
    var project: String?
    var status: AgentStatus
    var score: Int
    var reasons: [String]
    var cpu: Double
    var memory: UInt64
    var diskRead: Double
    var diskWrite: Double
    var energyWatts: Double
    var processCount: Int
    var childCount: Int
    var ports: [PortInfo]
    var wallSeconds: Double
    var memoryPeak: UInt64
    var memoryGrowthMBPerMinute: Double
    var cpuHighSeconds: Double
    var memoryTrend: [Double]
    var cpuTrend: [Double]
    var protected: Bool
    var cpuSeconds: Double = 0
    /// Live token/cost attribution. Nil when the session has no readable log.
    var token: AgentTokenSlice? = nil
    /// Seconds since the process tree last showed CPU or file activity.
    var idleSeconds: Double = 0
    /// Last CPU/file activity, or the start of the current watch.
    var lastActive: Date = .distantPast
    /// Prompt-cache countdown attached from the CLI's own usage rows.
    var cache: CacheGuardSession? = nil

    var id: Int32 { pid }
}

extension AgentHealth {
    /// Time since the session last showed CPU, disk or token activity.
    /// A live process with no output is the "silent suspend" case users
    /// repeatedly describe: it is not runaway, but it is not working either.
    func quietSeconds(now: Date = Date()) -> TimeInterval {
        let last = max(lastActive, token?.lastTurn ?? .distantPast)
        guard last > .distantPast else { return max(0, idleSeconds) }
        return max(idleSeconds, now.timeIntervalSince(last))
    }

    func isQuiet(now: Date = Date(), thresholdMinutes: Double) -> Bool {
        guard status != .paused, status != .protected, status != .runaway else { return false }
        guard quietSeconds(now: now) >= max(1, thresholdMinutes) * 60 else { return false }
        if let token, token.burnTokensPerMinute > 1 { return false }
        return true
    }
}

// MARK: - Cache guard

enum CacheTTLSource: String, Sendable, Equatable {
    case logOneHour = "log 1h"
    case logFiveMinutes = "log 5m"
    case subagent = "subagent 5m"
    case fallback = "fallback"
}

/// One Claude Code session's prompt-cache state, read from the CLI's local
/// JSONL usage rows. `expiresAt` is deliberately an estimate: the CLI writes
/// the cache TTL hint, but Anthropic refreshes the entry on each use.
struct CacheGuardSession: Identifiable, Sendable, Equatable {
    var id: String
    var agent: String
    var project: String?
    var cwd: String?
    var model: String
    var lastTurn: Date
    var ttlSeconds: TimeInterval
    var expiresAt: Date
    var usage: TokenCounts
    var turns: Int
    var recentTurns: Int
    var cacheReadRatio: Double
    var invalidationSuspected: Bool
    var isSidechain: Bool
    var ttlSource: CacheTTLSource

    /// The prefix at risk if the cache goes cold: fresh input plus both cache
    /// classes. Output is not part of the reusable prefix.
    var cachedPrefixTokens: Int { usage.input + usage.cacheRead + usage.cacheWrite }
    var secondsRemaining: TimeInterval { expiresAt.timeIntervalSinceNow }
    var isExpired: Bool { expiresAt <= Date() }

    var title: String {
        if let project, !project.isEmpty { return project }
        if let cwd, !cwd.isEmpty { return URL(fileURLWithPath: cwd).lastPathComponent }
        return agent
    }
}

// MARK: - Orphans

struct OrphanGroup: Identifiable, Sendable, Equatable {
    var root: ProcessSample
    var processes: [ProcessSample]
    var ports: [PortInfo]
    var memory: UInt64
    var cpu: Double
    var idleSeconds: TimeInterval

    var id: Int32 { root.pid }
    var name: String { root.name }
}

struct ReclaimRecord: Codable, Sendable, Equatable {
    var date: Date
    var bytes: UInt64
    var processes: Int
}

struct ProjectSummary: Identifiable, Sendable, Equatable {
    var name: String
    var cpu: Double
    var memory: UInt64
    var diskRead: Double
    var diskWrite: Double
    var energyWatts: Double
    var energyWh: Double
    var cost: Double
    var processCount: Int
    var agentCount: Int
    var ports: [PortInfo]
    var idleSeconds: Double
    var lastActive: Date
    var agentTokens: Int = 0
    var agentCost: Double = 0

    var id: String { name }
}

struct ProcessSample: Identifiable, Sendable, Equatable {
    var pid: Int32
    var ppid: Int32
    var name: String
    var path: String
    var bundlePath: String?
    var cpu: Double
    var memory: UInt64
    var diskReadBps: Double = 0
    var diskWriteBps: Double = 0
    var energyWatts: Double = 0
    var threads: Int
    var startDate: Date
    var user: String
    var id: Int32 { pid }
}

struct PortInfo: Identifiable, Sendable, Equatable {
    var port: Int
    var pid: Int32
    var process: String
    var project: String?
    var address: String
    var isPublic: Bool
    var id: String { "\(port)-\(pid)-\(address)" }
}

struct AgentSession: Identifiable, Sendable, Equatable {
    var pid: Int32
    var agent: String
    var project: String?
    var directory: String? = nil
    var memory: UInt64
    var cpu: Double
    var startDate: Date
    var id: Int32 { pid }
}

struct AgentUsage: Identifiable, Sendable, Equatable {
    var agent: String
    var sessions: Int
    var tokensToday: Int
    var plan: String?
    var limitNote: String?
    var resets: String?
    var costToday: Double = 0
    var cacheHit: Double = 0
    var id: String { agent }
}

// MARK: - Alerts

struct AlertNotice: Identifiable, Sendable, Equatable {
    enum Severity: String, Sendable { case info, warning, critical }
    var id = UUID()
    var title: String
    var detail: String
    var severity: Severity
    var symbol: String
    var date = Date()
}

// MARK: - Snapshot

struct MetricSnapshot: Sendable, Equatable {
    var timestamp = Date()
    var hardware = HardwareInfo()
    var cpu = CPUSnapshot()
    var memory = MemorySnapshot()
    var disk = DiskSnapshot()
    var network = NetworkSnapshot()
    var gpu = GPUSnapshot()
    var battery = BatterySnapshot()
    var sensors = SensorsSnapshot()
    var processes: [ProcessSample] = []
    var apps: [AppUsage] = []
    var ports: [PortInfo] = []
    var workingDirectories: [Int32: String] = [:]
    var agentHealth: [AgentHealth] = []
    var projects: [ProjectSummary] = []
    var selfUsage = SelfUsage()
    var agents: [AgentSession] = []
    var agentUsage: [AgentUsage] = []
    var tokenSessions: [TokenSession] = []
    var tokenTotals = TokenTotals()
    var tokenDays: [TokenDayTotal] = []
    var tokenPointCoverage: TimeInterval = 0
    var cacheSessions: [CacheGuardSession] = []
    var orphanGroups: [OrphanGroup] = []
    var quota = QuotaPacerState()
    var chargebackDays: [ChargebackDay] = []
    var exposure = ExposureReport()
    var alerts: [AlertNotice] = []
}

// MARK: - History

struct HistoryPoint: Codable, Identifiable, Sendable, Equatable {
    var t: Date
    var cpu: Double
    var memory: Double
    var gpu: Double
    var diskRead: Double
    var diskWrite: Double
    var netDown: Double
    var netUp: Double
    var temp: Double
    var id: Date { t }
}

enum HistoryRange: String, CaseIterable, Identifiable, Sendable {
    case hour = "1h", day = "24h", week = "7d", month = "30d"
    var id: String { rawValue }
    var seconds: TimeInterval {
        switch self {
        case .hour: 3600
        case .day: 86_400
        case .week: 604_800
        case .month: 30 * 86_400
        }
    }
}

// MARK: - Demo data (used for headless renders and previews)

extension MetricSnapshot {
    static var demo: MetricSnapshot {
        var s = MetricSnapshot()
        s.timestamp = Date()
        s.hardware = HardwareInfo(
            model: "MacBook Pro", chip: "Apple M2 Max", cores: 12, performanceCores: 8,
            efficiencyCores: 4, memoryBytes: 64 << 30, osVersion: "macOS 27.0",
            hostname: "studio", uptime: 3 * 86_400 + 4 * 3600, architecture: "arm64"
        )
        s.cpu = CPUSnapshot(
            total: 27, user: 19, system: 8, idle: 73,
            perCore: [18, 12, 41, 7, 22, 9, 33, 15, 61, 5, 28, 11],
            load1: 3.41, load5: 2.98, load15: 2.71, averageToday: 36
        )
        s.memory = MemorySnapshot(
            total: 64 << 30, app: 22_150_000_000, wired: 5_670_000_000,
            compressed: 24_540_000_000, cached: 10_320_000_000, free: 11_370_000_000,
            swapUsed: 0, swapTotal: 2 << 30, pressure: .normal,
            apps: [
                AppUsage(name: "Google Chrome", bundlePath: "/Applications/Google Chrome.app", cpu: 18.2, memory: 20_590_000_000, diskRead: 121_000, diskWrite: 240_000, processCount: 96),
                AppUsage(name: "Visual Studio Code", bundlePath: "/Applications/Visual Studio Code.app", cpu: 6.4, memory: 8_170_000_000, diskRead: 44_000, diskWrite: 88_000, processCount: 63),
                AppUsage(name: "Terminal", bundlePath: "/Applications/Utilities/Terminal.app", cpu: 3.1, memory: 3_860_000_000, diskRead: 21_000, diskWrite: 63_000, processCount: 49),
                AppUsage(name: "Safari", bundlePath: "/Applications/Safari.app", cpu: 2.4, memory: 2_690_000_000, diskRead: 18_000, diskWrite: 31_000, processCount: 16),
                AppUsage(name: "Docker", bundlePath: "/Applications/Docker.app", cpu: 2.1, memory: 1_570_000_000, diskRead: 90_000, diskWrite: 340_000, processCount: 9),
                AppUsage(name: "Slack", bundlePath: "/Applications/Slack.app", cpu: 1.2, memory: 1_060_000_000, processCount: 13),
                AppUsage(name: "Figma", bundlePath: "/Applications/Figma.app", cpu: 35, memory: 912_000_000, processCount: 14),
                AppUsage(name: "Zoom", bundlePath: "/Applications/zoom.us.app", cpu: 0.8, memory: 640_000_000, processCount: 8)
            ]
        )
        s.processes = ProcessSample.demo
        s.apps = s.memory.apps
        s.disk = DiskSnapshot(
            total: 994_660_000_000, free: 479_720_000_000, readBps: 737_000, writeBps: 195_000,
            volumes: [
                DiskVolume(name: "Macintosh HD", total: 994_660_000_000, free: 479_720_000_000, isInternal: true),
                DiskVolume(name: "Backup", total: 2_000_000_000_000, free: 1_102_000_000_000, isInternal: false)
            ],
            apps: [
                AppUsage(name: "Photos", bundlePath: "/System/Applications/Photos.app", cpu: 0, memory: 620_000_000, diskRead: 121_000, diskWrite: 61_000, processCount: 6),
                AppUsage(name: "Google Chrome", bundlePath: "/Applications/Google Chrome.app", cpu: 18.2, memory: 20_590_000_000, diskRead: 0, diskWrite: 84_000, processCount: 96)
            ],
            writtenSession: 38_900_000_000
        )
        s.network = NetworkSnapshot(
            downBps: 12_000, upBps: 419_000, sessionDown: 4_400_000_000, sessionUp: 612_000_000,
            interfaceName: "Wi-Fi", ssid: "Studio",
            interfaces: [NetworkInterface(name: "en0", address: "192.168.1.42", downBps: 12_000, upBps: 419_000, isPrimary: true)]
        )
        s.gpu = GPUSnapshot(name: "Apple M2 Max", utilization: 60, memoryUsed: 1_690_000_000, rendererUtilization: 54, tilerUtilization: 22)
        s.battery = BatterySnapshot(percent: 64, isCharging: false, onAC: false, minutesRemaining: 166, powerWatts: 12.6, health: 76, cycles: 412, temperature: 31, isPresent: true)
        s.sensors = SensorsSnapshot(
            readings: [
                TempReading(name: "CPU Performance Core", celsius: 54),
                TempReading(name: "CPU Efficiency Core", celsius: 49),
                TempReading(name: "GPU", celsius: 47),
                TempReading(name: "SSD", celsius: 41),
                TempReading(name: "Wi-Fi", celsius: 39),
                TempReading(name: "Battery", celsius: 33),
                TempReading(name: "Airflow Left", celsius: 31),
                TempReading(name: "Airflow Right", celsius: 32)
            ],
            fans: [FanReading(index: 0, rpm: 1200, minRPM: 1200, maxRPM: 6400, targetRPM: 1200)],
            cpuTemp: 54, gpuTemp: 47
        )
        s.ports = [
            PortInfo(port: 3000, pid: 9101, process: "node", project: "storefront", address: "127.0.0.1", isPublic: false),
            PortInfo(port: 4321, pid: 8812, process: "node", project: "marketing-site", address: "127.0.0.1", isPublic: false),
            PortInfo(port: 4322, pid: 8820, process: "node", project: "storefront-web", address: "0.0.0.0", isPublic: true),
            PortInfo(port: 8000, pid: 8833, process: "python", project: "scraper-api", address: "0.0.0.0", isPublic: true),
            PortInfo(port: 5173, pid: 8844, process: "node", project: "docs", address: "127.0.0.1", isPublic: false)
        ]
        s.agents = [
            AgentSession(pid: 9101, agent: "Claude", project: "storefront", memory: 410_000_000, cpu: 12, startDate: Date().addingTimeInterval(-2880)),
            AgentSession(pid: 9120, agent: "Claude", project: "docs", memory: 188_000_000, cpu: 3, startDate: Date().addingTimeInterval(-1080)),
            AgentSession(pid: 9180, agent: "Codex", project: "docs", memory: 290_000_000, cpu: 0.4, startDate: Date().addingTimeInterval(-1080))
        ]
        s.agentUsage = [
            AgentUsage(agent: "Claude", sessions: 2, tokensToday: 1_780_000, plan: "Max 20x", limitNote: "72% left", resets: "4d 2h", costToday: 8.42, cacheHit: 0.91),
            AgentUsage(agent: "Codex", sessions: 1, tokensToday: 240_000, plan: "Pro", limitNote: "Limits in Codex", resets: "3h 12m", costToday: 1.18, cacheHit: 0.64)
        ]
        s.tokenSessions = [
            TokenSession(
                id: "demo-claude-storefront",
                agent: "claude",
                project: "storefront",
                cwd: "/Users/auqib92/Projects/storefront",
                branch: "feat/checkout",
                started: Date().addingTimeInterval(-2_880),
                updated: Date(),
                tokens: TokenCounts(input: 18_400, output: 96_000, cacheRead: 1_420_000, cacheWrite: 61_000),
                turns: 42,
                toolCalls: 118,
                models: [
                    TokenModelUsage(name: "claude-opus-5-5", tokens: TokenCounts(input: 16_000, output: 82_000, cacheRead: 1_310_000, cacheWrite: 55_000), cost: 7.94),
                    TokenModelUsage(name: "claude-haiku-5-5", tokens: TokenCounts(input: 2_400, output: 14_000, cacheRead: 110_000, cacheWrite: 6_000), cost: 0.48)
                ],
                reportedCost: 8.42,
                dailyCost: 8.42,
                burnTokensPerMinute: 12_400,
                burnUSDPerHour: 9.80
            ),
            TokenSession(
                id: "demo-codex-docs",
                agent: "codex",
                project: "docs",
                cwd: "/Users/auqib92/Projects/docs",
                branch: "main",
                started: Date().addingTimeInterval(-1_080),
                updated: Date().addingTimeInterval(-120),
                tokens: TokenCounts(input: 22_000, output: 44_000, cacheRead: 168_000, cacheWrite: 0),
                turns: 18,
                toolCalls: 31,
                models: [TokenModelUsage(name: "gpt-5-codex", tokens: TokenCounts(input: 22_000, output: 44_000, cacheRead: 168_000, cacheWrite: 0), cost: 1.18)],
                reportedCost: nil,
                dailyCost: 1.18,
                burnTokensPerMinute: 2_100,
                burnUSDPerHour: 0.74
            )
        ]
        s.tokenTotals = TokenTotals(
            tokens: TokenCounts(input: 40_400, output: 140_000, cacheRead: 1_588_000, cacheWrite: 61_000),
            cost: 9.60,
            sessions: 2,
            turns: 60,
            byAgent: [
                "claude": TokenCounts(input: 18_400, output: 96_000, cacheRead: 1_420_000, cacheWrite: 61_000),
                "codex": TokenCounts(input: 22_000, output: 44_000, cacheRead: 168_000, cacheWrite: 0)
            ],
            costByAgent: ["claude": 8.42, "codex": 1.18],
            generated: Date()
        )
        s.agentHealth = [
            AgentHealth(pid: 9101, agent: "Claude", project: "storefront", status: .runaway, score: 72,
                        reasons: ["Memory 12.4 GB", "Growing 620 MB/min", "Swap 3.2 GB"], cpu: 38, memory: 12_400_000_000,
                        diskRead: 1_200_000, diskWrite: 2_400_000, energyWatts: 14.2, processCount: 8, childCount: 7,
                        ports: [PortInfo(port: 3000, pid: 9101, process: "node", project: "storefront", address: "127.0.0.1", isPublic: false)],
                        wallSeconds: 2_880, memoryPeak: 13_400_000_000, memoryGrowthMBPerMinute: 620, cpuHighSeconds: 240,
                        memoryTrend: [4.2, 5.1, 6.0, 6.8, 7.7, 8.6, 9.4, 10.2, 11.3, 12.4].map { $0 * 1_000_000_000 },
                        cpuTrend: [8, 12, 18, 22, 19, 24, 31, 36, 40, 38].map(Double.init), protected: false, cpuSeconds: 240),
            AgentHealth(pid: 9180, agent: "Codex", project: "docs", status: .normal, score: 12,
                        reasons: ["Comfortable"], cpu: 0.4, memory: 290_000_000, diskRead: 0, diskWrite: 0,
                        energyWatts: 0.3, processCount: 1, childCount: 0, ports: [], wallSeconds: 1080,
                        memoryPeak: 310_000_000, memoryGrowthMBPerMinute: 0, cpuHighSeconds: 0,
                        memoryTrend: [260, 268, 272, 280, 285, 290].map { $0 * 1_000_000 },
                        cpuTrend: [0.1, 0.2, 0.1, 0.4, 0.3, 0.4], protected: false,
                        idleSeconds: 840, lastActive: Date().addingTimeInterval(-840))
        ]
        s.agentHealth[0].token = AgentTokenSlice(
            sessionID: "demo-claude-storefront",
            model: "Claude Opus 5.5",
            tokens: s.tokenSessions[0].tokens,
            dailyCost: 8.42,
            sessionCost: 8.42,
            burnTokensPerMinute: 12_400,
            burnUSDPerHour: 9.80,
            cacheHit: 0.94,
            budgetUSD: 10,
            budgetFraction: 0.84,
            breach: false,
            warn: true,
            lastTurn: Date().addingTimeInterval(-45)
        )
        s.agentHealth[1].token = AgentTokenSlice(
            sessionID: "demo-codex-docs",
            model: "GPT 5 Codex",
            tokens: s.tokenSessions[1].tokens,
            dailyCost: 1.18,
            sessionCost: 1.18,
            burnTokensPerMinute: 0,
            burnUSDPerHour: 0,
            cacheHit: 0.88,
            budgetUSD: 10,
            budgetFraction: 0.12,
            breach: false,
            warn: false,
            lastTurn: Date().addingTimeInterval(-840)
        )
        let demoCache = CacheGuardSession(
            id: "demo-claude-storefront",
            agent: "Claude",
            project: "storefront",
            cwd: "/Users/auqib92/Projects/storefront",
            model: "Claude Opus 5.5",
            lastTurn: Date().addingTimeInterval(-45),
            ttlSeconds: 300,
            expiresAt: Date().addingTimeInterval(115),
            usage: s.tokenSessions[0].tokens,
            turns: 42,
            recentTurns: 7,
            cacheReadRatio: 0.91,
            invalidationSuspected: false,
            isSidechain: false,
            ttlSource: .logFiveMinutes
        )
        s.cacheSessions = [demoCache]
        s.agentHealth[0].cache = demoCache
        s.agentHealth[0].lastActive = Date().addingTimeInterval(-45)
        s.agentHealth[0].idleSeconds = 45
        s.quota = QuotaPacerState(
            plan: .claudeMax,
            fiveHour: QuotaWindow(
                windowSeconds: 5 * 3600,
                usedTokens: 2_640_000,
                capTokens: 3_000_000,
                burnTokensPerMinute: 12_400,
                timeToWall: 1_740,
                coverage: 4 * 3600 + 18 * 60
            ),
            weekly: QuotaWindow(
                windowSeconds: 7 * 86_400,
                usedTokens: 7_820_000,
                capTokens: 15_000_000,
                burnTokensPerMinute: 12_400,
                timeToWall: 34_740,
                coverage: 5 * 86_400
            ),
            timeToWall: 1_740,
            anomaly: false,
            anomalyRatio: 1.2,
            updated: Date(),
            sampleCoverage: 5 * 86_400
        )
        s.exposure = ExposureReport(
            score: 84,
            findings: [
                ExposureFinding(
                    title: "4 credential files are readable by agents",
                    detail: "Includes .ssh/config, .config/gh/hosts.yml, .npmrc.",
                    level: .high, weight: 12, symbol: "key.horizontal"
                )
            ],
            credentialCount: 4,
            mcpServers: ["rea"],
            leakCount: 0,
            exposedPorts: 0,
            unsignedAgents: 0,
            checkedAt: Date(),
            checked: true
        )
        let today = Calendar.current.startOfDay(for: Date())
        s.chargebackDays = [
            ChargebackDay(date: today, projects: [
                ProjectCharge(date: today, name: "storefront", agentTokens: 1_600_000, agentCost: 8.42, energyWh: 68.4, energyCost: 0.012, agentHours: 8.4, memory: 12_400_000_000, processes: 8, ports: [3000]),
                ProjectCharge(date: today, name: "marketing-site", agentTokens: 180_000, agentCost: 0.74, energyWh: 12.8, energyCost: 0.002, agentHours: 1.8, memory: 296_000_000, processes: 2, ports: [4321])
            ]),
            ChargebackDay(date: today.addingTimeInterval(-86_400), projects: [
                ProjectCharge(date: today.addingTimeInterval(-86_400), name: "storefront", agentTokens: 940_000, agentCost: 4.18, energyWh: 51.2, energyCost: 0.009, agentHours: 6.1, memory: 9_800_000_000, processes: 7, ports: [3000])
            ])
        ]
        s.projects = [
            ProjectSummary(name: "storefront", cpu: 38, memory: 12_400_000_000, diskRead: 1_200_000, diskWrite: 2_400_000,
                           energyWatts: 14.2, energyWh: 68.4, cost: 0.012, processCount: 8, agentCount: 1,
                           ports: [PortInfo(port: 3000, pid: 9101, process: "node", project: "storefront", address: "127.0.0.1", isPublic: false)],
                           idleSeconds: 0, lastActive: Date(), agentTokens: 1_600_000, agentCost: 8.42),
            ProjectSummary(name: "marketing-site", cpu: 0.8, memory: 296_000_000, diskRead: 0, diskWrite: 80_000,
                           energyWatts: 1.1, energyWh: 12.8, cost: 0.002, processCount: 2, agentCount: 0,
                           ports: [PortInfo(port: 4321, pid: 8812, process: "node", project: "marketing-site", address: "127.0.0.1", isPublic: false)],
                           idleSeconds: 7_200, lastActive: Date().addingTimeInterval(-7_200)),
            ProjectSummary(name: "scraper-api", cpu: 2.3, memory: 412_000_000, diskRead: 0, diskWrite: 40_000,
                           energyWatts: 1.8, energyWh: 22.6, cost: 0.004, processCount: 3, agentCount: 0,
                           ports: [PortInfo(port: 8000, pid: 8833, process: "python", project: "scraper-api", address: "0.0.0.0", isPublic: true)],
                           idleSeconds: 14_400, lastActive: Date().addingTimeInterval(-14_400))
        ]
        s.selfUsage = SelfUsage(cpu: 0.2, memory: 78_000_000)
        s.alerts = [
            AlertNotice(title: "Chrome is keeping the CPU busy", detail: "70% on average for 10 minutes.", severity: .warning, symbol: "exclamationmark.triangle.fill"),
            AlertNotice(title: "4 dev servers are running but idle", detail: "Stopping them frees 1.37 GB and ports 3000, 4321, 4322, 8000.", severity: .info, symbol: "bolt.horizontal.circle.fill")
        ]
        return s
    }

    static var demoHistory: [HistoryPoint] {
        let now = Date()
        return (0..<180).map { i in
            let p = Double(i) / 180 * .pi * 4
            return HistoryPoint(
                t: now.addingTimeInterval(Double(i - 180) * 60),
                cpu: 24 + sin(p * 1.7) * 12 + Double.random(in: 0...6),
                memory: 78 + sin(p) * 3,
                gpu: 30 + cos(p * 1.3) * 18,
                diskRead: 300_000 + sin(p * 2) * 220_000,
                diskWrite: 120_000 + cos(p) * 90_000,
                netDown: 1_500_000 + sin(p * 2.2) * 1_200_000,
                netUp: 240_000 + cos(p) * 180_000,
                temp: 48 + sin(p * 0.9) * 7
            )
        }
    }
}

extension ProcessSample {
    static var demo: [ProcessSample] {
        [
            ProcessSample(pid: 48211, ppid: 48190, name: "Google Chrome Helper (Renderer)", path: "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Framework.framework/Versions/156.0.8078.74/Helpers/Google Chrome Helper (Renderer).app/Contents/MacOS/Google Chrome Helper (Renderer)", bundlePath: "/Applications/Google Chrome.app", cpu: 4.2, memory: 1_920_000_000, threads: 18, startDate: Date().addingTimeInterval(-22_320), user: "auqib"),
            ProcessSample(pid: 60412, ppid: 60120, name: "node", path: "/opt/homebrew/bin/node", cpu: 0.6, memory: 486_000_000, threads: 11, startDate: Date().addingTimeInterval(-187_200), user: "auqib"),
            ProcessSample(pid: 20311, ppid: 20288, name: "com.docker.backend", path: "/Applications/Docker.app/Contents/Resources/bin/com.docker.backend", bundlePath: "/Applications/Docker.app", cpu: 2.1, memory: 1_570_000_000, threads: 32, startDate: Date().addingTimeInterval(-262_800), user: "auqib"),
            ProcessSample(pid: 615, ppid: 1, name: "WindowServer", path: "/System/Library/PrivateFrameworks/SkyLight.framework/WindowServer", cpu: 9.8, memory: 1_210_000_000, threads: 24, startDate: Date().addingTimeInterval(-1_261_800), user: "_windowserver"),
            ProcessSample(pid: 8801, ppid: 600, name: "node", path: "/opt/homebrew/bin/node", cpu: 1.2, memory: 204_000_000, threads: 11, startDate: Date().addingTimeInterval(-172_800), user: "auqib"),
            ProcessSample(pid: 8812, ppid: 600, name: "node", path: "/opt/homebrew/bin/node", cpu: 0.8, memory: 296_000_000, threads: 11, startDate: Date().addingTimeInterval(-7_200), user: "auqib"),
            ProcessSample(pid: 8820, ppid: 600, name: "node", path: "/opt/homebrew/bin/node", cpu: 1.6, memory: 458_000_000, threads: 11, startDate: Date().addingTimeInterval(-259_200), user: "auqib"),
            ProcessSample(pid: 8833, ppid: 600, name: "python3.13", path: "/opt/homebrew/bin/python3.13", cpu: 2.3, memory: 412_000_000, threads: 6, startDate: Date().addingTimeInterval(-345_600), user: "auqib"),
            ProcessSample(pid: 8844, ppid: 600, name: "node", path: "/opt/homebrew/bin/node", cpu: 0.4, memory: 188_000_000, threads: 11, startDate: Date().addingTimeInterval(-3_600), user: "auqib"),
            ProcessSample(pid: 9101, ppid: 600, name: "claude", path: "/opt/homebrew/bin/claude", cpu: 30, memory: 6_200_000_000, threads: 12, startDate: Date().addingTimeInterval(-2_880), user: "auqib"),
            ProcessSample(pid: 9102, ppid: 9101, name: "node", path: "/opt/homebrew/bin/node", cpu: 6, memory: 4_800_000_000, threads: 8, startDate: Date().addingTimeInterval(-2_800), user: "auqib"),
            ProcessSample(pid: 9103, ppid: 9101, name: "rust-analyzer", path: "/opt/homebrew/bin/rust-analyzer", cpu: 2, memory: 1_400_000_000, threads: 6, startDate: Date().addingTimeInterval(-2_700), user: "auqib")
        ]
    }
}
