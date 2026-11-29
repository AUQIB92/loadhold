import Foundation

/// Persists per-turn token points for 35 days so the quota pacer can compute
/// true rolling 5-hour and weekly windows, and so the Tokens screen can show a
/// multi-day spend without re-reading vendor logs.
///
/// The file holds aggregate numbers only: timestamp, four token classes, cost,
/// agent and session id. No prompt text, no file contents, no network.
final class TokenUsageStore {
    private(set) var points: [TokenUsagePoint] = []
    private var ids = Set<String>()
    private var lastSave = Date.distantPast
    private let url: URL
    private let retention: TimeInterval = 35 * 86_400

    init(directory: URL? = nil) {
        let base = directory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.homeDirectoryForCurrentUser
        let folder = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("token-points.json")
        load()
    }

    /// Merge a scan's points. Duplicate turns are expected: the reader rescans
    /// the same files every 45 seconds, and the id includes the timestamp.
    func merge(_ incoming: [TokenUsagePoint], now: Date = Date()) {
        guard !incoming.isEmpty else { return }
        var added = false
        for point in incoming where ids.insert(point.id).inserted {
            points.append(point)
            added = true
        }
        guard added else { return }
        points.sort { $0.date < $1.date }
        prune(now: now)
        saveIfNeeded(now: now)
    }

    func series(since date: Date) -> [TokenUsagePoint] {
        points.filter { $0.date >= date }
    }

    func tokens(since date: Date) -> Int {
        points.reduce(0) { $0 + ($1.date >= date ? $1.tokenTotal : 0) }
    }

    func cost(since date: Date) -> Double {
        points.reduce(0) { $0 + ($1.date >= date ? $1.cost : 0) }
    }

    /// Day-by-day totals for the Tokens screen. Oldest first.
    func dailyTotals(days: Int, now: Date = Date(), calendar: Calendar = .current) -> [TokenDayTotal] {
        guard days > 0 else { return [] }
        let start = calendar.startOfDay(for: now.addingTimeInterval(-Double(days - 1) * 86_400))
        var buckets: [Date: (tokens: Int, cost: Double, sessions: Set<String>, agents: [String: Int])] = [:]
        for point in points where point.date >= start {
            let day = calendar.startOfDay(for: point.date)
            var bucket = buckets[day] ?? (0, 0, [], [:])
            bucket.tokens += point.tokenTotal
            bucket.cost += point.cost
            bucket.sessions.insert(point.sessionID)
            bucket.agents[point.agent, default: 0] += point.tokenTotal
            buckets[day] = bucket
        }
        return (0..<days).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let bucket = buckets[day]
            return TokenDayTotal(
                day: day,
                tokens: bucket?.tokens ?? 0,
                cost: bucket?.cost ?? 0,
                sessions: bucket?.sessions.count ?? 0,
                tokensByAgent: bucket?.agents ?? [:]
            )
        }
    }

    func save() {
        guard !points.isEmpty else { return }
        lastSave = Date()
        let snapshot = Array(points.suffix(200_000))
        let destination = url
        Task.detached(priority: .utility) {
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            try? data.write(to: destination, options: .atomic)
        }
    }

    // MARK: - Private

    private func prune(now: Date) {
        let cutoff = now.addingTimeInterval(-retention)
        guard let first = points.first, first.date < cutoff else { return }
        points.removeAll { $0.date < cutoff }
        ids = Set(points.map(\.id))
    }

    private func saveIfNeeded(now: Date) {
        guard now.timeIntervalSince(lastSave) >= 30 else { return }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([TokenUsagePoint].self, from: data)
        else { return }
        let cutoff = Date().addingTimeInterval(-retention)
        points = decoded.filter { $0.date >= cutoff }.sorted { $0.date < $1.date }
        ids = Set(points.map(\.id))
    }
}

struct TokenDayTotal: Sendable, Equatable, Identifiable {
    var day: Date
    var tokens: Int
    var cost: Double
    var sessions: Int
    var tokensByAgent: [String: Int]

    var id: Date { day }
}
