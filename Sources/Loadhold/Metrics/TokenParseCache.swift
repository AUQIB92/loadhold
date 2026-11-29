import Foundation

/// A size+mtime keyed parse cache for the Swift token fallback.
///
/// Vendor logs are append-only, so a file whose size and mtime have not changed
/// cannot have new turns. Reusing its last parse turns a full rescan of the
/// day's logs into a stat per file, and only the file being written is read
/// again. The cache is local metadata: a path, a size, a timestamp and the
/// parsed aggregate. No prompt text is stored.
final class TokenParseCache {
    struct Entry: Codable {
        var size: Int64
        var mtime: Double
        var session: TokenSession
        var points: [TokenUsagePoint]
    }

    private var entries: [String: Entry] = [:]
    private var dirty = false
    private var lastSave = Date.distantPast
    private let url: URL
    private let retention: TimeInterval = 8 * 86_400

    init(directory: URL? = nil) {
        let base = directory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.homeDirectoryForCurrentUser
        let folder = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("token-index.json")
        load()
    }

    func cached(path: String, size: Int64, mtime: Double) -> Entry? {
        guard let entry = entries[path],
              entry.size == size,
              abs(entry.mtime - mtime) < 0.001
        else { return nil }
        return entry
    }

    func store(path: String, size: Int64, mtime: Double, session: TokenSession, points: [TokenUsagePoint], now: Date = Date()) {
        entries[path] = Entry(size: size, mtime: mtime, session: session, points: points)
        dirty = true
        if now.timeIntervalSince(lastSave) >= 60 { save() }
    }

    func save() {
        guard dirty else { return }
        dirty = false
        lastSave = Date()
        let cutoff = Date().addingTimeInterval(-retention).timeIntervalSince1970
        let fresh = entries.filter { $0.value.session.updated.timeIntervalSince1970 >= cutoff }
        let destination = url
        Task.detached(priority: .utility) {
            guard let data = try? JSONEncoder().encode(fresh) else { return }
            try? data.write(to: destination, options: .atomic)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: Entry].self, from: data)
        else { return }
        entries = decoded
    }
}
