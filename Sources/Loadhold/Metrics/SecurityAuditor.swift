import Foundation

/// Local exposure audit. It reads the agents' own configuration files, counts
/// readable credential files (never their contents), inventories MCP servers,
/// checks the agent tree's code signature and scans the local transcripts for
/// secret-shaped strings. Nothing leaves the Mac.
struct ExposureFinding: Sendable, Equatable, Identifiable {
    enum Level: Int, Sendable, Comparable, CaseIterable {
        case critical = 0, high = 1, medium = 2, info = 3
        var label: String {
            switch self {
            case .critical: "critical"
            case .high: "high"
            case .medium: "medium"
            case .info: "info"
            }
        }
        static func < (lhs: Level, rhs: Level) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    var id: String { title }
    var title: String
    var detail: String
    var level: Level
    var weight: Int
    var symbol: String
}

struct ExposureReport: Sendable, Equatable {
    var score: Int = 100
    var findings: [ExposureFinding] = []
    var credentialCount: Int = 0
    var mcpServers: [String] = []
    var leakCount: Int = 0
    var exposedPorts: Int = 0
    var unsignedAgents = 0
    var checkedAt: Date = .distantPast
    var checked = false

    var grade: String {
        switch score {
        case 90...100: "Locked down"
        case 70..<90: "Mostly closed"
        case 50..<70: "Open doors"
        default: "Wide open"
        }
    }
}

final class SecurityAuditor {
    private let fm = FileManager.default

    func audit(
        agents: [AgentSession],
        ports: [PortInfo],
        processes: [ProcessSample] = [],
        now: Date = Date()
    ) -> ExposureReport {
        var report = ExposureReport()
        report.checkedAt = now
        report.checked = true
        var findings: [ExposureFinding] = []

        func add(_ finding: ExposureFinding) { findings.append(finding) }

        // 1. Claude Code configuration.
        let claudeSettings = home(".claude/settings.json")
        if let json = json(claudeSettings) {
            let permissions = json["permissions"] as? [String: Any] ?? [:]
            let mode = permissions["defaultMode"] as? String ?? ""
            if mode == "bypassPermissions" {
                add(ExposureFinding(
                    title: "Claude Code is set to bypass permissions",
                    detail: "~/.claude/settings.json sets permissions.defaultMode to bypassPermissions. Every tool call is auto-approved.",
                    level: .critical, weight: 25, symbol: "lock.open.trianglebadge.exclamationmark"
                ))
            }
            if let allow = permissions["allow"] as? [String] {
                let broad = allow.contains { $0 == "*" || $0 == "Bash(*)" || $0.hasPrefix("Bash(*)") }
                if broad {
                    add(ExposureFinding(
                        title: "Claude Code allows every Bash command",
                        detail: "The allow list contains a wildcard shell rule. A prompt-injected command inherits the shell.",
                        level: .high, weight: 15, symbol: "terminal"
                    ))
                }
            }
            if json["enableAllProjectMcpServers"] as? Bool == true {
                add(ExposureFinding(
                    title: "Every project MCP server is auto-trusted",
                    detail: "enableAllProjectMcpServers is true, so a cloned repo can add tool servers without a prompt.",
                    level: .high, weight: 12, symbol: "server.rack"
                ))
            }
            if (json["hooks"] as? [String: Any])?.isEmpty == false {
                add(ExposureFinding(
                    title: "Claude Code hooks are installed",
                    detail: "Hooks run commands on tool events. Loadhold can add a fail-closed guard with `Loadhold --hook-snippet`.",
                    level: .info, weight: 0, symbol: "checkmark.shield"
                ))
            }
        }

        // 2. MCP inventory.
        var servers = Set<String>()
        if let global = json(home(".claude.json")) {
            if let list = global["mcpServers"] as? [String: Any] {
                servers.formUnion(list.keys)
            }
            if let projects = global["projects"] as? [String: Any] {
                for (_, value) in projects {
                    if let entry = value as? [String: Any],
                       let list = entry["mcpServers"] as? [String: Any] {
                        servers.formUnion(list.keys)
                    }
                }
            }
        }
        for agent in agents.prefix(4) {
            guard let cwd = agent.directory else { continue }
            if let project = json(URL(fileURLWithPath: cwd).appendingPathComponent(".mcp.json")),
               let list = project["mcpServers"] as? [String: Any] {
                servers.formUnion(list.keys)
            }
        }
        if let text = try? String(contentsOf: home(".codex/config.toml"), encoding: .utf8) {
            for line in text.split(separator: "\n") where line.contains("[mcp_servers.") {
                let name = line.replacingOccurrences(of: "[mcp_servers.", with: "")
                    .replacingOccurrences(of: "]", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if !name.isEmpty { servers.insert(name) }
            }
        }
        report.mcpServers = servers.sorted()
        if !servers.isEmpty {
            add(ExposureFinding(
                title: "\(servers.count) MCP server\(servers.count == 1 ? "" : "s") can call tools",
                detail: servers.prefix(6).joined(separator: ", ") + (servers.count > 6 ? "…" : "") + ". A poisoned tool description can redirect a session.",
                level: .medium, weight: min(12, servers.count * 4), symbol: "server.rack"
            ))
        }

        // 3. Codex sandbox posture.
        if let text = try? String(contentsOf: home(".codex/config.toml"), encoding: .utf8) {
            if text.contains("approval_policy = \"never\"") {
                add(ExposureFinding(
                    title: "Codex never asks for approval",
                    detail: "~/.codex/config.toml sets approval_policy = \"never\". Commands run without a prompt.",
                    level: .critical, weight: 20, symbol: "lock.open"
                ))
            }
            if text.contains("danger-full-access") {
                add(ExposureFinding(
                    title: "Codex runs with full disk access",
                    detail: "sandbox_mode is danger-full-access: file and network restrictions are off.",
                    level: .critical, weight: 20, symbol: "externaldrive.badge.xmark"
                ))
            }
        }

        // 4. Readable credentials.
        let credentialPaths = [
            ".ssh/id_rsa", ".ssh/id_ed25519", ".ssh/config", ".aws/credentials",
            ".config/gh/hosts.yml", ".npmrc", ".git-credentials", ".netrc",
            ".docker/config.json", ".claude/.credentials.json", ".codex/auth.json",
            ".gemini/oauth_creds.json"
        ]
        let reachable = credentialPaths.filter { fm.isReadableFile(atPath: home($0).path) }
        report.credentialCount = reachable.count
        if !reachable.isEmpty && !agents.isEmpty {
            add(ExposureFinding(
                title: "\(reachable.count) credential file\(reachable.count == 1 ? " is" : "s are") readable by agents",
                detail: "Includes \(reachable.prefix(3).joined(separator: ", ")). Loadhold never opens them; `Loadhold run -- <agent>` denies these paths.",
                level: reachable.count >= 4 ? .high : .medium,
                weight: min(18, reachable.count * 3),
                symbol: "key.horizontal"
            ))
        }

        // 5. Signature of the live agent tree (best effort, cached per run).
        var unsigned = 0
        var seenPaths = Set<String>()
        for agent in agents where unsigned < 3 {
            guard let path = processes.first(where: { $0.pid == agent.pid })?.path,
                  seenPaths.insert(path).inserted
            else { continue }
            if !isSigned(path) { unsigned += 1 }
        }
        report.unsignedAgents = unsigned
        if unsigned > 0 {
            add(ExposureFinding(
                title: "\(unsigned) agent binar\(unsigned == 1 ? "y is" : "ies are") unsigned",
                detail: "An unsigned helper in the tree cannot be attributed to a vendor. Prefer the vendor's notarized CLI.",
                level: .medium, weight: 8, symbol: "signature"
            ))
        }

        // 6. Local transcript leak scan.
        let leaks = scanLeaks(now: now)
        report.leakCount = leaks.count
        if let first = leaks.first {
            add(ExposureFinding(
                title: "\(leaks.count) secret-shaped string\(leaks.count == 1 ? "" : "s") in local agent logs",
                detail: "First: \(first.file) · \(first.kind). Loadhold counts matches; it never prints the value.",
                level: .critical, weight: 18, symbol: "exclamationmark.shield"
            ))
        }

        // 7. Exposed agent ports.
        let agentPids = Set(agents.map(\.pid))
        let exposed = ports.filter { $0.isPublic && agentPids.contains($0.pid) }
        report.exposedPorts = exposed.count
        if !exposed.isEmpty {
            add(ExposureFinding(
                title: "\(exposed.count) agent port\(exposed.count == 1 ? "" : "s") reachable from the network",
                detail: exposed.prefix(4).map { "\($0.port)/\($0.process)" }.joined(separator: ", ") + " · bind to 127.0.0.1 unless a device needs it.",
                level: .high, weight: 10, symbol: "network.badge.shield.half.filled"
            ))
        }

        findings.sort { $0.level < $1.level }
        report.findings = findings
        report.score = max(0, min(100, 100 - findings.reduce(0) { $0 + $1.weight }))
        return report
    }

    // MARK: - Helpers

    private func home(_ relative: String) -> URL {
        fm.homeDirectoryForCurrentUser.appendingPathComponent(relative)
    }

    private func json(_ url: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return object
    }

    private func isSigned(_ path: String) -> Bool {
        guard fm.isExecutableFile(atPath: path) else { return true }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        process.arguments = ["--verify", "--strict", path]
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        do { try process.run() } catch { return false }
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
            if process.isRunning { process.terminate() }
        }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    struct Leak: Sendable, Equatable {
        var file: String
        var kind: String
    }

    private func scanLeaks(now: Date) -> [Leak] {
        let roots = [home(".claude/projects"), home(".codex/sessions")]
        let startOfDay = Calendar.current.startOfDay(for: now)
        let patterns: [(String, NSRegularExpression)] = [
            ("OpenAI-style sk- key", try! NSRegularExpression(pattern: "sk-[A-Za-z0-9_-]{20,}")),
            ("AWS access key", try! NSRegularExpression(pattern: "AKIA[0-9A-Z]{16}")),
            ("GitHub token", try! NSRegularExpression(pattern: "gh[pousr]_[A-Za-z0-9]{20,}")),
            ("private key block", try! NSRegularExpression(pattern: "-----BEGIN (RSA |OPENSSH |EC )?PRIVATE KEY-----"))
        ]
        var leaks: [Leak] = []
        var files = 0
        var bytes = 0

        for root in roots {
            guard let enumerator = fm.enumerator(
                at: root,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
                options: [.skipsHiddenFiles]
            ) else { continue }
            for case let url as URL in enumerator {
                guard files < 30, bytes < 24_000_000 else { break }
                guard url.pathExtension == "jsonl",
                      let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]),
                      let modified = values.contentModificationDate, modified >= startOfDay,
                      let size = values.fileSize, size < 8_000_000,
                      let text = try? String(contentsOf: url, encoding: .utf8)
                else { continue }
                files += 1
                bytes += size
                let range = NSRange(text.startIndex..<text.endIndex, in: text)
                for (kind, regex) in patterns {
                    if regex.firstMatch(in: text, range: range) != nil {
                        leaks.append(Leak(file: url.lastPathComponent, kind: kind))
                    }
                }
            }
        }
        return leaks
    }
}
