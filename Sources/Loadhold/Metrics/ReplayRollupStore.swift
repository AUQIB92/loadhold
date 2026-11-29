import Foundation
import SQLite3

/// Hourly rollups of the replay timeline, kept for 30 days.
///
/// The in-memory ring buffer holds about 16 hours of raw 2-second readings.
/// A month of replay needs the shape, not every sample, so this store keeps one
/// average/max row per hour in a local SQLite file. No network, no account.
final class ReplayRollupStore {
    private var db: OpaquePointer?
    private let url: URL
    private var lastIngest = Date.distantPast
    private let retention: TimeInterval = 31 * 86_400
    private let calendar = Calendar.current

    init(directory: URL? = nil) {
        let base = directory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.homeDirectoryForCurrentUser
        let folder = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("replay.sqlite")
        open()
        createSchema()
    }

    deinit {
        sqlite3_close(db)
    }

    /// Recompute the current and previous hour from raw readings and upsert.
    /// Cheap: the ring buffer is a few thousand points at most.
    func ingest(_ points: [HistoryPoint], now: Date = Date()) {
        guard !points.isEmpty else { return }
        guard now.timeIntervalSince(lastIngest) >= 20 else { return }
        lastIngest = now
        let windowStart = now.addingTimeInterval(-2 * 3600)
        let currentHour = hourStart(now)

        var buckets: [Date: [HistoryPoint]] = [:]
        for point in points where point.t >= windowStart && point.t <= now {
            buckets[hourStart(point.t), default: []].append(point)
        }
        // Always refresh the current hour, even if the first sample just landed.
        if buckets[currentHour] == nil {
            buckets[currentHour] = points.filter { hourStart($0.t) == currentHour }
        }

        for (hour, rows) in buckets where !rows.isEmpty {
            let count = rows.count
            let cpuAvg = rows.reduce(0) { $0 + $1.cpu } / Double(count)
            let memAvg = rows.reduce(0) { $0 + $1.memory } / Double(count)
            let gpuAvg = rows.reduce(0) { $0 + $1.gpu } / Double(count)
            let netDown = rows.reduce(0) { $0 + $1.netDown } / Double(count)
            let netUp = rows.reduce(0) { $0 + $1.netUp } / Double(count)
            let diskRead = rows.reduce(0) { $0 + $1.diskRead } / Double(count)
            let diskWrite = rows.reduce(0) { $0 + $1.diskWrite } / Double(count)
            let cpuMax = rows.map(\.cpu).max() ?? cpuAvg
            let memMax = rows.map(\.memory).max() ?? memAvg
            let tempMax = rows.map(\.temp).max() ?? 0
            upsert(
                hour: hour,
                cpuAvg: cpuAvg, cpuMax: cpuMax,
                memAvg: memAvg, memMax: memMax,
                gpuAvg: gpuAvg, tempMax: tempMax,
                netDown: netDown, netUp: netUp,
                diskRead: diskRead, diskWrite: diskWrite,
                samples: count, updated: now
            )
        }

        prune(now: now)
    }

    func series(since date: Date) -> [HistoryPoint] {
        guard let db else { return [] }
        let sql = """
        SELECT hour, cpuAvg, memAvg, gpuAvg, tempMax, netDown, netUp, diskRead, diskWrite
        FROM hourly WHERE hour >= ? ORDER BY hour ASC;
        """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            return []
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int64(statement, 1, Int64(date.timeIntervalSince1970))

        var result: [HistoryPoint] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let hour = sqlite3_column_int64(statement, 0)
            result.append(HistoryPoint(
                t: Date(timeIntervalSince1970: Double(hour)),
                cpu: sqlite3_column_double(statement, 1),
                memory: sqlite3_column_double(statement, 2),
                gpu: sqlite3_column_double(statement, 3),
                diskRead: sqlite3_column_double(statement, 7),
                diskWrite: sqlite3_column_double(statement, 8),
                netDown: sqlite3_column_double(statement, 5),
                netUp: sqlite3_column_double(statement, 6),
                temp: sqlite3_column_double(statement, 4)
            ))
        }
        return result
    }

    // MARK: - Private

    private func open() {
        guard sqlite3_open_v2(
            url.path,
            &db,
            SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE,
            nil
        ) == SQLITE_OK else {
            sqlite3_close(db)
            db = nil
            return
        }
        sqlite3_busy_timeout(db, 1_000)
    }

    private func createSchema() {
        execute("""
        CREATE TABLE IF NOT EXISTS hourly(
            hour INTEGER PRIMARY KEY,
            cpuAvg REAL NOT NULL,
            cpuMax REAL NOT NULL,
            memAvg REAL NOT NULL,
            memMax REAL NOT NULL,
            gpuAvg REAL NOT NULL,
            tempMax REAL NOT NULL,
            netDown REAL NOT NULL,
            netUp REAL NOT NULL,
            diskRead REAL NOT NULL,
            diskWrite REAL NOT NULL,
            samples INTEGER NOT NULL,
            updated INTEGER NOT NULL
        );
        """)
    }

    private func upsert(
        hour: Date,
        cpuAvg: Double, cpuMax: Double,
        memAvg: Double, memMax: Double,
        gpuAvg: Double, tempMax: Double,
        netDown: Double, netUp: Double,
        diskRead: Double, diskWrite: Double,
        samples: Int, updated: Date
    ) {
        let sql = """
        INSERT INTO hourly(hour, cpuAvg, cpuMax, memAvg, memMax, gpuAvg, tempMax,
                           netDown, netUp, diskRead, diskWrite, samples, updated)
        VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)
        ON CONFLICT(hour) DO UPDATE SET
            cpuAvg=excluded.cpuAvg, cpuMax=excluded.cpuMax,
            memAvg=excluded.memAvg, memMax=excluded.memMax,
            gpuAvg=excluded.gpuAvg, tempMax=excluded.tempMax,
            netDown=excluded.netDown, netUp=excluded.netUp,
            diskRead=excluded.diskRead, diskWrite=excluded.diskWrite,
            samples=excluded.samples, updated=excluded.updated;
        """
        guard let db else { return }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            return
        }
        defer { sqlite3_finalize(statement) }

        sqlite3_bind_int64(statement, 1, Int64(hour.timeIntervalSince1970))
        sqlite3_bind_double(statement, 2, cpuAvg)
        sqlite3_bind_double(statement, 3, cpuMax)
        sqlite3_bind_double(statement, 4, memAvg)
        sqlite3_bind_double(statement, 5, memMax)
        sqlite3_bind_double(statement, 6, gpuAvg)
        sqlite3_bind_double(statement, 7, tempMax)
        sqlite3_bind_double(statement, 8, netDown)
        sqlite3_bind_double(statement, 9, netUp)
        sqlite3_bind_double(statement, 10, diskRead)
        sqlite3_bind_double(statement, 11, diskWrite)
        sqlite3_bind_int(statement, 12, Int32(samples))
        sqlite3_bind_int64(statement, 13, Int64(updated.timeIntervalSince1970))
        sqlite3_step(statement)
    }

    private func prune(now: Date) {
        guard let db else { return }
        let cutoff = Int64(now.addingTimeInterval(-retention).timeIntervalSince1970)
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "DELETE FROM hourly WHERE hour < ?;", -1, &statement, nil) == SQLITE_OK,
              let statement
        else { return }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int64(statement, 1, cutoff)
        sqlite3_step(statement)
    }

    private func execute(_ sql: String) {
        guard let db else { return }
        sqlite3_exec(db, sql, nil, nil, nil)
    }

    private func hourStart(_ date: Date) -> Date {
        calendar.dateInterval(of: .hour, for: date)?.start ?? date
    }
}
