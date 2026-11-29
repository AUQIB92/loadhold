import Foundation

/// Keeps a local, sampled token history so Loadhold can show rolling 5-hour and
/// weekly usage without a vendor API. The history records only aggregate token
/// counts and timestamps; it never contains prompts or raw transcript text.
///
/// If Loadhold was quit for a while, the next sample captures the token delta
/// that appeared while it was closed when the daily ledger is still readable.
/// The UI labels the covered span rather than pretending the history is exact.
final class QuotaPacer {
    private struct Sample: Codable {
        var date: Date
        var allTimeTokens: Int
        var todayTokens: Int
    }

    private var samples: [Sample] = []
    private var lastSave = Date.distantPast
    private let url: URL
    private let sampleInterval: TimeInterval = 30
    private let retention: TimeInterval = 8 * 86_400

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let directory = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("quota-history.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Sample].self, from: data) {
            samples = decoded.sorted { $0.date < $1.date }
        }
    }

    deinit {
        save(force: true)
    }

    func evaluate(snapshot: MetricSnapshot, points: [TokenUsagePoint] = [], now: Date = Date()) -> QuotaPacerState {
        let defaults = UserDefaults.standard
        let fiveCap = max(0, Int((defaults.object(forKey: "quotaFiveHourCapMillions") as? Double ?? 0) * 1_000_000))
        let weeklyCap = max(0, Int((defaults.object(forKey: "quotaWeeklyCapMillions") as? Double ?? 0) * 1_000_000))
        let plan = QuotaPlanTier(rawValue: defaults.string(forKey: "quotaPlanTier") ?? "") ?? .claudeMax
        let enabled = defaults.object(forKey: "quotaPacingEnabled") as? Bool ?? true
        let anomalyEnabled = defaults.object(forKey: "quotaAnomalyEnabled") as? Bool ?? true

        if points.count >= 2 {
            return pointState(
                points: points,
                snapshot: snapshot,
                fiveCap: fiveCap,
                weeklyCap: weeklyCap,
                plan: plan,
                enabled: enabled,
                anomalyEnabled: anomalyEnabled,
                now: now
            )
        }

        let today = max(0, snapshot.tokenTotals.tokens.total)
        var currentAllTime: Int

        if let last = samples.last {
            let delta = today >= last.todayTokens ? today - last.todayTokens : today
            currentAllTime = max(0, last.allTimeTokens + max(0, delta))
            if now.timeIntervalSince(last.date) >= sampleInterval {
                samples.append(Sample(date: now, allTimeTokens: currentAllTime, todayTokens: today))
            }
        } else {
            currentAllTime = today
            samples.append(Sample(date: now, allTimeTokens: today, todayTokens: today))
        }

        trim(now: now)
        saveIfNeeded(now: now)

        let burn = currentBurn(snapshot: snapshot, currentAllTime: currentAllTime, now: now)
        var fiveHour = window(
            seconds: 5 * 3600,
            cap: fiveCap,
            burn: burn,
            currentAllTime: currentAllTime,
            now: now
        )
        var weekly = window(
            seconds: 7 * 86_400,
            cap: weeklyCap,
            burn: burn,
            currentAllTime: currentAllTime,
            now: now
        )
        if !enabled {
            fiveHour.capTokens = 0
            weekly.capTokens = 0
        }

        let shortRate = rate(over: 300, currentAllTime: currentAllTime, now: now)
        let baseRate = rate(over: 900, currentAllTime: currentAllTime, now: now)
        let ratio = baseRate > 1 ? shortRate / baseRate : 0
        let coverage = samples.first.map { now.timeIntervalSince($0.date) } ?? 0
        let anomaly = enabled
            && anomalyEnabled
            && coverage >= 300
            && shortRate >= 5_000
            && ratio >= 3

        let etas = [fiveHour.timeToWall, weekly.timeToWall].compactMap { $0 }
        return QuotaPacerState(
            plan: plan,
            fiveHour: fiveHour,
            weekly: weekly,
            timeToWall: etas.min(),
            anomaly: anomaly,
            anomalyRatio: ratio,
            updated: now,
            sampleCoverage: coverage
        )
    }

    // MARK: - Exact per-turn windows

    /// Rolling windows from the CLI's own per-turn timestamps. This is the
    /// accurate path; the sampled path above only runs before enough points
    /// exist (first launch, or an agent that writes no timestamps).
    private func pointState(
        points: [TokenUsagePoint],
        snapshot: MetricSnapshot,
        fiveCap: Int,
        weeklyCap: Int,
        plan: QuotaPlanTier,
        enabled: Bool,
        anomalyEnabled: Bool,
        now: Date
    ) -> QuotaPacerState {
        let liveBurn = snapshot.tokenSessions.map(\.burnTokensPerMinute).reduce(0, +)
        let burn = max(pointRate(points, seconds: 900, now: now), liveBurn)

        var fiveHour = pointWindow(points: points, seconds: 5 * 3600, cap: fiveCap, burn: burn, now: now)
        var weekly = pointWindow(points: points, seconds: 7 * 86_400, cap: weeklyCap, burn: burn, now: now)
        if !enabled {
            fiveHour.capTokens = 0
            weekly.capTokens = 0
        }

        let shortRate = pointRate(points, seconds: 300, now: now)
        let baseRate = pointRate(points, seconds: 900, now: now)
        let ratio = baseRate > 1 ? shortRate / baseRate : 0
        let coverage = points.first.map { min(7 * 86_400, now.timeIntervalSince($0.date)) } ?? 0
        let anomaly = enabled
            && anomalyEnabled
            && coverage >= 300
            && shortRate >= 5_000
            && ratio >= 3

        let etas = [fiveHour.timeToWall, weekly.timeToWall].compactMap { $0 }
        return QuotaPacerState(
            plan: plan,
            fiveHour: fiveHour,
            weekly: weekly,
            timeToWall: etas.min(),
            anomaly: anomaly,
            anomalyRatio: ratio,
            updated: now,
            sampleCoverage: coverage
        )
    }

    private func pointWindow(
        points: [TokenUsagePoint],
        seconds: TimeInterval,
        cap: Int,
        burn: Double,
        now: Date
    ) -> QuotaWindow {
        let cutoff = now.addingTimeInterval(-seconds)
        let used = points.reduce(0) { $0 + ($1.date >= cutoff ? $1.tokenTotal : 0) }
        let coverage = points.first.map { min(seconds, now.timeIntervalSince($0.date)) } ?? 0
        let remaining = max(0, cap - used)
        let eta: TimeInterval?
        if cap <= 0 {
            eta = nil
        } else if remaining == 0 {
            eta = 0
        } else if burn > 1 {
            eta = Double(remaining) / burn * 60
        } else {
            eta = nil
        }
        return QuotaWindow(
            windowSeconds: seconds,
            usedTokens: used,
            capTokens: cap,
            burnTokensPerMinute: burn,
            timeToWall: eta,
            coverage: coverage
        )
    }

    private func pointRate(_ points: [TokenUsagePoint], seconds: TimeInterval, now: Date) -> Double {
        let cutoff = now.addingTimeInterval(-seconds)
        let tokens = points.reduce(0) { $0 + ($1.date >= cutoff ? $1.tokenTotal : 0) }
        let span = min(seconds, points.first.map { now.timeIntervalSince($0.date) } ?? 0)
        guard span >= 60 else { return 0 }
        return Double(tokens) / span * 60
    }

    // MARK: - Windows

    private func window(
        seconds: TimeInterval,
        cap: Int,
        burn: Double,
        currentAllTime: Int,
        now: Date
    ) -> QuotaWindow {
        let cutoff = now.addingTimeInterval(-seconds)
        let baseline = samples.last { $0.date <= cutoff } ?? samples.first
        let used = baseline.map { max(0, currentAllTime - $0.allTimeTokens) } ?? 0
        let coverage = baseline.map { min(seconds, now.timeIntervalSince($0.date)) } ?? 0
        let remaining = max(0, cap - used)
        let eta: TimeInterval?
        if cap <= 0 {
            eta = nil
        } else if remaining == 0 {
            eta = 0
        } else if burn > 1 {
            eta = Double(remaining) / burn * 60
        } else {
            eta = nil
        }
        return QuotaWindow(
            windowSeconds: seconds,
            usedTokens: used,
            capTokens: cap,
            burnTokensPerMinute: burn,
            timeToWall: eta,
            coverage: coverage
        )
    }

    private func currentBurn(snapshot: MetricSnapshot, currentAllTime: Int, now: Date) -> Double {
        let history = rate(over: 900, currentAllTime: currentAllTime, now: now)
        let live = snapshot.tokenSessions.map(\.burnTokensPerMinute).reduce(0, +)
        return max(history, live)
    }

    private func rate(over seconds: TimeInterval, currentAllTime: Int, now: Date) -> Double {
        guard samples.count >= 2 else { return 0 }
        let cutoff = now.addingTimeInterval(-seconds)
        let baseline = samples.last { $0.date <= cutoff } ?? samples.first
        guard let baseline else { return 0 }
        let span = now.timeIntervalSince(baseline.date)
        guard span >= 60 else { return 0 }
        let delta = max(0, currentAllTime - baseline.allTimeTokens)
        return Double(delta) / span * 60
    }

    // MARK: - Persistence

    private func trim(now: Date) {
        samples.removeAll { now.timeIntervalSince($0.date) > retention }
    }

    private func saveIfNeeded(now: Date) {
        guard now.timeIntervalSince(lastSave) >= 60 else { return }
        save(force: true)
    }

    private func save(force: Bool) {
        guard force || !samples.isEmpty else { return }
        lastSave = Date()
        guard let data = try? JSONEncoder().encode(Array(samples.suffix(20_000))) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
