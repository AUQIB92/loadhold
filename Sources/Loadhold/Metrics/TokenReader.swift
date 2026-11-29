import Foundation
import SQLite3

/// Reads the CLIs' own JSONL logs into a per-session token ledger, prices it
/// locally, and attributes rows to live process trees. Best-effort by design:
/// formats are vendor-owned and every number carries its source.
final class TokenReader {
    private struct LedgerResult: Sendable {
        var sessions: [TokenSession] = []
        var totals = TokenTotals()
        var helperUsed = false
        var elapsedMS: Int = 0
    }

    private var cache: (date: Date, result: LedgerResult)?
    private var samples: [String: [(Date, Int, Double)]] = [:]
    private var burn: [String: (tokensPerMinute: Double, dollarsPerHour: Double)] = [:]
    private var prices = PriceTable.load()
    private var pricesModified: Date?
    private let iso = ISO8601DateFormatter()

    private let refreshInterval: TimeInterval = 45

    func ledger(now: Date = Date()) -> (sessions: [TokenSession], totals: TokenTotals) {
        if let cache, now.timeIntervalSince(cache.date) < refreshInterval {
            return (cache.result.sessions, cache.result.totals)
        }

        let result = read(now: now)
        cache = (now, result)
        updateBurn(result.sessions, now: now)
        return (applyBurn(result.sessions), result.totals)
    }

    /// Greedy, one-to-one attribution of live agent processes to token sessions.
    /// A wrong guess is worse than no guess, so an ambiguous row stays detached.
    func attribute(_ agents: [AgentSession], to sessions: [TokenSession]) -> [Int32: TokenSession] {
        guard !agents.isEmpty, !sessions.isEmpty else { return [:] }
        var remaining = sessions
        var result: [Int32: TokenSession] = [:]

        for agent in agents {
            let wanted = Self.family(for: agent.agent)
            let candidates = remaining.filter { session in
                guard session.agent == wanted else { return false }
                guard abs(session.updated.timeIntervalSinceNow) < 12 * 3600 else { return false }
                return session.started <= agent.startDate.addingTimeInterval(300)
            }

            let directory = agent.directory
            let ranked = candidates.sorted { lhs, rhs in
                score(lhs, agent: agent, directory: directory) > score(rhs, agent: agent, directory: directory)
            }

            guard let best = ranked.first, score(best, agent: agent, directory: directory) > 0 else { continue }
            result[agent.pid] = best
            remaining.removeAll { $0.id == best.id && $0.agent == best.agent }
        }
        return result
    }

    private func score(_ session: TokenSession, agent: AgentSession, directory: String?) -> Double {
        var value = 0.0
        if let directory, let cwd = session.cwd, !directory.isEmpty, !cwd.isEmpty {
            if directory == cwd { value += 100 }
            else if directory.hasPrefix(cwd + "/") || cwd.hasPrefix(directory + "/") { value += 60 }
        }
        if let project = agent.project, let sessionProject = session.project, project == sessionProject {
            value += 25
        }
        let age = abs(session.updated.timeIntervalSince(agent.startDate))
        value += max(0, 20 - age / 1800)
        return value
    }

    private func updateBurn(_ sessions: [TokenSession], now: Date) {
        for session in sessions {
            var rows = samples[session.id] ?? []
            if let last = rows.last, last.1 == session.tokens.total, now.timeIntervalSince(last.0) < 20 {
                continue
            }
            rows.append((now, session.tokens.total, session.dailyCost))
            rows.removeAll { now.timeIntervalSince($0.0) > 600 }
            samples[session.id] = rows

            guard rows.count >= 2, let first = rows.first, let last = rows.last else {
                burn[session.id] = (0, 0)
                continue
            }
            let span = last.0.timeIntervalSince(first.0)
            guard span >= 20 else {
                burn[session.id] = (0, 0)
                continue
            }
            let tokenRate = Double(last.1 - first.1) / span * 60
            let costRate = (last.2 - first.2) / span * 3600
            burn[session.id] = (max(0, tokenRate), max(0, costRate))
        }

        let live = Set(sessions.map(\.id))
        samples = samples.filter { live.contains($0.key) }
        burn = burn.filter { live.contains($0.key) }
    }

    private func applyBurn(_ sessions: [TokenSession]) -> [TokenSession] {
        sessions.map { session in
            var copy = session
            if let value = burn[session.id] {
                copy.burnTokensPerMinute = value.tokensPerMinute
                copy.burnUSDPerHour = value.dollarsPerHour
            }
            if Date().timeIntervalSince(session.updated) > 600 {
                copy.burnTokensPerMinute = 0
                copy.burnUSDPerHour = 0
            }
            return copy
        }
    }

    // MARK: - Reading

    private func reloadPricesIfNeeded() {
        let url = PriceTable.fileURL
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        guard modified != pricesModified else { return }
        prices = PriceTable.load()
        pricesModified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    private func read(now: Date) -> LedgerResult {
        reloadPricesIfNeeded()
        var result = readHelper(now: now) ?? readFallback(now: now) ?? LedgerResult()
        let opencode = readOpenCode(now: now)
        if !opencode.isEmpty {
            result.sessions += opencode
            result.sessions.sort { $0.updated > $1.updated }
            result.totals = totals(for: result.sessions, generated: result.totals.generated)
            result.helperUsed = true
        }
        return result
    }

    private func totals(for sessions: [TokenSession], generated: Date) -> TokenTotals {
        var totals = TokenTotals()
        totals.generated = generated
        for session in sessions {
            totals.tokens += session.tokens
            totals.cost += session.dailyCost
            totals.sessions += 1
            totals.turns += session.turns
            totals.byAgent[session.agent, default: TokenCounts()] += session.tokens
            totals.costByAgent[session.agent, default: 0] += session.dailyCost
        }
        return totals
    }

    // MARK: - OpenCode (SQLite)

    /// OpenCode stores authoritative per-session tokens and cost in its local
    /// SQLite database. Read-only; no schema migration, no writes, no network.
    private func readOpenCode(now: Date) -> [TokenSession] {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/share/opencode/opencode.db")
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }

        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            sqlite3_close(db)
            return []
        }
        defer { sqlite3_close(db) }

        let since = Int64(Calendar.current.startOfDay(for: now).timeIntervalSince1970 * 1000)
        let sql = """
        SELECT m.session_id, m.data, s.directory, s.time_created, s.cost
        FROM session_message m
        JOIN session_v2 s ON s.id = m.session_id
        WHERE m.type = 'assistant' AND m.time_created >= ?
        ORDER BY m.time_created ASC;
        """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            return []
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int64(statement, 1, since)

        struct Acc {
            var directory: String?
            var started: Int64
            var updated: Int64
            var tokens = TokenCounts()
            var cost: Double = 0
            var turns = 0
            var models: [String: TokenCounts] = [:]
            var modelCosts: [String: Double] = [:]
            var reportedCost: Double = 0
        }
        var rows: [String: Acc] = [:]

        while sqlite3_step(statement) == SQLITE_ROW {
            guard let idPointer = sqlite3_column_text(statement, 0),
                  let dataPointer = sqlite3_column_text(statement, 1)
            else { continue }
            let id = String(cString: idPointer)
            let raw = String(cString: dataPointer)
            guard let data = raw.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else { continue }

            let tokensObject = object["tokens"] as? [String: Any] ?? [:]
            let cache = tokensObject["cache"] as? [String: Any] ?? [:]
            let input = int(tokensObject["input"])
            let output = int(tokensObject["output"])
            let reasoning = int(tokensObject["reasoning"])
            let cacheRead = int(cache["read"])
            let cacheWrite = int(cache["write"])
            let delta = TokenCounts(
                input: input,
                output: output + reasoning,
                cacheRead: cacheRead,
                cacheWrite: cacheWrite
            )
            let cost = double(object["cost"])
            let model = (object["model"] as? [String: Any])?["id"] as? String ?? "opencode"
            let created = int64((object["time"] as? [String: Any])?["created"])
            let directory = sqlite3_column_text(statement, 2).map { String(cString: $0) }
            let sessionCreated = sqlite3_column_int64(statement, 3)
            let sessionCost = sqlite3_column_double(statement, 4)

            var acc = rows[id] ?? Acc(
                directory: directory,
                started: sessionCreated > 0 ? sessionCreated : created,
                updated: created
            )
            acc.directory = acc.directory ?? directory
            acc.updated = max(acc.updated, created)
            acc.tokens += delta
            acc.cost += cost
            acc.reportedCost = max(acc.reportedCost, sessionCost)
            acc.turns += 1
            acc.models[model, default: TokenCounts()] += delta
            acc.modelCosts[model, default: 0] += cost
            rows[id] = acc
        }

        return rows.map { id, acc in
            let models = acc.models.map { name, tokens in
                TokenModelUsage(name: name, tokens: tokens, cost: acc.modelCosts[name])
            }
            var session = TokenSession(
                id: id,
                agent: "opencode",
                project: acc.directory.map { URL(fileURLWithPath: $0).lastPathComponent },
                cwd: acc.directory,
                branch: nil,
                started: Date(timeIntervalSince1970: Double(acc.started) / 1000),
                updated: Date(timeIntervalSince1970: Double(acc.updated) / 1000),
                tokens: acc.tokens,
                turns: acc.turns,
                toolCalls: 0,
                models: models
            )
            // OpenCode writes an authoritative per-message cost and a cumulative
            // session total on session_v2. Use the total for the receipt and the
            // message sum for today's spend.
            session.reportedCost = acc.reportedCost > 0 ? acc.reportedCost : (acc.cost > 0 ? acc.cost : nil)
            session.dailyCost = acc.cost > 0 ? acc.cost : prices.cost(models: models)
            return session
        }
        .filter { $0.tokens.total > 0 || $0.dailyCost > 0 }
    }

    private func int(_ value: Any?) -> Int {
        (value as? NSNumber)?.intValue ?? 0
    }

    private func int64(_ value: Any?) -> Int64 {
        (value as? NSNumber)?.int64Value ?? 0
    }

    private func double(_ value: Any?) -> Double {
        (value as? NSNumber)?.doubleValue ?? 0
    }


    private func readHelper(now: Date) -> LedgerResult? {
        guard let helper = helperURL() else { return nil }
        let startOfDay = Calendar.current.startOfDay(for: now)
        let since = Int(startOfDay.timeIntervalSince1970)
        iso.formatOptions = [.withInternetDateTime]
        iso.timeZone = TimeZone(secondsFromGMT: 0)
        let sinceISO = iso.string(from: startOfDay)

        let process = Process()
        process.executableURL = helper
        process.arguments = ["--since", String(since), "--since-iso", sinceISO]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do { try process.run() } catch { return nil }

        DispatchQueue.global().asyncAfter(deadline: .now() + 20) {
            if process.isRunning { process.terminate() }
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }

        let decoder = JSONDecoder()
        guard let payload = try? decoder.decode(HelperPayload.self, from: data) else { return nil }

        let generated = payload.generated.map { Date(timeIntervalSince1970: $0 / 1000) } ?? now
        var sessions: [TokenSession] = []
        var totals = TokenTotals()
        totals.generated = generated

        for row in payload.sessions ?? [] {
            let models = (row.models ?? []).map { model in
                TokenModelUsage(
                    name: model.name,
                    tokens: TokenCounts(
                        input: model.input ?? 0,
                        output: model.output ?? 0,
                        cacheRead: model.cacheRead ?? 0,
                        cacheWrite: model.cacheWrite ?? 0
                    ),
                    cost: model.cost
                )
            }
            var session = TokenSession(
                id: row.id,
                agent: row.agent,
                project: row.project,
                cwd: row.cwd,
                branch: row.branch,
                started: Date(timeIntervalSince1970: (row.started ?? 0) / 1000),
                updated: Date(timeIntervalSince1970: (row.updated ?? 0) / 1000),
                tokens: TokenCounts(
                    input: row.input ?? 0,
                    output: row.output ?? 0,
                    cacheRead: row.cacheRead ?? 0,
                    cacheWrite: row.cacheWrite ?? 0
                ),
                turns: row.turns ?? 0,
                toolCalls: row.toolCalls ?? 0,
                models: models
            )
            session.reportedCost = row.cost
            session.dailyCost = prices.cost(models: models)
            if session.dailyCost == 0, let reported = row.cost, reported > 0 {
                // A vendor total is better than zero when the model is unpriced.
                session.dailyCost = reported
            }
            guard session.tokens.total > 0 || session.dailyCost > 0 || session.reportedCost != nil else { continue }
            sessions.append(session)
        }

        for session in sessions {
            totals.tokens += session.tokens
            totals.cost += session.dailyCost
            totals.sessions += 1
            totals.turns += session.turns
            totals.byAgent[session.agent, default: TokenCounts()] += session.tokens
            totals.costByAgent[session.agent, default: 0] += session.dailyCost
        }

        sessions.sort { $0.updated > $1.updated }
        return LedgerResult(sessions: sessions, totals: totals, helperUsed: true, elapsedMS: payload.elapsedMS ?? 0)
    }

    private func helperURL() -> URL? { Self.helperPath() }

    static func helperPath() -> URL? {
        var candidates: [URL] = []
        if let executable = Bundle.main.executableURL {
            candidates.append(executable.deletingLastPathComponent().appendingPathComponent("loadhold-tokens"))
            // .build/debug/Loadhold → ../../rust/...
            candidates.append(executable
                .deletingLastPathComponent()
                .appendingPathComponent("../../rust/loadhold-tokens/target/release/loadhold-tokens")
                .standardizedFileURL)
        }
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        candidates.append(cwd.appendingPathComponent("rust/loadhold-tokens/target/release/loadhold-tokens"))
        candidates.append(cwd.appendingPathComponent("Loadhold/rust/loadhold-tokens/target/release/loadhold-tokens"))
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    // MARK: - Fallback (no Rust helper)

    private func readFallback(now: Date) -> LedgerResult? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let roots = [
            ("claude", home.appendingPathComponent(".claude/projects")),
            ("codex", home.appendingPathComponent(".codex/sessions"))
        ]
        let startOfDay = Calendar.current.startOfDay(for: now)
        var sessions: [TokenSession] = []
        var files = 0

        for (agent, root) in roots {
            guard let enumerator = fm.enumerator(
                at: root,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for case let url as URL in enumerator {
                guard files < 40 else { break }
                guard url.pathExtension == "jsonl" else { continue }
                guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]),
                      let modified = values.contentModificationDate, modified >= startOfDay,
                      (values.fileSize ?? 0) < 60_000_000,
                      let data = try? Data(contentsOf: url),
                      let text = String(data: data, encoding: .utf8)
                else { continue }
                files += 1
                if let session = parseFallbackFile(text: text, agent: agent, name: url.deletingPathExtension().lastPathComponent, now: now) {
                    sessions.append(session)
                }
            }
        }

        guard !sessions.isEmpty else { return nil }
        var totals = TokenTotals()
        totals.generated = now
        for session in sessions {
            totals.tokens += session.tokens
            totals.cost += session.dailyCost
            totals.sessions += 1
            totals.turns += session.turns
            totals.byAgent[session.agent, default: TokenCounts()] += session.tokens
            totals.costByAgent[session.agent, default: 0] += session.dailyCost
        }
        sessions.sort { $0.updated > $1.updated }
        return LedgerResult(sessions: sessions, totals: totals, helperUsed: false, elapsedMS: 0)
    }

    private func parseFallbackFile(text: String, agent: String, name: String, now: Date) -> TokenSession? {
        var tokens = TokenCounts()
        var modelTokens: [String: TokenCounts] = [:]
        var cwd: String?
        var branch: String?
        var sessionID = name
        var started: Date?
        var updated: Date?
        var turns = 0
        var toolCalls = 0
        var reportedCost: Double?
        var seen = Set<String>()

        for line in text.split(separator: "\n") {
            guard let data = line.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else { continue }

            if let value = object["sessionId"] as? String { sessionID = value }
            if let value = object["cwd"] as? String { cwd = value }
            if let value = object["gitBranch"] as? String { branch = value }
            if let stamp = object["timestamp"] as? String, let date = parseISO(stamp) {
                if started == nil { started = date }
                updated = date
            }

            if agent == "claude" {
                let kind = object["type"] as? String ?? ""
                if kind == "cost-state" {
                    if let total = object["totalCostUSD"] as? Double { reportedCost = total }
                    if let start = object["startTime"] as? Double {
                        started = Date(timeIntervalSince1970: start / 1000)
                    }
                }
                guard kind == "assistant",
                      let message = object["message"] as? [String: Any],
                      let usage = message["usage"] as? [String: Any]
                else { continue }
                let model = message["model"] as? String ?? "unknown"
                if model == "<synthetic>" { continue }
                let request = object["requestId"] as? String ?? ""
                let messageID = message["id"] as? String ?? ""
                let key = request + ":" + messageID
                if !key.isEmpty, !seen.insert(key).inserted { continue }

                let delta = TokenCounts(
                    input: usage["input_tokens"] as? Int ?? 0,
                    output: usage["output_tokens"] as? Int ?? 0,
                    cacheRead: usage["cache_read_input_tokens"] as? Int ?? 0,
                    cacheWrite: usage["cache_creation_input_tokens"] as? Int ?? 0
                )
                tokens += delta
                modelTokens[model, default: TokenCounts()] += delta
                turns += 1
                if let content = message["content"] as? [[String: Any]] {
                    toolCalls += content.filter { $0["type"] as? String == "tool_use" }.count
                }
            } else {
                guard let payload = object["payload"] as? [String: Any] else { continue }
                if let cwdValue = payload["cwd"] as? String { cwd = cwdValue }
                if payload["type"] as? String == "token_count",
                   let info = payload["info"] as? [String: Any],
                   let usage = info["last_token_usage"] as? [String: Any] {
                    let cached = usage["cached_input_tokens"] as? Int ?? 0
                    let input = max(0, (usage["input_tokens"] as? Int ?? 0) - cached)
                    let delta = TokenCounts(
                        input: input,
                        output: usage["output_tokens"] as? Int ?? 0,
                        cacheRead: cached,
                        cacheWrite: 0
                    )
                    tokens += delta
                    modelTokens["codex", default: TokenCounts()] += delta
                    turns += 1
                }
            }
        }

        guard tokens.total > 0 || reportedCost != nil else { return nil }
        let models = modelTokens.map { TokenModelUsage(name: $0.key, tokens: $0.value, cost: nil) }
        var session = TokenSession(
            id: sessionID,
            agent: agent,
            project: cwd.map { URL(fileURLWithPath: $0).lastPathComponent },
            cwd: cwd,
            branch: branch,
            started: started ?? now,
            updated: updated ?? now,
            tokens: tokens,
            turns: turns,
            toolCalls: toolCalls,
            models: models
        )
        session.reportedCost = reportedCost
        session.dailyCost = prices.cost(models: models)
        return session
    }

    private func parseISO(_ value: String) -> Date? {
        if value.count > 20, value.hasSuffix("Z") {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) { return date }
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }

    private static func family(for display: String) -> String {
        switch display.lowercased() {
        case "claude": "claude"
        case "codex": "codex"
        case "cursor": "cursor"
        case "gemini": "gemini"
        case "aider": "aider"
        case "copilot": "copilot"
        case "goose": "goose"
        case "opencode": "opencode"
        default: display.lowercased()
        }
    }
}

// MARK: - Helper wire format

private struct HelperPayload: Decodable {
    var generated: Double?
    var elapsedMS: Int?
    var sessions: [HelperSession]?

    enum CodingKeys: String, CodingKey {
        case generated
        case elapsedMS = "elapsed_ms"
        case sessions
    }
}

private struct HelperSession: Decodable {
    var id: String
    var agent: String
    var project: String?
    var cwd: String?
    var branch: String?
    var started: Double?
    var updated: Double?
    var input: Int?
    var output: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var turns: Int?
    var toolCalls: Int?
    var cost: Double?
    var models: [HelperModel]?

    enum CodingKeys: String, CodingKey {
        case id, agent, project, cwd, branch, started, updated
        case input, output, turns
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case toolCalls = "tool_calls"
        case cost = "cost_usd"
        case models
    }
}

private struct HelperModel: Decodable {
    var name: String
    var input: Int?
    var output: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var cost: Double?

    enum CodingKeys: String, CodingKey {
        case name, input, output
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cost = "cost_usd"
    }
}
