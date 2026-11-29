import Foundation

/// Minimal MCP server over stdio. Any agent that speaks MCP can read the same
/// snapshot the UI shows, check its own budget, and ask Loadhold to pause or
/// resume a session tree.
///
/// Read-only by default. `pause`/`resume` require an explicit pid from
/// `loadhold_agents`, and every paused pid is resumed when the server exits.
enum MCPServer {
    private final class Box: @unchecked Sendable {
        var snapshot: MetricSnapshot?
    }

    private static var paused: Set<Int32> = []

    static func run() -> Never {
        let sampler = SystemSampler()
        var cache: (Date, MetricSnapshot)?

        func currentSnapshot() -> MetricSnapshot? {
            if let cache, Date().timeIntervalSince(cache.0) < 3 { return cache.1 }
            let semaphore = DispatchSemaphore(value: 0)
            let box = Box()
            Task.detached {
                box.snapshot = await sampler.sample()
                semaphore.signal()
            }
            semaphore.wait()
            if let value = box.snapshot {
                cache = (Date(), value)
                return value
            }
            return nil
        }

        func object(_ value: Any) -> [String: Any] { value as? [String: Any] ?? [:] }

        func respond(_ id: Any?, _ result: Any) {
            write(["jsonrpc": "2.0", "id": id ?? NSNull(), "result": result])
        }

        func fail(_ id: Any?, _ code: Int, _ message: String) {
            write(["jsonrpc": "2.0", "id": id ?? NSNull(), "error": ["code": code, "message": message]])
        }

        func write(_ payload: [String: Any]) {
            guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  var text = String(data: data, encoding: .utf8)
            else { return }
            text += "\n"
            FileHandle.standardOutput.write(text.data(using: .utf8) ?? Data())
        }

        func toolText(_ value: Any) -> [String: Any] {
            let data = (try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .prettyPrinted])) ?? Data()
            let text = String(data: data, encoding: .utf8) ?? "{}"
            return ["content": [["type": "text", "text": text]]]
        }

        let tools: [[String: Any]] = [
            [
                "name": "loadhold_status",
                "description": "The current Loadhold Score, verdict, top finding, CPU, memory, swap and today's tokens.",
                "inputSchema": ["type": "object", "properties": [:]]
            ],
            [
                "name": "loadhold_agents",
                "description": "Live coding-agent sessions with project, risk score, memory, CPU and reasons.",
                "inputSchema": ["type": "object", "properties": [:]]
            ],
            [
                "name": "loadhold_projects",
                "description": "The project ledger: CPU, memory, energy, token cost and idle time per project.",
                "inputSchema": ["type": "object", "properties": [:]]
            ],
            [
                "name": "loadhold_budget",
                "description": "Session and daily dollar budget status from local logs, with remaining amounts.",
                "inputSchema": ["type": "object", "properties": [:]]
            ],
            [
                "name": "loadhold_tokens",
                "description": "Today's token ledger by agent and session, with API-equivalent cost and burn rate.",
                "inputSchema": ["type": "object", "properties": [:]]
            ],
            [
                "name": "loadhold_junk",
                "description": "Agent scratch folders with size, age and whether they are safe to trash.",
                "inputSchema": ["type": "object", "properties": [:]]
            ],
            [
                "name": "loadhold_pause",
                "description": "Pause a live agent tree with SIGSTOP. Reversible; find the pid in loadhold_agents.",
                "inputSchema": [
                    "type": "object",
                    "properties": ["pid": ["type": "integer", "description": "Root pid of the agent session"]],
                    "required": ["pid"]
                ]
            ],
            [
                "name": "loadhold_resume",
                "description": "Resume a paused agent tree with SIGCONT.",
                "inputSchema": [
                    "type": "object",
                    "properties": ["pid": ["type": "integer", "description": "Root pid of the agent session"]],
                    "required": ["pid"]
                ]
            ]
        ]

        while let line = readLine(strippingNewline: true) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty,
                  let data = trimmed.data(using: .utf8),
                  let message = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else { continue }

            let id = message["id"]
            let method = message["method"] as? String ?? ""
            let params = object(message["params"])

            switch method {
            case "initialize":
                respond(id, [
                    "protocolVersion": "2024-11-05",
                    "capabilities": ["tools": [:]],
                    "serverInfo": ["name": "loadhold", "version": "1.0"]
                ])
            case "notifications/initialized":
                continue
            case "ping":
                respond(id, [:])
            case "tools/list":
                respond(id, ["tools": tools])
            case "tools/call":
                let name = params["name"] as? String ?? ""
                let args = object(params["arguments"])
                guard let snapshot = currentSnapshot() else {
                    fail(id, -32000, "Loadhold could not read a snapshot")
                    continue
                }
                switch name {
                case "loadhold_status":
                    let health = HealthEngine.evaluate(snapshot, history: [])
                    let top = snapshot.agentHealth.max { $0.score < $1.score }
                    var payload: [String: Any] = [
                        "score": health.score,
                        "verdict": health.verdict,
                        "cpu": rounded(snapshot.cpu.total),
                        "memory_used_gb": rounded(Double(snapshot.memory.used) / 1_073_741_824),
                        "memory_pressure": snapshot.memory.pressure.rawValue,
                        "swap_used_gb": rounded(Double(snapshot.memory.swapUsed) / 1_073_741_824),
                        "agents": snapshot.agentHealth.count,
                        "tokens_today": snapshot.tokenTotals.tokens.total,
                        "cost_today_usd": rounded(snapshot.tokenTotals.cost),
                        "quota_5h_used": snapshot.quota.fiveHour.usedTokens,
                        "quota_5h_cap": snapshot.quota.fiveHour.capTokens,
                        "quota_weekly_used": snapshot.quota.weekly.usedTokens,
                        "quota_weekly_cap": snapshot.quota.weekly.capTokens
                    ]
                    if let top {
                        payload["top_agent"] = [
                            "agent": top.agent,
                            "pid": Int(top.pid),
                            "project": top.project ?? NSNull(),
                            "score": top.score,
                            "status": top.status.rawValue,
                            "reasons": top.reasons
                        ]
                    }
                    respond(id, toolText(payload))
                case "loadhold_agents":
                    let rows: [[String: Any]] = snapshot.agentHealth.map { agent in
                        [
                            "pid": Int(agent.pid),
                            "agent": agent.agent,
                            "project": agent.project ?? NSNull(),
                            "status": agent.status.rawValue,
                            "score": agent.score,
                            "cpu": rounded(agent.cpu),
                            "memory_gb": rounded(Double(agent.memory) / 1_073_741_824),
                            "processes": agent.processCount,
                            "idle_seconds": Int(agent.idleSeconds),
                            "tokens": agent.token?.tokens.total ?? 0,
                            "cost_usd": rounded(agent.token?.sessionCost ?? 0),
                            "reasons": agent.reasons
                        ]
                    }
                    respond(id, toolText(["agents": rows]))
                case "loadhold_projects":
                    let rows: [[String: Any]] = snapshot.projects.map { project in
                        [
                            "name": project.name,
                            "cpu": rounded(project.cpu),
                            "memory_gb": rounded(Double(project.memory) / 1_073_741_824),
                            "energy_wh": rounded(project.energyWh),
                            "cost_usd": rounded(project.cost),
                            "agents": project.agentCount,
                            "agent_tokens": project.agentTokens,
                            "idle_seconds": Int(project.idleSeconds),
                            "ports": project.ports.map(\.port)
                        ]
                    }
                    respond(id, toolText(["projects": rows]))
                case "loadhold_budget":
                    let sessionLimit = AppSettings.shared.agentSessionDollarLimit
                    let dailyLimit = AppSettings.shared.agentDailyDollarLimit
                    let spent = snapshot.tokenTotals.cost
                    let nearest = snapshot.agentHealth.compactMap(\.token).map(\.dailyCost).max() ?? 0
                    respond(id, toolText([
                        "status": budgetStatus(spent: spent, nearest: nearest, sessionLimit: sessionLimit, dailyLimit: dailyLimit),
                        "spent_today_usd": rounded(spent),
                        "session_limit_usd": rounded(sessionLimit),
                        "session_remaining_usd": rounded(max(0, sessionLimit - nearest)),
                        "daily_limit_usd": rounded(dailyLimit),
                        "daily_remaining_usd": rounded(max(0, dailyLimit - spent)),
                        "auto_pause": AppSettings.shared.autoPauseOnBudget
                    ]))
                case "loadhold_tokens":
                    let agents: [[String: Any]] = snapshot.agentUsage.map { row in
                        [
                            "agent": row.agent,
                            "sessions": row.sessions,
                            "tokens": row.tokensToday,
                            "cost_usd": rounded(row.costToday),
                            "cache_hit": rounded(row.cacheHit)
                        ]
                    }
                    let sessions: [[String: Any]] = snapshot.tokenSessions.prefix(20).map { session in
                        [
                            "agent": session.agent,
                            "project": session.title,
                            "model": session.modelLabel,
                            "tokens": session.tokens.total,
                            "cost_usd": rounded(session.sessionCost),
                            "burn_usd_per_hour": rounded(session.burnUSDPerHour)
                        ]
                    }
                    respond(id, toolText([
                        "total_tokens": snapshot.tokenTotals.tokens.total,
                        "cost_usd": rounded(snapshot.tokenTotals.cost),
                        "cache_hit": rounded(snapshot.tokenTotals.cacheHit),
                        "by_agent": agents,
                        "sessions": sessions,
                        "days": snapshot.tokenDays.map {
                            ["day": ISO8601DateFormatter().string(from: $0.day), "tokens": $0.tokens, "cost_usd": rounded($0.cost)]
                        }
                    ]))
                case "loadhold_junk":
                    let groups = JunkAuditor().scan()
                    respond(id, toolText(["groups": groups.map {
                        [
                            "name": $0.name,
                            "path": $0.path,
                            "bytes": $0.bytes,
                            "files": $0.files,
                            "agent": $0.label,
                            "newest": ISO8601DateFormatter().string(from: $0.newest),
                            "safe": $0.isSafe
                        ]
                    }]))
                case "loadhold_pause":
                    guard let pid = (args["pid"] as? NSNumber)?.int32Value, pid > 0 else {
                        fail(id, -32602, "pid is required")
                        continue
                    }
                    let semaphore = DispatchSemaphore(value: 0)
                    Task.detached {
                        await sampler.pauseAgent(pid)
                        semaphore.signal()
                    }
                    semaphore.wait()
                    paused.insert(pid)
                    respond(id, toolText(["paused": Int(pid), "signal": "SIGSTOP", "reversible": true]))
                case "loadhold_resume":
                    guard let pid = (args["pid"] as? NSNumber)?.int32Value, pid > 0 else {
                        fail(id, -32602, "pid is required")
                        continue
                    }
                    let semaphore = DispatchSemaphore(value: 0)
                    Task.detached {
                        await sampler.resumeAgent(pid)
                        semaphore.signal()
                    }
                    semaphore.wait()
                    paused.remove(pid)
                    respond(id, toolText(["resumed": Int(pid), "signal": "SIGCONT"]))
                default:
                    fail(id, -32601, "Unknown tool: \(name)")
                }
            default:
                if id != nil {
                    fail(id, -32601, "Unknown method: \(method)")
                }
            }
        }

        // Never leave an agent stopped because the MCP client went away.
        for pid in paused { kill(pid, SIGCONT) }
        exit(0)
    }

    private static func budgetStatus(spent: Double, nearest: Double, sessionLimit: Double, dailyLimit: Double) -> String {
        if (dailyLimit > 0 && spent >= dailyLimit) || (sessionLimit > 0 && nearest >= sessionLimit) { return "breach" }
        if (dailyLimit > 0 && spent >= dailyLimit * 0.8) || (sessionLimit > 0 && nearest >= sessionLimit * 0.8) { return "warn" }
        return "ok"
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}
