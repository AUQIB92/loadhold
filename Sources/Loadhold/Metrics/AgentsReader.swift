import Foundation

final class AgentsReader {
    private static let agentNames: [(match: String, display: String)] = [
        ("claude", "Claude"),
        ("codex", "Codex"),
        ("cursor-agent", "Cursor"),
        ("gemini", "Gemini"),
        ("aider", "Aider"),
        ("copilot", "Copilot"),
        ("goose", "Goose"),
        ("opencode", "OpenCode")
    ]

    func sessions(processes: [ProcessSample], workingDirectories: [Int32: String]) -> [AgentSession] {
        // One card per session, not per helper. A child process that is itself
        // an agent binary belongs to the parent's tree, not a second session.
        let agentPIDs = Set(processes.compactMap { match(for: $0) == nil ? nil : $0.pid })

        return processes.compactMap { process in
            // Only command-line agents. Desktop apps and their helpers have a bundle.
            guard process.bundlePath == nil else { return nil }
            guard let match = match(for: process) else { return nil }
            guard !agentPIDs.contains(process.ppid) else { return nil }

            let project = workingDirectories[process.pid].flatMap { path -> String? in
                let home = FileManager.default.homeDirectoryForCurrentUser.path
                if path == "/" || path == home { return nil }
                return URL(fileURLWithPath: path).lastPathComponent
            }
            return AgentSession(
                pid: process.pid,
                agent: match.display,
                project: project,
                directory: workingDirectories[process.pid],
                memory: process.memory,
                cpu: process.cpu,
                startDate: process.startDate
            )
        }
        .sorted { $0.memory > $1.memory }
    }

    private func match(for process: ProcessSample) -> (match: String, display: String)? {
        let name = process.name.lowercased()
        return Self.agentNames.first { name == $0.match || name.hasPrefix($0.match + "-") }
    }

    // MARK: - Local token accounting

    /// Sums token usage recorded by the CLIs themselves for today. This never
    /// leaves the Mac and is best-effort: formats are vendor-owned.
    private var helperCache: (date: Date, claude: Int, codex: Int)?

    func usage(sessions: [AgentSession]) -> [AgentUsage] {
        let totals = tokenTotals()
        let claude = totals.claude
        let codex = totals.codex
        var result: [AgentUsage] = []
        let agents = Set(sessions.map(\.agent))

        for agent in ["Claude", "Codex", "Cursor", "Gemini"] {
            let tokens = agent == "Claude" ? claude : (agent == "Codex" ? codex : 0)
            let count = sessions.filter { $0.agent == agent }.count
            guard count > 0 || tokens > 0 || agents.contains(agent) else { continue }
            result.append(AgentUsage(
                agent: agent,
                sessions: count,
                tokensToday: tokens,
                plan: nil,
                limitNote: tokens > 0 ? nil : "No local usage log",
                resets: nil
            ))
        }
        return result
    }

    /// The bundled Rust scanner is used when present; the Swift parser is the
    /// fallback so a source-only build or a missing toolchain still works.
    private func tokenTotals() -> (claude: Int, codex: Int) {
        let now = Date()
        if let cache = helperCache, now.timeIntervalSince(cache.date) < 90 {
            return (cache.claude, cache.codex)
        }
        if let helper = helperURL() {
            let startOfDay = Calendar.current.startOfDay(for: now)
            let since = Int(startOfDay.timeIntervalSince1970)
            if let data = runHelper(helper, since: since),
               let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let claude = object["claude"] as? Int ?? 0
                let codex = object["codex"] as? Int ?? 0
                helperCache = (now, claude, codex)
                return (claude, codex)
            }
        }
        let claude = claudeUsage()
        let codex = codexUsage()
        helperCache = (now, claude, codex)
        return (claude, codex)
    }

    private func helperURL() -> URL? {
        guard let executable = Bundle.main.executableURL else { return nil }
        let candidate = executable.deletingLastPathComponent().appendingPathComponent("loadhold-tokens")
        return FileManager.default.isExecutableFile(atPath: candidate.path) ? candidate : nil
    }

    private func runHelper(_ url: URL, since: Int) -> Data? {
        let process = Process()
        process.executableURL = url
        process.arguments = ["--since", String(since)]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do { try process.run() } catch { return nil }
        let deadline = Date().addingTimeInterval(12)
        while process.isRunning, Date() < deadline { usleep(20_000) }
        if process.isRunning {
            process.terminate()
            return nil
        }
        return pipe.fileHandleForReading.readDataToEndOfFile()
    }

    private func claudeUsage() -> Int {
        let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/projects")
        return sumUsage(in: root, agent: "claude")
    }

    private func codexUsage() -> Int {
        let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/sessions")
        return sumUsage(in: root, agent: "codex")
    }

    private func sumUsage(in root: URL, agent: String) -> Int {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey], options: [.skipsHiddenFiles]) else { return 0 }
        let startOfDay = Calendar.current.startOfDay(for: Date())
        var total = 0
        var files = 0

        for case let url as URL in enumerator {
            guard url.pathExtension == "jsonl" else { continue }
            guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]),
                  let modified = values.contentModificationDate, modified >= startOfDay,
                  (values.fileSize ?? 0) < 40_000_000 else { continue }
            files += 1
            guard files < 40 else { break }
            guard let handle = try? FileHandle(forReadingFrom: url) else { continue }
            defer { try? handle.close() }
            let data = handle.readDataToEndOfFile()
            guard let text = String(data: data, encoding: .utf8) else { continue }
            for line in text.split(separator: "\n") {
                guard let lineData = line.data(using: .utf8),
                      let object = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else { continue }
                total += tokens(in: object, agent: agent)
            }
        }
        return total
    }

    private func tokens(in object: [String: Any], agent: String) -> Int {
        if agent == "claude" {
            if let message = object["message"] as? [String: Any],
               let usage = message["usage"] as? [String: Any] {
                let input = usage["input_tokens"] as? Int ?? 0
                let output = usage["output_tokens"] as? Int ?? 0
                let cacheCreate = usage["cache_creation_input_tokens"] as? Int ?? 0
                let cacheRead = usage["cache_read_input_tokens"] as? Int ?? 0
                return input + output + cacheCreate + cacheRead
            }
            return 0
        }

        // Codex token_count events carry cumulative totals; only count the delta fields when present.
        if let payload = object["payload"] as? [String: Any],
           let info = payload["info"] as? [String: Any],
           let usage = info["last_token_usage"] as? [String: Any] {
            return (usage["input_tokens"] as? Int ?? 0) + (usage["output_tokens"] as? Int ?? 0)
        }
        return 0
    }
}
