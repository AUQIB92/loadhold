import Foundation

final class HistoryStore {
    private(set) var points: [HistoryPoint] = []
    private let limit = 30_000
    private let url: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let directory = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("history.json")
        load()
    }

    func append(_ snapshot: MetricSnapshot) {
        let point = HistoryPoint(
            t: snapshot.timestamp,
            cpu: snapshot.cpu.total,
            memory: snapshot.memory.total == 0 ? 0 : Double(snapshot.memory.used) / Double(snapshot.memory.total) * 100,
            gpu: snapshot.gpu.utilization,
            diskRead: snapshot.disk.readBps,
            diskWrite: snapshot.disk.writeBps,
            netDown: snapshot.network.downBps,
            netUp: snapshot.network.upBps,
            temp: snapshot.sensors.hottest?.celsius ?? 0
        )
        points.append(point)
        if points.count > limit { points.removeFirst(points.count - limit) }
    }

    func series(_ range: HistoryRange) -> [HistoryPoint] {
        let cutoff = Date().addingTimeInterval(-range.seconds)
        return points.filter { $0.t >= cutoff }
    }

    func averageCPU(since date: Date) -> Double {
        let values = points.filter { $0.t >= date }.map(\.cpu)
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    func save() {
        // Encoding 30k points off the main actor keeps a save from hitching the UI.
        let snapshot = Array(points.suffix(limit))
        let destination = url
        Task.detached(priority: .utility) {
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            try? data.write(to: destination, options: .atomic)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([HistoryPoint].self, from: data) else { return }
        let cutoff = Date().addingTimeInterval(-HistoryRange.week.seconds)
        points = decoded.filter { $0.t >= cutoff }
    }
}
