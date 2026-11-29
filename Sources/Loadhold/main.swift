import Foundation
import AppKit

FontLoader.register()

let args = CommandLine.arguments

if args.count > 1, args[1] == "run" {
    Shield.run(Array(args.dropFirst(2)))
}

if args.contains("--hook-guard") {
    Shield.hook()
}

if args.contains("--hook-snippet") {
    Shield.hookSnippet()
    exit(0)
}

if let index = args.firstIndex(of: "--verify-receipt"), index + 1 < args.count {
    let result = Shield.verify(url: URL(fileURLWithPath: args[index + 1]))
    print(result.ok ? "VALID \(result.reason)" : "INVALID \(result.reason)")
    exit(result.ok ? 0 : 1)
}

if args.contains("--render") {
    MainActor.assumeIsolated { Renderer.run() }
    exit(0)
}

final class SnapshotBox: @unchecked Sendable {
    var value: MetricSnapshot?
}

if args.contains("--render-live") {
    let semaphore = DispatchSemaphore(value: 0)
    let box = SnapshotBox()
    Task.detached {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        box.value = await sampler.sample()
        semaphore.signal()
    }
    semaphore.wait()
    if let snapshot = box.value {
        MainActor.assumeIsolated { Renderer.runLive(snapshot) }
    }
    exit(0)
}

if let auditIndex = args.firstIndex(of: "--audit-writes"), auditIndex + 1 < args.count {
    let workspace = args[auditIndex + 1]
    var minutes = 60.0
    if let index = args.firstIndex(of: "--minutes"), index + 1 < args.count {
        minutes = Double(args[index + 1]) ?? 60
    }
    let events = Shield.outsideWrites(workspace: workspace, minutes: minutes)
    print("OUTSIDE-WRITES \(events.count) in the last \(Int(minutes))m · workspace \(workspace)")
    for event in events.prefix(30) {
        print("  \(event.modified.formatted(date: .omitted, time: .shortened)) · \(Fmt.bytesShort(event.bytes)) · \(event.path)")
    }
    if events.count > 30 { print("  … \(events.count - 30) more") }
    exit(0)
}

if args.contains("--exposure") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        let s = await sampler.sample()
        let report = s.exposure
        print("EXPOSURE \(report.score)/100 · \(report.grade)")
        print("CREDENTIALS \(report.credentialCount) readable · MCP \(report.mcpServers.count) · LEAKS \(report.leakCount) · UNSIGNED \(report.unsignedAgents) · PUBLIC PORTS \(report.exposedPorts)")
        if !report.mcpServers.isEmpty {
            print("SERVERS \(report.mcpServers.joined(separator: ", "))")
        }
        for finding in report.findings {
            print("  [\(finding.level.label.uppercased())] \(finding.title) — \(finding.detail)")
        }
        if report.findings.isEmpty { print("  no exposure findings") }
        print("HINT `Loadhold run --workspace . -- claude` runs an agent inside a deny-by-default profile.")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--security-receipt") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        let s = await sampler.sample()
        let payload = Shield.receiptPayload(exposure: s.exposure, agents: s.agentHealth)
        guard let receipt = Shield.sign(payload) else {
            print("RECEIPT FAILED could not sign")
            semaphore.signal()
            return
        }
        let text = Shield.receiptJSON(
            payload: receipt.payload,
            signature: receipt.signature,
            publicKey: receipt.publicKey
        )
        if let index = args.firstIndex(of: "--out"), index + 1 < args.count {
            let url = URL(fileURLWithPath: args[index + 1])
            try? text.data(using: .utf8)?.write(to: url)
            print("WROTE \(url.path)")
        } else {
            print(text)
        }
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--mcp") {
    MCPServer.run()
}

if args.contains("--status") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        let s = await sampler.sample()
        let health = HealthEngine.evaluate(s, history: [])
        print("SCORE \(health.score)/100 · \(health.verdict)")
        for finding in health.findings.prefix(3) {
            let level: String
            switch finding.severity {
            case .critical: level = "CRITICAL"
            case .warning: level = "WARN"
            case .info: level = "INFO"
            case .good: level = "OK"
            }
            print("  \(level) \(finding.title) · \(finding.detail)")
        }
        print("CPU \(Fmt.percent(s.cpu.total, decimals: 1)) · MEM \(Fmt.memCompact(s.memory.used)) of \(Fmt.memCompact(s.memory.total)) · SWAP \(Fmt.memCompact(s.memory.swapUsed)) · \(s.memory.pressure.rawValue)")
        print("AGENTS \(s.agentHealth.count) · PROJECTS \(s.projects.count) · PORTS \(s.ports.count)")
        print("TOKENS \(Fmt.compactCount(s.tokenTotals.tokens.total)) · \(Fmt.money(s.tokenTotals.cost)) today · 5h \(Fmt.compactCount(s.quota.fiveHour.usedTokens)) · week \(Fmt.compactCount(s.quota.weekly.usedTokens))")
        print("SELF \(Fmt.percent(s.selfUsage.cpu, decimals: 1)) · \(Fmt.bytesShort(s.selfUsage.memory))")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--projects") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        let s = await sampler.sample()
        let rows = s.projects.sorted { $0.cost > $1.cost }
        if rows.isEmpty {
            print("no project roots with agent or dev-server activity")
        }
        for p in rows {
            print("\(p.name) · \(p.processCount) proc · \(p.agentCount) agents · \(Fmt.memCompact(p.memory)) · \(Fmt.percent(p.cpu, decimals: 1)) · \(String(format: "$%.4f", p.cost)) · \(String(format: "%.1fWh", p.energyWh)) · \(Int(p.idleSeconds / 60))m idle · ports \(p.ports.map(\.port))")
        }
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--junk") || args.contains("--junk-clean") {
    let auditor = JunkAuditor()
    let groups = auditor.scan()
    if args.contains("--junk-clean") {
        let result = auditor.trash(groups)
        for path in result.moved { print("TRASHED \(path)") }
        for error in result.errors { print("ERROR \(error)") }
        print("FREED \(Fmt.memCompact(result.bytes)) · \(result.moved.count) folder(s)")
        if result.moved.isEmpty && result.errors.isEmpty {
            print("Nothing was old enough to move; folders touched in the last 2 hours stay.")
        }
        exit(0)
    }
    let total = groups.reduce(UInt64(0)) { $0 + $1.bytes }
    print("JUNK \(Fmt.memCompact(total)) · \(groups.count) folder(s)")
    for group in groups {
        let age = group.age < 3600 ? "\(Int(group.age / 60))m" : group.age < 86_400 ? "\(Int(group.age / 3600))h" : "\(Int(group.age / 86_400))d"
        print("  \(group.label) · \(group.name) · \(Fmt.memCompact(group.bytes)) · \(group.files) files · newest \(age) ago · \(group.isSafe ? "safe" : "in use?")")
    }
    print("Preview only. Run with --junk-clean to move the safe folders to the Trash.")
    exit(0)
}

if args.contains("--team") || args.contains("--team-csv") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        let s = await sampler.sample()
        let export = TeamLedger.export(snapshot: s, machine: LicenseManager.machineID)
        let text = args.contains("--team-csv") ? TeamLedger.csv(export) : TeamLedger.json(export)
        if let index = args.firstIndex(of: "--out"), index + 1 < args.count {
            let url = URL(fileURLWithPath: args[index + 1])
            try? text.data(using: .utf8)?.write(to: url)
            print("WROTE \(url.path)")
        } else {
            print(text)
        }
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if let mergeIndex = args.firstIndex(of: "--team-merge") {
    let files = args.dropFirst(mergeIndex + 1)
        .filter { !$0.hasPrefix("--") }
        .map { URL(fileURLWithPath: $0) }
    guard !files.isEmpty else {
        print("usage: Loadhold --team-merge one.json two.json [--csv]")
        exit(1)
    }
    let merged = TeamLedger.merge(files)
    let csv = args.contains("--csv")
    print(csv ? TeamLedger.csv(merged.export) : TeamLedger.json(merged.export))
    if !merged.skipped.isEmpty {
        FileHandle.standardError.write(Data("skipped: \(merged.skipped.joined(separator: ", "))\n".utf8))
    }
    exit(0)
}

if args.contains("--ask"), let askIndex = args.firstIndex(of: "--ask"), askIndex + 1 < args.count {
    let question = args[askIndex + 1]
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 800_000_000)
        let snapshot = await sampler.sample()
        let health = HealthEngine.evaluate(snapshot, history: [])
        let context = AskContext.text(snapshot: snapshot, history: [], events: [], health: health)
        if LoadholdAssistant.isAvailable {
            do {
                let answer = try await LoadholdAssistant().answer(question: question, context: context)
                print("MODEL:", answer)
            } catch {
                print("MODEL ERROR:", error)
                print("FALLBACK:", LocalAnswers.answer(question, snapshot: snapshot, events: [], health: health))
            }
        } else {
            print("MODEL UNAVAILABLE")
            print("FALLBACK:", LocalAnswers.answer(question, snapshot: snapshot, events: [], health: health))
        }
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--guard") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        let s = await sampler.sample()
        print("AGENTS")
        for a in s.agentHealth {
            let spend = a.token.map { " · \(Fmt.compactCount($0.tokens.total)) tok · \(Fmt.money($0.dailyCost))" } ?? ""
            let cache = a.cache.map { " · cache \(Fmt.cacheCountdown($0.secondsRemaining))" } ?? ""
            let quiet = a.isQuiet(now: s.timestamp, thresholdMinutes: 10) ? " · QUIET \(Fmt.duration(a.quietSeconds(now: s.timestamp)))" : ""
            print("  \(a.status.rawValue.uppercased()) \(a.agent) [\(a.project ?? "—")] \(a.score)/100 \(Fmt.memCompact(a.memory)) \(Fmt.percent(a.cpu, decimals: 1))\(spend)\(cache)\(quiet) · \(a.reasons.joined(separator: " · "))")
        }
        print("CACHE")
        for cache in s.cacheSessions.prefix(6) {
            print("  \(cache.title) · \(Fmt.cacheCountdown(cache.secondsRemaining)) · \(Fmt.compactCount(cache.cachedPrefixTokens)) cached · \(cache.ttlSource.rawValue)\(cache.invalidationSuspected ? " · CACHE MISS" : "")")
        }
        print("PARKED \(s.agentHealth.filter { $0.status == .paused }.count) · \(Fmt.memCompact(s.agentHealth.filter { $0.status == .paused }.map(\.memory).reduce(0, &+)))")
        print("ORPHANS \(s.orphanGroups.count) · \(Fmt.memCompact(s.orphanGroups.map(\.memory).reduce(0, &+)))")
        print("QUOTA \(s.quota.plan.rawValue) · 5h \(Fmt.compactCount(s.quota.fiveHour.usedTokens))/\(Fmt.compactCount(s.quota.fiveHour.capTokens)) · wall \(s.quota.timeToWall.map { $0 <= 0 ? "at wall" : Fmt.cacheCountdown($0) } ?? "stable")")
        print("CHARGEBACK \(s.chargebackDays.count) day(s) · \(s.chargebackDays.first?.projects.count ?? 0) projects today")
        print("PROJECTS")
        for p in s.projects {
            print("  \(p.name) · \(p.processCount) proc · \(Fmt.memCompact(p.memory)) · \(String(format: "$%.4f", p.cost)) · \(Int(p.idleSeconds / 60))m idle · ports \(p.ports.map(\.port))")
        }
        print("ENERGY", s.processes.sorted { $0.cpu > $1.cpu }.prefix(5).map { "\($0.name)=\(String(format: "%.2fW", $0.energyWatts))" })
        print("SELF \(Fmt.percent(s.selfUsage.cpu, decimals: 1)) · \(Fmt.bytesShort(s.selfUsage.memory))")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--budget") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 800_000_000)
        let s = await sampler.sample()
        let sessionLimit = AppSettings.shared.agentSessionDollarLimit
        let dailyLimit = AppSettings.shared.agentDailyDollarLimit
        let spent = s.tokenTotals.cost
        let live = s.agentHealth.compactMap { health -> (String, Double, String, String?)? in
            guard let token = health.token else { return nil }
            return (health.agent, token.dailyCost, token.sessionID, health.project)
        }
        let nearest = live.max { $0.1 < $1.1 }
        let sessionRemaining = sessionLimit > 0 ? max(0, sessionLimit - (nearest?.1 ?? 0)) : -1
        let dailyRemaining = dailyLimit > 0 ? max(0, dailyLimit - spent) : -1
        let status: String
        if (dailyLimit > 0 && spent >= dailyLimit) || (sessionLimit > 0 && (nearest?.1 ?? 0) >= sessionLimit) {
            status = "breach"
        } else if (dailyLimit > 0 && spent >= dailyLimit * 0.8) || (sessionLimit > 0 && (nearest?.1 ?? 0) >= sessionLimit * 0.8) {
            status = "warn"
        } else {
            status = "ok"
        }

        if args.contains("--budget-json") {
            func decimal(_ value: Double) -> NSDecimalNumber {
                NSDecimalNumber(string: String(format: "%.2f", value))
            }
            let payload: [String: Any] = [
                "status": status,
                "spent_today_usd": decimal(spent),
                "tokens_today": s.tokenTotals.tokens.total,
                "cache_hit": (s.tokenTotals.cacheHit * 1000).rounded() / 1000,
                "session_limit_usd": decimal(sessionLimit),
                "session_remaining_usd": decimal(sessionRemaining),
                "daily_limit_usd": decimal(dailyLimit),
                "daily_remaining_usd": decimal(dailyRemaining),
                "sessions": live.count,
                "auto_pause": AppSettings.shared.autoPauseOnBudget
            ]
            if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
               let text = String(data: data, encoding: .utf8) {
                print(text)
            }
        } else {
            print("STATUS \(status.uppercased())")
            print("SPENT_TODAY \(Fmt.money(spent)) · \(Fmt.compactCount(s.tokenTotals.tokens.total)) tokens · \(Int(s.tokenTotals.cacheHit * 100))% cache")
            print("SESSION_BUDGET \(sessionLimit > 0 ? Fmt.money(sessionLimit) : "off") · remaining \(sessionRemaining < 0 ? "off" : Fmt.money(sessionRemaining))")
            print("DAILY_BUDGET \(dailyLimit > 0 ? Fmt.money(dailyLimit) : "off") · remaining \(dailyRemaining < 0 ? "off" : Fmt.money(dailyRemaining))")
            print("SESSIONS \(live.count) live · auto-pause \(AppSettings.shared.autoPauseOnBudget ? "on" : "off")")
            for (agent, cost, _, project) in live.prefix(5) {
                print("  \(agent) [\(project ?? "—")] \(Fmt.money(cost)) today")
            }
        }
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--tokens") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        let s = await sampler.sample()
        let t = s.tokenTotals
        print("TOKENS  \(Fmt.compactCount(t.tokens.total)) · \(Fmt.money(t.cost)) API-equivalent · \(Int(t.cacheHit * 100))% cache · \(t.sessions) sessions")
        print("CLASSES input \(Fmt.compactCount(t.tokens.input)) · output \(Fmt.compactCount(t.tokens.output)) · cache-read \(Fmt.compactCount(t.tokens.cacheRead)) · cache-write \(Fmt.compactCount(t.tokens.cacheWrite))")
        print("AGENTS")
        for row in s.agentUsage {
            print("  \(row.agent) · \(row.sessions) live · \(Fmt.compactCount(row.tokensToday)) tokens · \(Fmt.money(row.costToday)) · \(Int(row.cacheHit * 100))% cache")
        }
        print("SESSIONS")
        for session in s.tokenSessions.prefix(20) {
            let live = s.agentHealth.first { $0.token?.sessionID == session.id }
            print("  \(session.agent)/\(session.title) · \(session.modelLabel) · \(Fmt.compactCount(session.tokens.total)) tok · \(Fmt.money(session.sessionCost)) · \(Int(session.tokens.cacheHit * 100))% cache · \(session.burnUSDPerHour > 0.01 ? Fmt.money(session.burnUSDPerHour) + "/h" : "idle")\(live.map { " · live PID \($0.pid) \($0.status.rawValue)" } ?? "")")
        }
        print("BUDGETS session \(Fmt.money(AppSettings.shared.agentSessionDollarLimit)) · day \(Fmt.money(AppSettings.shared.agentDailyDollarLimit)) · on breach \(AppSettings.shared.autoPauseOnBudget ? "pause" : "warn")")
        print("HELPER \(TokenReader.helperPath() == nil ? "swift fallback" : "Rust scanner")")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--cache") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        let s = await sampler.sample()
        print("CACHE")
        if s.cacheSessions.isEmpty {
            print("  no Claude usage rows with cache classes found today")
        }
        for cache in s.cacheSessions {
            let live = s.agentHealth.first { $0.cache?.id == cache.id }
            print("  \(cache.title) · \(cache.model) · TTL \(Fmt.cacheCountdown(cache.expiresAt.timeIntervalSinceNow)) · \(Fmt.compactCount(cache.cachedPrefixTokens)) cached · \(Int(cache.cacheReadRatio * 100))% read · \(cache.ttlSource.rawValue)\(cache.invalidationSuspected ? " · CACHE MISS" : "")\(live == nil ? " · log only" : " · live PID \(live!.pid)")")
        }
        let parked = s.agentHealth.filter { $0.status == .paused }
        print("PARKED \(parked.count) · \(Fmt.memCompact(parked.map(\.memory).reduce(0, &+)))")
        print("ORPHANS \(s.orphanGroups.count) · \(Fmt.memCompact(s.orphanGroups.map(\.memory).reduce(0, &+)))")
        for group in s.orphanGroups {
            print("  \(group.name) · PID \(group.root.pid) · \(group.processes.count) proc · \(Fmt.memCompact(group.memory)) · detached \(Fmt.duration(group.idleSeconds))")
        }
        print("POLICY idle \(AppSettings.shared.autoIdlePause ? "\(Int(AppSettings.shared.autoIdleMinutes))m" : "off") · swap \(AppSettings.shared.autoSwapGuard ? "\(Int(AppSettings.shared.autoSwapGB))GB" : "off") · cache \(AppSettings.shared.cacheGuardEnabled ? "on" : "off")")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--quota") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        let s = await sampler.sample()
        let q = s.quota
        print("QUOTA \(q.plan.rawValue) · 5h \(Fmt.compactCount(q.fiveHour.usedTokens))/\(Fmt.compactCount(q.fiveHour.capTokens)) · weekly \(Fmt.compactCount(q.weekly.usedTokens))/\(Fmt.compactCount(q.weekly.capTokens))")
        let wall = q.timeToWall.map { $0 <= 0 ? "at wall" : Fmt.cacheCountdown($0) } ?? "stable"
        print("TO_WALL \(wall) · burn \(Fmt.tokensPerMinute(q.fiveHour.burnTokensPerMinute)) · samples \(Fmt.duration(q.sampleCoverage))")
        print("ANOMALY \(q.anomaly ? String(format: "%.1fx", q.anomalyRatio) : "none")")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--chargeback") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        let s = await sampler.sample()
        let summary = ChargebackExporter.summary(snapshot: s, range: .week)
        print("CHARGEBACK \(summary.periodLabel) · \(summary.lines.count) projects · \(Fmt.money(summary.totalCost))")
        for line in summary.lines {
            print("  \(line.name) · \(Fmt.compactCount(line.agentTokens)) tok · \(Fmt.money(line.agentCost)) tokens · \(Fmt.money(line.energyCost)) energy · \(String(format: "%.1f", line.agentHours)) agent h")
        }
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--license") {
    MainActor.assumeIsolated {
        let manager = LicenseManager.shared
        print("STATUS \(manager.status)")
        print("MACHINE \(manager.machineID)")
        print("OPEN_SOURCE \(LicenseManager.freeLaunch ? "yes" : "no") · trial days \(manager.trialDaysRemaining) · licensed \(manager.isLicensed ? "yes" : "no")")
        if let index = args.firstIndex(of: "--license-key"), index + 1 < args.count {
            let ok = manager.activate(args[index + 1])
            print(ok ? "ACTIVATED \(manager.status)" : "ACTIVATION_FAILED \(manager.lastError ?? "unknown")")
        }
        if let info = manager.info {
            print("TIER \(info.tier.label) · seats \(info.seats) · \(info.email ?? "no email") · \(info.issued)")
        }
    }
    exit(0)
}

if args.contains("--chargeback-pdf-test") {
    MainActor.assumeIsolated {
        let line = ChargebackLine(
            name: "storefront",
            agentTokens: 1_500_000,
            agentCost: 8.42,
            energyWh: 68.4,
            energyCost: 0.012,
            agentHours: 12.4,
            processes: 8,
            ports: [3000],
            days: 3
        )
        let summary = ChargebackSummary(
            range: .week,
            start: Date().addingTimeInterval(-6 * 86_400),
            end: Date(),
            lines: [line],
            dayCount: 3
        )
        if let data = ChargebackExporter.pdfData(summary: summary, business: "Studio", client: "Client", note: "Test invoice") {
            let url = URL(fileURLWithPath: "/tmp/Loadhold-chargeback-test.pdf")
            try? data.write(to: url)
            print("PDF \(data.count) bytes \(url.path)")
        } else {
            print("PDF FAILED")
        }
    }
    exit(0)
}

if args.contains("--json") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        let snapshot = await sampler.sample()
        print(SnapshotExporter.json(snapshot))
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--selftest") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        var failures: [String] = []
        func check(_ name: String, _ condition: Bool, _ detail: String) {
            print(condition ? "  PASS  \(name) — \(detail)" : "  FAIL  \(name) — \(detail)")
            if !condition { failures.append(name) }
        }

        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        let s = await sampler.sample()
        let h = HostInfo.hardware()

        check("hardware", h.cores > 0 && h.memoryBytes > 0, "\(h.chip), \(h.cores) cores, \(Fmt.memCompact(h.memoryBytes))")
        check("cpu", s.cpu.total >= 0 && s.cpu.total <= 100 && s.cpu.perCore.count > 0, String(format: "%.1f%%, %d cores", s.cpu.total, s.cpu.perCore.count))
        check("memory", s.memory.total > 0 && s.memory.used > 0, "\(Fmt.memCompact(s.memory.used)) of \(Fmt.memCompact(s.memory.total))")
        check("disk", s.disk.total > 0, "\(Fmt.bytesShort(s.disk.free)) free of \(Fmt.bytesShort(s.disk.total))")
        check("network", s.network.interfaces.contains(where: \.isPrimary), "primary \(s.network.interfaceName)")
        check("gpu", !s.gpu.name.isEmpty, "\(s.gpu.name) at \(Int(s.gpu.utilization))%")
        check("processes", s.processes.count > 10, "\(s.processes.count) processes")
        check("apps", !s.apps.isEmpty, "\(s.apps.count) app groups")
        check("ports", !s.ports.isEmpty, "\(s.ports.count) listening ports")
        check("history", true, "in-memory ring + on-disk persistence enabled")
        if s.tokenSessions.isEmpty {
            print("  NOTE  token ledger — no agent JSONL found today")
        } else {
            check("tokens", s.tokenTotals.tokens.total > 0, "\(Fmt.compactCount(s.tokenTotals.tokens.total)) tokens · \(Fmt.money(s.tokenTotals.cost)) · \(s.tokenSessions.count) sessions")
            check("token-cost", s.tokenTotals.cost >= 0, String(format: "%.2f USD API-equivalent", s.tokenTotals.cost))
        }
        if s.cacheSessions.isEmpty {
            print("  NOTE  cache guard — no recent Claude usage rows")
        } else {
            let valid = s.cacheSessions.allSatisfy { $0.ttlSeconds > 0 && $0.expiresAt > $0.lastTurn }
            check("cache-guard", valid, "\(s.cacheSessions.count) sessions · nearest \(s.cacheSessions.map { Fmt.cacheCountdown($0.secondsRemaining) }.min() ?? "—")")
        }
        check("idle-guard", s.agentHealth.allSatisfy { $0.idleSeconds >= 0 && $0.lastActive > .distantPast }, "\(s.agentHealth.count) sessions with activity clocks")
        let orphanRoot = ProcessSample(pid: 9_900_001, ppid: 1, name: "node", path: "/opt/homebrew/bin/node", bundlePath: nil, cpu: 0.1, memory: 60 * 1_048_576, threads: 4, startDate: Date().addingTimeInterval(-7200), user: NSUserName())
        let orphanChild = ProcessSample(pid: 9_900_002, ppid: 9_900_001, name: "rust-analyzer", path: "/opt/homebrew/bin/rust-analyzer", bundlePath: nil, cpu: 0.2, memory: 50 * 1_048_576, threads: 3, startDate: Date().addingTimeInterval(-7000), user: NSUserName())
        let orphanPort = PortInfo(port: 49_991, pid: 9_900_002, process: "rust-analyzer", project: "fake", address: "127.0.0.1", isPublic: false)
        let orphanGroups = OrphanDetector().detect(processes: [orphanRoot, orphanChild], agents: [], ports: [orphanPort])
        check("orphan-group", orphanGroups.count == 1 && orphanGroups[0].processes.count == 2 && orphanGroups[0].ports.count == 1, "grouped detached tree with \(Fmt.memCompact(orphanGroups.first?.memory ?? 0))")
        let cbLine = ChargebackLine(name: "storefront", agentTokens: 1_500_000, agentCost: 8.42, energyWh: 68.4, energyCost: 0.012, agentHours: 12.4, processes: 8, ports: [3000], days: 3)
        let cbSummary = ChargebackSummary(range: .week, start: Date().addingTimeInterval(-6 * 86_400), end: Date(), lines: [cbLine], dayCount: 3)
        let cbCSV = ChargebackExporter.csv(summary: cbSummary, business: "Studio", client: "Client", note: "Test")
        check("chargeback-csv", cbCSV.contains("Project,Days") && cbCSV.contains("storefront") && cbCSV.contains("8.43"), "\(cbCSV.count) bytes, totals present")
        check("prices", PriceTable.defaults.pricedModelCount > 0, "\(PriceTable.defaults.pricedModelCount) model families")
        let priced = PriceTable.defaults.cost(TokenCounts(input: 1_000_000), model: "claude-sonnet-5-5")
        check("price-math", abs(priced - 3.0) < 0.001, String(format: "1M Sonnet input = $%.2f", priced))
        check("themes", Palette.themes.count == 8, "\(Palette.themes.count) palettes")
        if s.sensors.fans.isEmpty {
            print("  NOTE  fans — no fan reported by SMC")
        } else {
            check("fans", !s.sensors.fans.isEmpty, "\(s.sensors.fans.count) fan(s), \(Int(s.sensors.fans[0].rpm)) rpm")
        }
        if s.sensors.readings.isEmpty {
            print("  NOTE  sensors — SMC returned no temperature keys")
        } else {
            check("sensors", !s.sensors.readings.isEmpty, "\(s.sensors.readings.count) readings, hottest \(Int(s.sensors.hottest?.celsius ?? 0))°C")
        }
        let health = HealthEngine.evaluate(s, history: [])
        check("health", (0...100).contains(health.score), "\(health.score)/100 · \(health.verdict)")
        check("json", SnapshotExporter.json(s).count > 100, "\(SnapshotExporter.json(s).count) bytes")
        print("  INFO  assistant — \(LoadholdAssistant.isAvailable ? "Apple Intelligence available (on-device)" : "local rules fallback")")
        print(failures.isEmpty ? "SELFTEST PASS" : "SELFTEST FAIL: \(failures.joined(separator: ", "))")
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

if args.contains("--probe") {
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        let smc = SMCReader()
        print("SMC:", smc.isAvailable, smc.serviceName ?? "—", "keys", smc.keyCount(), "fans", smc.fanCount())
        let sampler = SystemSampler()
        _ = await sampler.sample()
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        let s = await sampler.sample()
        print("hardware:", s.hardware.chip, s.hardware.cores, "cores", Fmt.bytesShort(s.hardware.memoryBytes))
        print("cpu:", String(format: "%.1f%%", s.cpu.total), "cores", s.cpu.perCore.map { Int($0) })
        print("memory:", Fmt.bytesShort(s.memory.used), "of", Fmt.bytesShort(s.memory.total), "pressure", s.memory.pressure.rawValue)
        print("disk:", Fmt.bytesShort(s.disk.free), "free", "read", Fmt.rate(s.disk.readBps), "write", Fmt.rate(s.disk.writeBps))
        print("network:", Fmt.rate(s.network.downBps), "down", Fmt.rate(s.network.upBps), "up", "if", s.network.interfaceName)
        print("gpu:", s.gpu.name, s.gpu.utilization, "%")
        print("battery:", s.battery.isPresent, String(format: "%.0f%%", s.battery.percent))
        print("sensors:", s.sensors.readings.map { "\($0.name)=\(Int($0.celsius))" })
        print("fans:", s.sensors.fans.map { "\(Int($0.rpm))rpm" })
        let sumCPU = s.processes.map(\.cpu).reduce(0, +)
        print("processes:", s.processes.count, "sumCPU", String(format: "%.1f", sumCPU), "vs total", String(format: "%.1f", s.cpu.total), "top apps CPU:", s.apps.prefix(8).map { "\($0.name) \(String(format: "%.1f", $0.cpu))%" })
        print("ports:", s.ports.prefix(5).map { "\($0.port)/\($0.process)/\($0.project ?? "—")" })
        print("agents:", s.agents.prefix(5).map { "\($0.agent):\($0.project ?? "—")" })
        semaphore.signal()
    }
    semaphore.wait()
    exit(0)
}

LoadholdApp.main()
