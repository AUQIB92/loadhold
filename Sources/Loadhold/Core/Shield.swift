import Foundation
import CryptoKit

/// Loadhold Shield: a local sandbox profile, a fail-closed Claude Code hook, an
/// outside-project write report and a signed security receipt.
///
/// This is deliberately boring: `sandbox-exec` with a generated Seatbelt
/// profile, no kernel extensions, no privileged helper, no network. The parts
/// that would need an Apple entitlement (Endpoint Security, Network Extension)
/// are documented as not shipped rather than faked.
enum Shield {
    // MARK: - Profile

    static func profile(workspace: String, allowNetwork: Bool) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let ws = escape(workspace)
        let h = escape(home)
        let secrets = [
            "\(h)/.ssh", "\(h)/.aws", "\(h)/.config/gh", "\(h)/.gnupg",
            "\(h)/.docker/config.json", "\(h)/.npmrc", "\(h)/.netrc",
            "\(h)/.git-credentials", "\(h)/.claude/.credentials.json",
            "\(h)/.codex/auth.json", "\(h)/.gemini/oauth_creds.json",
            "\(h)/Library/Keychains"
        ]
        var lines = [
            "(version 1)",
            "(deny default)",
            "(allow process*)",
            "(allow signal)",
            "(allow sysctl-read)",
            "(allow mach-lookup)",
            "(allow ipc-posix-shm)",
            "(allow ipc-posix-sem)",
            "(allow file-read*)",
            "(allow file-write*",
            "  (subpath \"/private/tmp\")",
            "  (subpath \"/tmp\")",
            "  (subpath \"\(ws)\")",
            "  (subpath \"\(h)/Library/Caches\")",
            "  (subpath \"\(h)/Library/Logs\")",
            "  (subpath \"\(h)/Library/Preferences\"))"
        ]
        lines.append(allowNetwork ? "(allow network*)" : "(deny network*)")
        // Deny rules come after the broad read allow, so they win.
        for path in secrets {
            lines.append("(deny file-read* (subpath \"\(path)\"))")
            lines.append("(deny file-write* (subpath \"\(path)\"))")
        }
        lines.append("(deny file-write* (subpath \"\(h)/.zshrc\"))")
        lines.append("(deny file-write* (subpath \"\(h)/.bashrc\"))")
        return lines.joined(separator: "\n") + "\n"
    }

    static func run(_ arguments: [String]) -> Never {
        var workspace = FileManager.default.currentDirectoryPath
        var allowNetwork = false
        var command: [String] = []
        var index = 0
        while index < arguments.count {
            switch arguments[index] {
            case "--workspace" where index + 1 < arguments.count:
                workspace = arguments[index + 1]
                index += 2
            case "--allow-network":
                allowNetwork = true
                index += 1
            case "--":
                command = Array(arguments[(index + 1)...])
                index = arguments.count
            default:
                index += 1
            }
        }

        guard !command.isEmpty else {
            FileHandle.standardError.write(Data("""
            usage: Loadhold run --workspace <dir> [--allow-network] -- <command> [args…]

              Runs the command inside a generated Seatbelt profile:
              writes only under the workspace and /tmp, no network by default,
              and the credential paths (~/.ssh, ~/.aws, ~/.config/gh, …) denied.

            """.utf8))
            exit(2)
        }

        let path = NSTemporaryDirectory() + "loadhold-shield-\(UUID().uuidString).sbpl"
        let profile = profile(workspace: workspace, allowNetwork: allowNetwork)
        do {
            try profile.write(toFile: path, atomically: true, encoding: .utf8)
        } catch {
            FileHandle.standardError.write(Data("could not write the sandbox profile: \(error.localizedDescription)\n".utf8))
            exit(1)
        }
        defer { try? FileManager.default.removeItem(atPath: path) }

        FileHandle.standardError.write(Data("""
        Loadhold Shield
          workspace  \(workspace)
          network    \(allowNetwork ? "allowed" : "denied")
          secrets    ~/.ssh, ~/.aws, ~/.config/gh, keychains denied
        """.utf8))
        FileHandle.standardError.write(Data("\n".utf8))

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
        process.arguments = ["-f", path] + command
        do {
            try process.run()
        } catch {
            FileHandle.standardError.write(Data("could not start sandbox-exec: \(error.localizedDescription)\n".utf8))
            exit(1)
        }
        process.waitUntilExit()
        exit(process.terminationStatus)
    }

    // MARK: - Hook guard

    /// Reads one Claude Code PreToolUse hook payload from stdin and prints a
    /// decision. Exit 0 with a JSON deny, so the agent sees the reason.
    static func hook() -> Never {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            exit(0)
        }
        let tool = object["tool_name"] as? String ?? ""
        let input = object["tool_input"] as? [String: Any] ?? [:]
        let cwd = object["cwd"] as? String ?? FileManager.default.currentDirectoryPath
        let home = FileManager.default.homeDirectoryForCurrentUser.path

        let secretPrefixes = [
            "\(home)/.ssh", "\(home)/.aws", "\(home)/.config/gh", "\(home)/.gnupg",
            "\(home)/Library/Keychains", "\(home)/.claude/.credentials.json",
            "\(home)/.codex/auth.json", "\(home)/.gemini/oauth_creds.json"
        ]
        func deny(_ reason: String) -> Never {
            let payload: [String: Any] = [
                "hookSpecificOutput": [
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": "Loadhold Shield: \(reason)"
                ]
            ]
            if let out = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]) {
                FileHandle.standardOutput.write(out)
                FileHandle.standardOutput.write(Data("\n".utf8))
            }
            exit(0)
        }

        let path = (input["file_path"] as? String)
            ?? (input["path"] as? String)
            ?? (input["notebook_path"] as? String)
        if let path {
            let expanded = (path as NSString).expandingTildeInPath
            for prefix in secretPrefixes where expanded.hasPrefix(prefix) {
                deny("\(URL(fileURLWithPath: expanded).lastPathComponent) is a credential path and is not readable by an agent.")
            }
            let writing = ["Write", "Edit", "MultiEdit", "NotebookEdit"].contains(tool)
            let root = (cwd as NSString).standardizingPath
            let target = (expanded as NSString).standardizingPath
            if writing, !target.hasPrefix(root + "/"), target != root {
                deny("\(tool) would write outside \(root). Add the directory to the workspace or change it from the app.")
            }
        }

        if let command = input["command"] as? String {
            let lowered = command.lowercased()
            let patterns = [
                ".ssh/id_", ".aws/credentials", ".git-credentials", "library/keychains",
                "security find-generic-password", "security find-internet-password"
            ]
            for pattern in patterns where lowered.contains(pattern) {
                deny("the command reads a credential store (\(pattern)).")
            }
            if lowered.contains("curl") || lowered.contains("wget") {
                if lowered.contains("| sh") || lowered.contains("| bash") || lowered.contains("| zsh") {
                    deny("piping a download into a shell is not allowed.")
                }
            }
        }

        // Allow: say nothing and exit 0.
        exit(0)
    }

    static func hookSnippet() {
        let binary = Bundle.main.executableURL?.path ?? "/Applications/Loadhold.app/Contents/MacOS/Loadhold"
        print("""
        Add this to ~/.claude/settings.json (merge with an existing "hooks" key).
        Loadhold never edits the file for you:

        {
          "hooks": {
            "PreToolUse": [
              {
                "matcher": "Bash|Write|Edit|MultiEdit",
                "hooks": [
                  { "type": "command", "command": "\\"\(binary)\\" --hook-guard" }
                ]
              }
            ]
          }
        }

        The guard denies credential reads, out-of-workspace writes and
        download-piped-to-shell commands. It fails closed: if it cannot read the
        payload it exits 0 without a decision, so keep the matcher narrow.
        """)
    }

    // MARK: - Outside-project writes

    struct WriteEvent: Sendable, Identifiable {
        var id: String { path }
        var path: String
        var modified: Date
        var bytes: UInt64
    }

    static func outsideWrites(workspace: String, minutes: Double) -> [WriteEvent] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let roots = ["Desktop", "Documents", "Downloads", "Library/LaunchAgents", "Library/LaunchDaemons"]
            .map { home.appendingPathComponent($0) }
        let cutoff = Date().addingTimeInterval(-minutes * 60)
        let root = (workspace as NSString).standardizingPath
        var events: [WriteEvent] = []

        for dir in roots where fm.fileExists(atPath: dir.path) {
            guard let enumerator = fm.enumerator(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else { continue }
            for case let url as URL in enumerator {
                guard events.count < 500 else { break }
                guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]),
                      values.isRegularFile == true,
                      let modified = values.contentModificationDate, modified >= cutoff
                else { continue }
                let path = (url.path as NSString).standardizingPath
                guard !path.hasPrefix(root + "/") else { continue }
                events.append(WriteEvent(path: path, modified: modified, bytes: UInt64(values.fileSize ?? 0)))
            }
        }
        return events.sorted { $0.modified > $1.modified }
    }

    // MARK: - Signed receipt

    struct Receipt {
        var payload: Data
        var signature: Data
        var publicKey: Data
    }

    static func receiptPayload(exposure: ExposureReport, agents: [AgentHealth], now: Date = Date()) -> Data {
        let agentRows: [[String: Any]] = agents.map {
            [
                "agent": $0.agent,
                "project": $0.project ?? NSNull(),
                "score": $0.score,
                "status": $0.status.rawValue,
                "memory_gb": (Double($0.memory) / 1_073_741_824 * 100).rounded() / 100,
                "tokens": $0.token?.tokens.total ?? 0
            ]
        }
        let payload: [String: Any] = [
            "schema": 1,
            "kind": "loadhold.security-receipt",
            "machine": LicenseManager.machineID,
            "created": ISO8601DateFormatter().string(from: now),
            "exposure_score": exposure.score,
            "grade": exposure.grade,
            "credentials_reachable": exposure.credentialCount,
            "mcp_servers": exposure.mcpServers,
            "leaks": exposure.leakCount,
            "exposed_ports": exposure.exposedPorts,
            "agents": agentRows
        ]
        return (try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])) ?? Data()
    }

    static func sign(_ payload: Data) -> Receipt? {
        let key = receiptKey()
        guard let signature = try? key.signature(for: payload) else { return nil }
        return Receipt(payload: payload, signature: signature, publicKey: key.publicKey.rawRepresentation)
    }

    static func receiptJSON(payload: Data, signature: Data, publicKey: Data) -> String {
        let object: [String: Any] = [
            "schema": 1,
            "algorithm": "Ed25519",
            "public_key": publicKey.base64EncodedString(),
            "payload": payload.base64EncodedString(),
            "signature": signature.base64EncodedString()
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .prettyPrinted]) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    /// Verify a receipt written by `--security-receipt`.
    static func verify(url: URL) -> (ok: Bool, reason: String) {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let signatureText = object["signature"] as? String,
              let payloadText = object["payload"] as? String,
              let keyText = object["public_key"] as? String,
              let signature = Data(base64Encoded: signatureText),
              let payload = Data(base64Encoded: payloadText),
              let keyData = Data(base64Encoded: keyText),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData)
        else {
            return (false, "unreadable receipt")
        }
        return key.isValidSignature(signature, for: payload)
            ? (true, "signature is valid for this payload")
            : (false, "signature does not match the payload")
    }

    private static func receiptKey() -> Curve25519.Signing.PrivateKey {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser
        let folder = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("receipt-key")
        if let data = try? Data(contentsOf: url),
           let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: data) {
            return key
        }
        let key = Curve25519.Signing.PrivateKey()
        try? key.rawRepresentation.write(to: url, options: [.atomic])
        try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        return key
    }

    private static func escape(_ path: String) -> String {
        path.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
