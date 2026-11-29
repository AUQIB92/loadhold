import Foundation

/// Read-only scan of the scratch folders coding agents leave behind, plus a
/// preview-first cleanup that moves them to the Trash (never `rm`).
///
/// The rule is the same as everywhere else in Loadhold: measure, show the path
/// and the age, and only then offer the action. A folder touched in the last
/// two hours is marked as possibly in use and cannot be trashed from the UI.
struct JunkGroup: Sendable, Identifiable, Equatable {
    var path: String
    var name: String
    var bytes: UInt64
    var files: Int
    var newest: Date
    var oldest: Date
    var agent: String

    var id: String { path }
    var age: TimeInterval { Date().timeIntervalSince(newest) }
    var isSafe: Bool { age >= 2 * 3600 }
    var label: String {
        switch agent {
        case "claude": "Claude Code"
        case "codex": "Codex"
        case "cursor": "Cursor"
        default: agent.capitalized
        }
    }
}

final class JunkAuditor {
    struct Root {
        var url: URL
        var agent: String
        var prefix: String?
    }

    func roots() -> [Root] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            Root(url: URL(fileURLWithPath: "/private/tmp"), agent: "claude", prefix: "claude-"),
            Root(url: URL(fileURLWithPath: "/private/tmp"), agent: "codex", prefix: "codex-"),
            Root(url: URL(fileURLWithPath: "/private/tmp"), agent: "cursor", prefix: "cursor-"),
            Root(url: home.appendingPathComponent(".claude/cache"), agent: "claude", prefix: nil),
            Root(url: home.appendingPathComponent(".claude/downloads"), agent: "claude", prefix: nil),
            Root(url: home.appendingPathComponent(".codex/tmp"), agent: "codex", prefix: nil)
        ]
    }

    func scan(now: Date = Date()) -> [JunkGroup] {
        let fm = FileManager.default
        var groups: [JunkGroup] = []

        for root in roots() {
            guard fm.fileExists(atPath: root.url.path) else { continue }
            if let prefix = root.prefix {
                let entries = (try? fm.contentsOfDirectory(
                    at: root.url,
                    includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles]
                )) ?? []
                for entry in entries where entry.lastPathComponent.hasPrefix(prefix) {
                    if let group = measure(entry, agent: root.agent) {
                        groups.append(group)
                    }
                }
            } else if let group = measure(root.url, agent: root.agent) {
                groups.append(group)
            }
        }

        return groups.sorted { $0.bytes > $1.bytes }
    }

    /// Move the chosen folders to the Trash. Returns freed bytes and errors.
    /// A live agent may recreate its scratch folder; nothing here touches logs,
    /// projects, transcripts or configuration.
    func trash(_ groups: [JunkGroup]) -> (bytes: UInt64, moved: [String], errors: [String]) {
        var bytes: UInt64 = 0
        var moved: [String] = []
        var errors: [String] = []
        for group in groups where group.isSafe {
            do {
                try FileManager.default.trashItem(
                    at: URL(fileURLWithPath: group.path),
                    resultingItemURL: nil
                )
                bytes += group.bytes
                moved.append(group.path)
            } catch {
                errors.append("\(group.name): \(error.localizedDescription)")
            }
        }
        return (bytes, moved, errors)
    }

    private func measure(_ url: URL, agent: String) -> JunkGroup? {
        let fm = FileManager.default
        var isDirectory: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDirectory) else { return nil }

        var bytes: UInt64 = 0
        var files = 0
        var newest = Date.distantPast
        var oldest = Date.distantFuture

        func visit(_ target: URL) {
            let values = try? target.resourceValues(forKeys: [.isDirectoryKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey, .contentModificationDateKey])
            if values?.isDirectory == true {
                let children = (try? fm.contentsOfDirectory(
                    at: target,
                    includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles]
                )) ?? []
                for child in children {
                    if files > 20_000 { return }
                    visit(child)
                }
            } else {
                files += 1
                bytes += UInt64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
                if let date = values?.contentModificationDate {
                    newest = max(newest, date)
                    oldest = min(oldest, date)
                }
            }
        }

        if isDirectory.boolValue {
            visit(url)
            guard files > 0 else { return nil }
            // Empty scratch folders cost nothing; do not list them.
            guard bytes >= 1_048_576 else { return nil }
        } else {
            let values = try? url.resourceValues(forKeys: [.fileAllocatedSizeKey, .contentModificationDateKey])
            bytes = UInt64(values?.fileAllocatedSize ?? 0)
            files = 1
            newest = values?.contentModificationDate ?? .distantPast
            oldest = newest
        }

        return JunkGroup(
            path: url.path,
            name: url.lastPathComponent,
            bytes: bytes,
            files: files,
            newest: newest,
            oldest: oldest,
            agent: agent
        )
    }
}
