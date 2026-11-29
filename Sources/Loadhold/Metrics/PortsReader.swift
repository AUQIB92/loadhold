import Foundation

final class PortsReader {
    private let lock = NSLock()
    private var cached: [PortInfo] = []
    private var cachedAt = Date.distantPast

    func read(workingDirectories: [Int32: String], force: Bool = false) -> [PortInfo] {
        lock.lock()
        defer { lock.unlock() }
        if !force, Date().timeIntervalSince(cachedAt) < 4 { return cached }

        guard let output = Shell.run("/usr/sbin/lsof", ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fpcn"]) else {
            return cached
        }

        var results: [PortInfo] = []
        var pid: Int32 = 0
        var command = ""

        for rawLine in output.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = String(rawLine)
            guard let first = line.first else { continue }
            let value = String(line.dropFirst())
            switch first {
            case "p":
                pid = Int32(value) ?? 0
                command = ""
            case "c":
                command = value
            case "n":
                guard pid > 0, let port = parsePort(value) else { continue }
                let project = workingDirectories[pid].flatMap { cwd -> String? in
                    let home = NSHomeDirectory()
                    if cwd == "/" || cwd == home || cwd.isEmpty { return nil }
                    return URL(fileURLWithPath: cwd).lastPathComponent
                }
                results.append(PortInfo(
                    port: port,
                    pid: pid,
                    process: command,
                    project: project,
                    address: value,
                    isPublic: isPublic(value)
                ))
            default:
                break
            }
        }

        // De-duplicate the same port/pid pair from IPv4 and IPv6 listeners.
        var seen = Set<String>()
        results = results.filter { seen.insert("\($0.port)-\($0.pid)").inserted }
            .sorted { $0.port < $1.port }

        cached = results
        cachedAt = Date()
        return results
    }

    private func parsePort(_ endpoint: String) -> Int? {
        guard let colon = endpoint.lastIndex(of: ":") else { return nil }
        let portString = endpoint[endpoint.index(after: colon)...]
        return Int(portString)
    }

    private func isPublic(_ endpoint: String) -> Bool {
        endpoint.hasPrefix("*:") || endpoint.hasPrefix("0.0.0.0:") || endpoint.hasPrefix("[::]:") || endpoint.hasPrefix(":::")
    }
}

enum Shell {
    static func run(_ executable: String, _ arguments: [String], timeout: TimeInterval = 10) -> String? {
        guard FileManager.default.isExecutableFile(atPath: executable) else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        process.environment = environment

        do { try process.run() } catch { return nil }

        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning, Date() < deadline {
            usleep(20_000)
        }
        if process.isRunning {
            process.terminate()
            usleep(120_000)
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)
    }
}
