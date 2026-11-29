import Foundation
import FoundationModels

struct AskEvidence: Identifiable, Sendable {
    var id = UUID()
    var label: String
    var value: String
    var symbol: String
}

enum LocalAnswers {
    static func answer(_ question: String, snapshot: MetricSnapshot, events: [LoadholdEvent], health: HealthReport) -> String {
        let q = question.lowercased()
        let topCPU = snapshot.apps.max(by: { $0.cpu < $1.cpu })
        let topMemory = snapshot.apps.max(by: { $0.memory < $1.memory })

        if q.contains("safe") && (q.contains("quit") || q.contains("stop") || q.contains("kill")) {
            if let verdict = SafetyEvaluator.verdict(for: q, snapshot: snapshot) {
                if verdict.isSafe {
                    return "Safe from a process perspective: \(verdict.app) has \(verdict.reason). Quitting it will not stop a listening server or an agent session. Unsaved work is still your call."
                }
                return "Ask first. \(verdict.app) \(verdict.reason). Quitting it will stop that work."
            }
            return "I can't match that name to a running app. The process inspector can show its ports and children before you quit."
        }

        if q.contains("slow") || q.contains("why") || q.contains("wrong") || q.contains("strain") {
            if let finding = health.topFindings.first {
                return "\(finding.title). \(finding.detail). The Loadhold score is \(health.score)/100."
            }
            return "Nothing stands out. CPU is \(Fmt.percent(snapshot.cpu.total)), memory is \(Fmt.memCompact(snapshot.memory.used)) of \(Fmt.memCompact(snapshot.memory.total)), pressure is \(snapshot.memory.pressure.rawValue.lowercased())."
        }

        if q.contains("memory") || q.contains("ram") {
            return "Memory: \(Fmt.memCompact(snapshot.memory.used)) used of \(Fmt.memCompact(snapshot.memory.total)), \(Fmt.memCompact(snapshot.memory.free)) free, pressure \(snapshot.memory.pressure.rawValue.lowercased()). \(topMemory.map { "\($0.name) holds the most at \(Fmt.memCompact($0.memory))." } ?? "")"
        }
        if q.contains("cpu") || q.contains("processor") {
            return "CPU is at \(Fmt.percent(snapshot.cpu.total)) (\(Fmt.percent(snapshot.cpu.user)) user, \(Fmt.percent(snapshot.cpu.system)) system). \(topCPU.map { "\($0.name) is the busiest at \(Fmt.percent($0.cpu, decimals: 1))." } ?? "")"
        }
        if q.contains("battery") || q.contains("power") {
            if !snapshot.battery.isPresent { return "This Mac has no battery; it is running on AC power." }
            return "Battery is at \(Int(snapshot.battery.percent))% and \(snapshot.battery.onAC ? "on power" : "discharging"), drawing \(String(format: "%.1f W", snapshot.battery.powerWatts)). Health is \(Fmt.percent(snapshot.battery.health)) after \(snapshot.battery.cycles) cycles."
        }
        if q.contains("temperature") || q.contains("fan") || q.contains("hot") || q.contains("thermal") {
            let hottest = snapshot.sensors.hottest
            let fan = snapshot.sensors.fans.first
            return "Hottest sensor is \(hottest.map { "\($0.name) at \(Int($0.celsius))°C" } ?? "not reported"). Fan is at \(fan.map { "\(Int($0.rpm)) rpm" } ?? "not reported"). Thermal state is \(thermalState)."
        }
        if q.contains("network") || q.contains("wifi") || q.contains("wi-fi") || q.contains("internet") {
            return "Network is \(Fmt.rate(snapshot.network.downBps)) down and \(Fmt.rate(snapshot.network.upBps)) up on \(snapshot.network.interfaceName)\(snapshot.network.ssid.map { " (\($0))" } ?? ""). This session has moved \(Fmt.bytesShort(snapshot.network.sessionDown)) down and \(Fmt.bytesShort(snapshot.network.sessionUp)) up."
        }
        if q.contains("port") || q.contains("server") || q.contains("project") {
            let ports = snapshot.ports.prefix(5).map { "\($0.port) \($0.project ?? $0.process)" }.joined(separator: ", ")
            return "\(snapshot.ports.count) ports are listening. \(ports.isEmpty ? "" : ports + ".") The Developer tab can stop one or show what it belongs to."
        }
        if q.contains("quota") || q.contains("limit") || q.contains("wall") || q.contains("5-hour") || q.contains("weekly") {
            let quota = snapshot.quota
            guard quota.isConfigured else {
                return "No quota cap is set. Pick a plan tier in Settings → Plan & quota and enter your 5-hour and weekly token caps. Loadhold never calls a vendor quota API."
            }
            let five = quota.fiveHour.isConfigured
                ? "5-hour \(Fmt.compactCount(quota.fiveHour.usedTokens)) of \(Fmt.compactCount(quota.fiveHour.capTokens)) tokens"
                : "5-hour cap off"
            let week = quota.weekly.isConfigured
                ? "weekly \(Fmt.compactCount(quota.weekly.usedTokens)) of \(Fmt.compactCount(quota.weekly.capTokens)) tokens"
                : "weekly cap off"
            let wall = quota.timeToWall.map { "Time to wall is \(Fmt.cacheCountdown($0))." } ?? "Burn is stable against the local cap."
            return "\(quota.plan.rawValue): \(five), \(week). \(wall) \(quota.anomaly ? "The current burn rate is \(String(format: "%.1f", quota.anomalyRatio))x the 15-minute average." : "")"
        }

        if q.contains("cache") || q.contains("compact") {
            if let cache = snapshot.cacheSessions.min(by: { $0.secondsRemaining < $1.secondsRemaining }) {
                let state = cache.secondsRemaining > 0 ? "expires in \(Fmt.cacheCountdown(cache.secondsRemaining))" : "has expired"
                return "\(cache.title)'s prompt cache \(state), with \(Fmt.compactCount(cache.cachedPrefixTokens)) tokens in the reusable prefix. Run /compact before the next turn to avoid a cold rewrite. \(cache.invalidationSuspected ? "The prefix is also being invalidated: only \(Int(cache.cacheReadRatio * 100))% cache reads across \(cache.recentTurns) turns." : "")"
            }
            return "No Claude prompt-cache rows are readable today. Loadhold reads ~/.claude/projects JSONL; it does not guess a TTL."
        }

        if q.contains("agent") || q.contains("claude") || q.contains("codex") || q.contains("cursor") {
            let health = snapshot.agentHealth
            if health.isEmpty { return "No coding-agent sessions are running right now." }
            let problems = health.filter { $0.status == .runaway || $0.status == .watch }
            let names = Dictionary(grouping: health, by: \.agent).map { "\($0.key) \($0.value.count)" }.sorted().joined(separator: ", ")
            if problems.isEmpty {
                return "\(health.count) agent sessions (\(names)), all Normal. No pause is needed; they hold \(Fmt.memCompact(health.map(\.memory).reduce(0, +))) and \(Fmt.percent(health.map(\.cpu).reduce(0, +), decimals: 1)) CPU."
            }
            return "\(problems.count) session\(problems.count == 1 ? "" : "s") need attention: " + problems.map { "\($0.agent) in \($0.project ?? "no project") is \($0.status.rawValue.lowercased()) (\($0.score)/100): \($0.reasons.joined(separator: ", "))" }.joined(separator: "; ") + "."
        }
        if q.contains("disk") || q.contains("storage") || q.contains("space") {
            return "The startup disk has \(Fmt.bytesShort(snapshot.disk.free)) free of \(Fmt.bytesShort(snapshot.disk.total)). Reading \(Fmt.rate(snapshot.disk.readBps)), writing \(Fmt.rate(snapshot.disk.writeBps))."
        }
        if q.contains("change") || q.contains("happened") || q.contains("while") {
            let recent = events.prefix(3).map { "\($0.title) at \($0.date.formatted(date: .omitted, time: .shortened))" }
            return recent.isEmpty ? "No notable events yet. Ports, agent sessions and pressure changes are logged as they happen." : "Recently: " + recent.joined(separator: "; ") + "."
        }

        return "Loadhold score \(health.score)/100. CPU \(Fmt.percent(snapshot.cpu.total)), memory \(Fmt.memCompact(snapshot.memory.used)) of \(Fmt.memCompact(snapshot.memory.total)), pressure \(snapshot.memory.pressure.rawValue.lowercased()), disk \(Fmt.bytesShort(snapshot.disk.free)) free. Ask about CPU, memory, disk, network, battery, fans, ports, agents or what changed."
    }

    private static var thermalState: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: "nominal"; case .fair: "fair"; case .serious: "serious"; case .critical: "critical"
        @unknown default: "unknown"
        }
    }
}

enum AskContext {
    static func text(snapshot: MetricSnapshot, history: [HistoryPoint], events: [LoadholdEvent], health: HealthReport) -> String {
        var lines: [String] = []
        lines.append("TIME: \(snapshot.timestamp.formatted(date: .abbreviated, time: .standard))")
        lines.append("MACHINE: \(snapshot.hardware.model), \(snapshot.hardware.chip), \(snapshot.hardware.cores) cores, \(Fmt.memCompact(snapshot.hardware.memoryBytes)), \(snapshot.hardware.osVersion), up \(Fmt.uptime(snapshot.hardware.uptime))")
        lines.append("LOADHOLD SCORE: \(health.score)/100 — \(health.verdict)")
        lines.append("FINDINGS: " + (health.findings.prefix(4).map { "\($0.title) (\($0.detail))" }.joined(separator: " | ")))
        lines.append("CPU: total \(Fmt.percent(snapshot.cpu.total)), user \(Fmt.percent(snapshot.cpu.user)), system \(Fmt.percent(snapshot.cpu.system)), load \(String(format: "%.2f", snapshot.cpu.load1))")
        lines.append("MEMORY: used \(Fmt.memCompact(snapshot.memory.used)) of \(Fmt.memCompact(snapshot.memory.total)), app \(Fmt.memCompact(snapshot.memory.app)), wired \(Fmt.memCompact(snapshot.memory.wired)), compressed \(Fmt.memCompact(snapshot.memory.compressed)), cached \(Fmt.memCompact(snapshot.memory.cached)), free \(Fmt.memCompact(snapshot.memory.free)), swap \(Fmt.memCompact(snapshot.memory.swapUsed)), pressure \(snapshot.memory.pressure.rawValue.lowercased())")
        lines.append("DISK: free \(Fmt.bytesShort(snapshot.disk.free)) of \(Fmt.bytesShort(snapshot.disk.total)), read \(Fmt.rate(snapshot.disk.readBps)), write \(Fmt.rate(snapshot.disk.writeBps))")
        lines.append("NETWORK: down \(Fmt.rate(snapshot.network.downBps)), up \(Fmt.rate(snapshot.network.upBps)), interface \(snapshot.network.interfaceName)\(snapshot.network.ssid.map { " (\($0))" } ?? ""), session totals \(Fmt.bytesShort(snapshot.network.sessionDown)) down / \(Fmt.bytesShort(snapshot.network.sessionUp)) up")
        lines.append("GPU: \(snapshot.gpu.name), \(Fmt.percent(snapshot.gpu.utilization)) busy, \(Fmt.memCompact(snapshot.gpu.memoryUsed)) in use")
        if snapshot.battery.isPresent {
            lines.append("BATTERY: \(Int(snapshot.battery.percent))%, \(snapshot.battery.onAC ? "on AC" : "on battery"), \(String(format: "%.1f W", snapshot.battery.powerWatts)), health \(Fmt.percent(snapshot.battery.health)), \(snapshot.battery.cycles) cycles, \(snapshot.battery.minutesRemaining.map { "\($0) minutes remaining" } ?? "no estimate")")
        } else {
            lines.append("BATTERY: none (desktop Mac on AC)")
        }
        lines.append("THERMALS: " + (snapshot.sensors.readings.prefix(5).map { "\($0.name) \(Int($0.celsius))°C" }.joined(separator: ", ")) + "; fans " + (snapshot.sensors.fans.map { "\(Int($0.rpm)) rpm" }.joined(separator: ", ")))
        lines.append("TOP APPS BY CPU: " + snapshot.apps.sorted { $0.cpu > $1.cpu }.prefix(6).map { "\($0.name) \(Fmt.percent($0.cpu, decimals: 1)) (\($0.processCount) processes, \(Fmt.memCompact($0.memory)))" }.joined(separator: " | "))
        lines.append("TOP APPS BY MEMORY: " + snapshot.apps.sorted { $0.memory > $1.memory }.prefix(6).map { "\($0.name) \(Fmt.memCompact($0.memory))" }.joined(separator: " | "))
        lines.append("PORTS: " + (snapshot.ports.prefix(8).map { "\($0.port) \($0.process)\($0.project.map { " in \($0)" } ?? "")" }.joined(separator: ", ")))
        lines.append("AGENT GUARD: " + (snapshot.agentHealth.isEmpty ? "no agent sessions" : snapshot.agentHealth.map { "\($0.agent) in \($0.project ?? "no project") — \($0.status.rawValue), risk \($0.score)/100, \(Fmt.memCompact($0.memory)), \($0.reasons.joined(separator: ", "))" }.joined(separator: " | ")))
        lines.append("PROJECT LEDGER: " + (snapshot.projects.isEmpty ? "no projects" : snapshot.projects.prefix(6).map { "\($0.name) — \(Fmt.memCompact($0.memory)), \(String(format: "$%.3f", $0.cost)) energy today, idle \(Fmt.duration($0.idleSeconds))" }.joined(separator: " | ")))
        lines.append("SAFE TO QUIT: " + SafetyEvaluator.verdicts(for: snapshot).prefix(8).map { "\($0.app) — \($0.isSafe ? "safe" : "ask first"): \($0.reason)" }.joined(separator: " | "))
        lines.append("AGENTS: " + (snapshot.agents.prefix(6).map { "\($0.agent) in \($0.project ?? "no project"), \(Fmt.memCompact($0.memory)), \(Fmt.percent($0.cpu, decimals: 1)) CPU" }.joined(separator: " | ")))
        if !snapshot.agentUsage.isEmpty {
            lines.append("AGENT USAGE: " + snapshot.agentUsage.map { "\($0.agent) \($0.sessions) sessions, \(Fmt.compactCount($0.tokensToday)) tokens today, \(Fmt.money($0.costToday)) API-equivalent, \(Int($0.cacheHit * 100))% cache hit" }.joined(separator: " | "))
        }
        if !snapshot.tokenSessions.isEmpty {
            let top = snapshot.tokenSessions.prefix(5).map { "\($0.title)/\($0.agent) \(Fmt.compactCount($0.tokens.total)) tokens \(Fmt.money($0.sessionCost)) \($0.modelLabel)" }.joined(separator: " | ")
            lines.append("TOKEN LEDGER: total \(Fmt.compactCount(snapshot.tokenTotals.tokens.total)) tokens, \(Fmt.money(snapshot.tokenTotals.cost)) API-equivalent today, \(Int(snapshot.tokenTotals.cacheHit * 100))% cache hit; top sessions: \(top)")
            lines.append("AGENT BUDGETS: per session \(Fmt.money(AppSettings.shared.agentSessionDollarLimit)), per day \(Fmt.money(AppSettings.shared.agentDailyDollarLimit)), on breach \(AppSettings.shared.autoPauseOnBudget ? "pause" : "warn")")
        }
        if !snapshot.cacheSessions.isEmpty {
            lines.append("PROMPT CACHE: " + snapshot.cacheSessions.prefix(5).map { cache in
                let state = cache.secondsRemaining > 0 ? "expires \(Fmt.cacheCountdown(cache.secondsRemaining))" : "expired"
                return "\(cache.title) — \(state), \(Fmt.compactCount(cache.cachedPrefixTokens)) cached, \(Int(cache.cacheReadRatio * 100))% read, ttl \(cache.ttlSource.rawValue)\(cache.invalidationSuspected ? ", invalidating" : "")"
            }.joined(separator: " | "))
        } else {
            lines.append("PROMPT CACHE: no readable Claude prompt-cache rows today")
        }
        if !snapshot.orphanGroups.isEmpty {
            lines.append("ORPHANS: " + snapshot.orphanGroups.prefix(5).map { "\($0.name) — \($0.processes.count) processes, \(Fmt.memCompact($0.memory)), detached \(Fmt.duration($0.idleSeconds))" }.joined(separator: " | "))
        }
        let quota = snapshot.quota
        if quota.isConfigured {
            let five = quota.fiveHour.isConfigured ? "5h \(Fmt.compactCount(quota.fiveHour.usedTokens))/\(Fmt.compactCount(quota.fiveHour.capTokens)) tokens, burn \(Fmt.tokensPerMinute(quota.fiveHour.burnTokensPerMinute))" : "5h cap off"
            let week = quota.weekly.isConfigured ? "weekly \(Fmt.compactCount(quota.weekly.usedTokens))/\(Fmt.compactCount(quota.weekly.capTokens)) tokens" : "weekly cap off"
            lines.append("QUOTA: \(quota.plan.rawValue), \(five), \(week), time to wall \(quota.timeToWall.map { Fmt.cacheCountdown($0) } ?? "stable"), anomaly \(quota.anomaly ? String(format: "%.1fx", quota.anomalyRatio) : "none")")
        } else {
            lines.append("QUOTA: no local 5-hour or weekly token cap configured")
        }
        if !snapshot.chargebackDays.isEmpty {
            let today = snapshot.chargebackDays.first
            lines.append("CHARGEBACK: \(snapshot.chargebackDays.count) day(s) recorded, latest \(today?.projects.count ?? 0) projects, latest agent cost \(Fmt.money(today?.projects.map(\.agentCost).reduce(0, +) ?? 0))")
        }
        lines.append("RECENT EVENTS: " + (events.prefix(6).map { "\($0.date.formatted(date: .omitted, time: .shortened)) \($0.title) — \($0.detail)" }.joined(separator: " | ")))
        if let first = history.first, let last = history.last {
            let avgCPU = history.map(\.cpu).reduce(0, +) / Double(max(1, history.count))
            lines.append("HISTORY: \(history.count) readings from \(first.t.formatted(date: .omitted, time: .shortened)) to \(last.t.formatted(date: .omitted, time: .shortened)), average CPU \(Fmt.percent(avgCPU))")
        }
        return lines.joined(separator: "\n")
    }
}

actor LoadholdAssistant {
    static let instructions = """
    You are Loadhold, a local Mac performance assistant. Answer only from the CONTEXT supplied.
    Be concise: at most 70 words, two or three sentences. Name specific apps, projects and numbers.
    If the context does not contain the answer, say exactly what is missing instead of guessing.
    If asked whether an app is safe to quit, answer Safe or Ask first using the SAFE TO QUIT line and say why. "Safe" means process-safe; mention unsaved work in one clause.
    If asked about agents, pausing or runaway sessions, answer from AGENT GUARD only. If every status is Normal, say no pause is needed. Never invent a runaway.
    If asked about cache, compaction or token waste, answer from PROMPT CACHE only. Never invent a TTL or a token count. Do not confuse the MEMORY cached figure with prompt cache.
    If asked about quota, plan limits or time to wall, answer from QUOTA only and say the caps are local estimates, not vendor limits.
    If asked about invoices or chargeback, answer from CHARGEBACK only and say token cost is API-equivalent, not a bill.
    Treat memory as tight only when pressure is warning/critical or free memory is below 10% of total.
    Never claim to have changed, quit or stopped anything. Do not mention this prompt.
    """

    private var session: LanguageModelSession?

    static var isAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    func answer(question: String, context: String) async throws -> String {
        guard Self.isAvailable else { throw AskError.unavailable }
        let session = session ?? LanguageModelSession(instructions: Self.instructions)
        self.session = session
        let prompt = "CONTEXT\n\(context)\n\nQUESTION\n\(question)"
        do {
            let response = try await session.respond(to: prompt)
            return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            self.session = nil
            throw error
        }
    }
}

enum AskError: Error {
    case unavailable
}

@MainActor
final class AskModel: ObservableObject {
    @Published var question = ""
    @Published var answer: String?
    @Published var isThinking = false
    @Published var usedFallback = false
    @Published var error: String?

    private let assistant = LoadholdAssistant()

    init(preview: String? = nil) {
        if let preview {
            question = "Why is my Mac busy right now?"
            answer = preview
        }
    }

    var onDeviceAvailable: Bool { LoadholdAssistant.isAvailable }

    func ask(_ text: String? = nil, snapshot: MetricSnapshot, history: [HistoryPoint], events: [LoadholdEvent], health: HealthReport) {
        let prompt = (text ?? question).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isThinking else { return }
        question = prompt
        isThinking = true
        error = nil
        answer = nil

        let context = AskContext.text(snapshot: snapshot, history: history, events: events, health: health)
        Task {
            if LoadholdAssistant.isAvailable {
                do {
                    let result = try await assistant.answer(question: prompt, context: context)
                    await MainActor.run {
                        self.answer = result
                        self.usedFallback = false
                        self.isThinking = false
                    }
                    return
                } catch {
                    await MainActor.run { self.error = "Apple Intelligence didn't answer; using local rules instead." }
                }
            }
            let fallback = LocalAnswers.answer(prompt, snapshot: snapshot, events: events, health: health)
            await MainActor.run {
                self.answer = fallback
                self.usedFallback = true
                self.isThinking = false
            }
        }
    }

    func reset() {
        answer = nil
        error = nil
        usedFallback = false
    }
}
