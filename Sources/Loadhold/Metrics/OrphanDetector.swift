import Foundation

/// Finds detached developer residue: editor helper hosts, language servers and
/// `node`/`python` trees whose parent window or CLI session is gone. A group is
/// only surfaced after it has been detached for 30 minutes, and stopping still
/// goes through `StopPreviewView`, so an active dev server is not a one-click
/// accident.
final class OrphanDetector {
    private let minimumAge: TimeInterval = 30 * 60
    private let minimumMemory: UInt64 = 40 * 1_048_576

    private let developerNames: Set<String> = [
        "node", "bun", "deno", "python", "python3", "python3.13", "npm", "pnpm", "yarn",
        "vite", "next", "jest", "vitest", "playwright", "esbuild", "tsx", "turbo",
        "uvicorn", "gunicorn", "rust-analyzer", "clangd", "sourcekit-lsp",
        "typescript-language-server", "vscode-eslint", "tsserver", "copilot-runtime",
        "claude", "codex", "opencode"
    ]

    func detect(processes: [ProcessSample], agents: [AgentHealth], ports: [PortInfo], now: Date = Date()) -> [OrphanGroup] {
        let byPID = Dictionary(uniqueKeysWithValues: processes.map { ($0.pid, $0) })
        let childrenByParent = Dictionary(grouping: processes, by: \.ppid)
        let active = activeAgentPIDs(agents: agents, childrenByParent: childrenByParent)
        let user = NSUserName()
        var groups: [OrphanGroup] = []
        var claimed = Set<Int32>()

        for process in processes {
            guard process.ppid == 1,
                  process.user == user,
                  !active.contains(process.pid),
                  !claimed.contains(process.pid),
                  !process.path.hasPrefix("/System/"),
                  isCandidate(process)
            else { continue }

            var tree: [ProcessSample] = []
            var queue = [process.pid]
            var visited = Set<Int32>()
            while let pid = queue.popLast() {
                guard visited.insert(pid).inserted else { continue }
                if let value = byPID[pid] { tree.append(value) }
                queue.append(contentsOf: (childrenByParent[pid] ?? []).map(\.pid))
            }
            guard !tree.isEmpty else { continue }

            let age = now.timeIntervalSince(process.startDate)
            guard age >= minimumAge else { continue }

            let memory = tree.map(\.memory).reduce(0, &+)
            let cpu = tree.map(\.cpu).reduce(0, +)
            guard memory >= minimumMemory || !portsContaining(tree, ports: ports).isEmpty else { continue }

            let pids = Set(tree.map(\.pid))
            let groupPorts = ports.filter { pids.contains($0.pid) }
            groups.append(OrphanGroup(
                root: process,
                processes: tree.sorted { $0.memory > $1.memory },
                ports: groupPorts,
                memory: memory,
                cpu: cpu,
                idleSeconds: age
            ))
            claimed.formUnion(pids)
        }

        return groups.sorted { $0.memory > $1.memory }.prefix(8).map { $0 }
    }

    private func isCandidate(_ process: ProcessSample) -> Bool {
        let name = process.name.lowercased()
        if process.bundlePath == nil, developerNames.contains(name) { return true }
        if name.contains("extension-host") || name.contains("language-server") || name.contains("rust-analyzer") {
            return true
        }
        // Electron-style helper hosts. The generic “Helper” suffix alone is too
        // broad; require an editor path.
        if name.contains("helper") || name.contains("plugin") {
            let path = process.path
            return path.contains("Cursor.app")
                || path.contains("Visual Studio Code.app")
                || path.contains("Code.app")
        }
        return false
    }

    private func portsContaining(_ tree: [ProcessSample], ports: [PortInfo]) -> [PortInfo] {
        let pids = Set(tree.map(\.pid))
        return ports.filter { pids.contains($0.pid) }
    }

    private func activeAgentPIDs(
        agents: [AgentHealth],
        childrenByParent: [Int32: [ProcessSample]]
    ) -> Set<Int32> {
        var result = Set<Int32>()
        for agent in agents {
            var queue = [agent.pid]
            while let pid = queue.popLast() {
                guard result.insert(pid).inserted else { continue }
                queue.append(contentsOf: (childrenByParent[pid] ?? []).map(\.pid))
            }
        }
        return result
    }
}
