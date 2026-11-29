import Foundation
import SwiftUI

struct LoadholdFinding: Identifiable, Sendable, Equatable {
    enum Severity: Int, Sendable, Comparable {
        case critical = 0, warning = 1, info = 2, good = 3
        static func < (lhs: Severity, rhs: Severity) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    enum Action: Equatable, Sendable {
        case open(AppTab)
        case ask
    }

    var id: String { title }
    var title: String
    var detail: String
    var symbol: String
    var severity: Severity
    var action: Action?
}

struct HealthReport: Sendable, Equatable {
    var score: Int
    var verdict: String
    var findings: [LoadholdFinding]

    var topFindings: [LoadholdFinding] { findings.filter { $0.severity != .good }.prefix(2).map { $0 } }
}

enum HealthEngine {
    static func evaluate(_ s: MetricSnapshot, history: [HistoryPoint]) -> HealthReport {
        var score = 100
        var findings: [LoadholdFinding] = []

        // CPU
        if s.cpu.total >= 85 {
            score -= 18
            let app = s.apps.max(by: { $0.cpu < $1.cpu })
            findings.append(LoadholdFinding(
                title: app.map { "\($0.name) is using the CPU hard" } ?? "The CPU is saturated",
                detail: app.map { "\(Fmt.percent($0.cpu, decimals: 1)) across \($0.processCount) processes · total \(Fmt.percent(s.cpu.total))" } ?? "\(Fmt.percent(s.cpu.total)) total",
                symbol: "cpu", severity: .critical, action: .open(.cpu)
            ))
        } else if s.cpu.total >= 65 {
            score -= 9
            findings.append(LoadholdFinding(
                title: "CPU is working harder than usual",
                detail: "\(Fmt.percent(s.cpu.total)) total · load \(String(format: "%.2f", s.cpu.load1))",
                symbol: "cpu", severity: .warning, action: .open(.cpu)
            ))
        }

        // Agent guard
        let runaway = s.agentHealth.filter { $0.status == .runaway }
        if let worst = runaway.max(by: { $0.score < $1.score }) {
            score -= min(25, 10 + runaway.count * 4)
            findings.append(LoadholdFinding(
                title: "\(worst.agent) session looks runaway",
                detail: worst.reasons.joined(separator: " · ") + " · \(Fmt.memCompact(worst.memory))",
                symbol: "exclamationmark.octagon.fill", severity: .critical, action: .open(.agents)
            ))
        } else if let watched = s.agentHealth.filter({ $0.status == .watch }).max(by: { $0.score < $1.score }) {
            score -= 4
            findings.append(LoadholdFinding(
                title: "\(watched.agent) session is worth watching",
                detail: watched.reasons.joined(separator: " · "),
                symbol: "eye", severity: .warning, action: .open(.agents)
            ))
        }

        // Prompt cache deadline. A cold prefix costs far more than a cache read,
        // so this is an actionable warning, not a decorative timer.
        if let cache = s.cacheSessions
            .filter({ $0.secondsRemaining > 0 && $0.secondsRemaining <= 300 })
            .min(by: { $0.secondsRemaining < $1.secondsRemaining }) {
            score -= 3
            findings.append(LoadholdFinding(
                title: "\(cache.title) prompt cache expires in \(Fmt.cacheCountdown(cache.secondsRemaining))",
                detail: "\(Fmt.compactCount(cache.cachedPrefixTokens)) tokens cached · run /compact before the next turn",
                symbol: "timer", severity: cache.secondsRemaining <= 120 ? .warning : .info, action: .open(.agents)
            ))
        }
        if let cache = s.cacheSessions.first(where: { $0.invalidationSuspected }) {
            score -= 2
            findings.append(LoadholdFinding(
                title: "Prompt prefix is not being reused",
                detail: "\(cache.title) · \(Int(cache.cacheReadRatio * 100))% cache reads across \(cache.recentTurns) turns",
                symbol: "arrow.triangle.2.circlepath", severity: .info, action: .open(.tokens)
            ))
        }

        let quota = s.quota
        if let eta = quota.timeToWall, eta < 1800 {
            score -= eta < 600 ? 8 : 4
            findings.append(LoadholdFinding(
                title: "Quota wall in \(Fmt.cacheCountdown(eta))",
                detail: "\(quota.plan.rawValue) · \(quota.nearestWindow.map { "\(Fmt.compactCount($0.usedTokens)) of \(Fmt.compactCount($0.capTokens)) tokens" } ?? "local estimate")",
                symbol: "gauge.with.needle", severity: eta < 600 ? .critical : .warning, action: .open(.tokens)
            ))
        }
        if quota.anomaly {
            score -= 3
            findings.append(LoadholdFinding(
                title: "Token burn spiked",
                detail: "\(String(format: "%.1f", quota.anomalyRatio))x the 15-minute average · check retry loops and subagents",
                symbol: "flame", severity: .warning, action: .open(.tokens)
            ))
        }

        // Memory
        let freeRatio = s.memory.total == 0 ? 1 : Double(s.memory.free) / Double(s.memory.total)
        if s.memory.pressure == .critical {
            score -= 30
            findings.append(LoadholdFinding(
                title: "Memory pressure is critical",
                detail: "\(Fmt.memCompact(s.memory.used)) used · \(Fmt.memCompact(s.memory.free)) free · \(Fmt.memCompact(s.memory.compressed)) compressed",
                symbol: "memorychip.fill", severity: .critical, action: .open(.memory)
            ))
        } else if s.memory.pressure == .warning || freeRatio < 0.06 {
            score -= 15
            findings.append(LoadholdFinding(
                title: "Memory is tight",
                detail: "\(Fmt.memCompact(s.memory.used)) of \(Fmt.memCompact(s.memory.total)) · pressure \(s.memory.pressure.rawValue.lowercased())",
                symbol: "memorychip", severity: .warning, action: .open(.memory)
            ))
        }

        // Disk
        let diskFree = s.disk.total == 0 ? 1 : Double(s.disk.free) / Double(s.disk.total)
        if diskFree < 0.05 {
            score -= 20
            findings.append(LoadholdFinding(
                title: "The startup disk is almost full",
                detail: "\(Fmt.bytesShort(s.disk.free)) free of \(Fmt.bytesShort(s.disk.total))",
                symbol: "internaldrive.fill", severity: .critical, action: .open(.disk)
            ))
        } else if diskFree < 0.12 {
            score -= 7
            findings.append(LoadholdFinding(
                title: "Disk space is getting low",
                detail: "\(Fmt.bytesShort(s.disk.free)) free",
                symbol: "internaldrive", severity: .warning, action: .open(.disk)
            ))
        }

        // Thermals
        if let hottest = s.sensors.hottest, hottest.celsius >= 88 {
            score -= 12
            findings.append(LoadholdFinding(
                title: "The Mac is running hot",
                detail: "\(hottest.name) at \(Int(hottest.celsius))°C · fan \(s.sensors.fans.first.map { "\(Int($0.rpm)) rpm" } ?? "not reported")",
                symbol: "thermometer.high", severity: .warning, action: .open(.fans)
            ))
        }
        if ProcessInfo.processInfo.thermalState == .serious || ProcessInfo.processInfo.thermalState == .critical {
            score -= 10
        }

        // Battery
        if s.battery.isPresent {
            if s.battery.health > 0, s.battery.health < 70 {
                score -= 6
                findings.append(LoadholdFinding(
                    title: "Battery health is below 70%",
                    detail: "\(Fmt.percent(s.battery.health)) of design capacity · \(s.battery.cycles) cycles",
                    symbol: "battery.25percent", severity: .info, action: .open(.battery)
                ))
            }
            if !s.battery.onAC, s.battery.percent < 15 {
                score -= 8
                findings.append(LoadholdFinding(
                    title: "Battery is nearly empty",
                    detail: "\(Int(s.battery.percent))% · \(s.battery.minutesRemaining.map { "\($0 / 60)h \($0 % 60)m" } ?? "no estimate") left",
                    symbol: "battery.0percent", severity: .warning, action: .open(.battery)
                ))
            }
        }

        // Developer clutter
        let idlePorts = s.ports.filter { p in ["node", "python", "bun", "deno"].contains(p.process) }
        if idlePorts.count >= 4 {
            score -= 5
            let names = idlePorts.prefix(3).compactMap { $0.project }.joined(separator: ", ")
            findings.append(LoadholdFinding(
                title: "\(idlePorts.count) dev servers are listening",
                detail: names.isEmpty ? "Ports \(idlePorts.prefix(4).map { String($0.port) }.joined(separator: ", "))" : names,
                symbol: "bolt.horizontal.circle.fill", severity: .info, action: .open(.developer)
            ))
        }

        if let idleProject = s.projects.filter({ $0.idleSeconds > 3600 && $0.memory > 250_000_000 }).max(by: { $0.memory < $1.memory }) {
            score -= 3
            findings.append(LoadholdFinding(
                title: "\(idleProject.name) is idle but still holding \(Fmt.memCompact(idleProject.memory))",
                detail: "\(idleProject.processCount) processes · \(idleProject.ports.count) ports · idle \(Fmt.duration(idleProject.idleSeconds))",
                symbol: "folder.badge.minus", severity: .info, action: .open(.developer)
            ))
        }

        if let orphan = s.orphanGroups.max(by: { $0.memory < $1.memory }) {
            let total = s.orphanGroups.map(\.memory).reduce(0, &+)
            score -= min(8, 2 + s.orphanGroups.count)
            findings.append(LoadholdFinding(
                title: "\(s.orphanGroups.count) detached helper group\(s.orphanGroups.count == 1 ? "" : "s") still holding \(Fmt.memCompact(total))",
                detail: "Largest: \(orphan.name) · \(orphan.processes.count) processes · detached \(Fmt.duration(orphan.idleSeconds))",
                symbol: "exclamationmark.triangle", severity: .warning, action: .open(.agents)
            ))
        }

        if s.agents.count >= 6 {
            score -= 4
            findings.append(LoadholdFinding(
                title: "\(s.agents.count) coding-agent sessions are running",
                detail: "\(Fmt.memCompact(s.agents.map(\.memory).reduce(0, +))) held by agents",
                symbol: "sparkles", severity: .info, action: .open(.agents)
            ))
        }

        // Wrap-up nudge: a real projection from local burn, not a countdown.
        let dailyBudget = AppSettings.shared.agentDailyDollarLimit
        let burnPerHour = s.tokenSessions.map(\.burnUSDPerHour).reduce(0, +)
        if dailyBudget > 0, burnPerHour > 0.01 {
            let remaining = dailyBudget - s.tokenTotals.cost
            if remaining <= 0 {
                findings.append(LoadholdFinding(
                    title: "Agent spend is over today's budget",
                    detail: "\(Fmt.money(s.tokenTotals.cost)) of \(Fmt.money(dailyBudget)) · the ledger updates every 45 s",
                    symbol: "exclamationmark.octagon", severity: .critical, action: .open(.tokens)
                ))
            } else {
                let hours = remaining / burnPerHour
                if hours <= 1 {
                    findings.append(LoadholdFinding(
                        title: String(format: "Wrap-up window: %.0f min of budget left", hours * 60),
                        detail: "Burn \(Fmt.money(burnPerHour))/h · \(Fmt.money(remaining)) of \(Fmt.money(dailyBudget)) remaining. Finish the current task or raise the budget in Settings.",
                        symbol: "hourglass", severity: .warning, action: .open(.tokens)
                    ))
                }
            }
        }

        // Exposure: one number, with the evidence behind it.
        if s.exposure.checked, s.exposure.score < 70, let worst = s.exposure.findings.first {
            score -= min(10, max(2, (70 - s.exposure.score) / 4))
            findings.append(LoadholdFinding(
                title: "Exposure \(s.exposure.score)/100: \(worst.title)",
                detail: "\(s.exposure.credentialCount) credentials reachable · \(s.exposure.mcpServers.count) MCP servers · \(s.exposure.leakCount) leak signal(s).",
                symbol: "shield.lefthalf.filled", severity: .warning, action: .open(.overview)
            ))
        }

        score = min(100, max(0, score))

        let verdict: String
        switch score {
        case 90...100: verdict = "All clear. Your Mac is carrying its load well."
        case 75..<90: verdict = "A little pressure, nothing serious."
        case 50..<75: verdict = "Something is working harder than it should."
        default: verdict = "Your Mac is under real strain."
        }

        // A calm, evidence-backed row when there is nothing to fix.
        if findings.isEmpty {
            let busiest = s.apps.max(by: { $0.cpu < $1.cpu })
            findings.append(LoadholdFinding(
                title: "Nothing needs attention",
                detail: busiest.map { "Busiest app: \($0.name) at \(Fmt.percent($0.cpu, decimals: 1)). \(s.agents.count) agent process\(s.agents.count == 1 ? "" : "es")." }
                    ?? "\(s.processes.count) processes watched, all behaving.",
                symbol: "checkmark.seal.fill", severity: .good, action: nil
            ))
        }

        findings.sort { $0.severity < $1.severity }
        return HealthReport(score: score, verdict: verdict, findings: findings)
    }
}
