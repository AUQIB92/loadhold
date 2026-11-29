import Foundation

/// Persists a compact daily project ledger for invoice exports. It stores only
/// project names, token counts, estimated costs, energy, process counts and
/// ports — never prompts or transcript text.
final class ChargebackStore {
    private var days: [ChargebackDay] = []
    private var agentWalls: [Int32: (day: Date, lastWall: Double)] = [:]
    private var lastSave = Date.distantPast
    private let url: URL
    private let retentionDays = 90

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let directory = base.appendingPathComponent("Loadhold", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("chargeback.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([ChargebackDay].self, from: data) {
            days = decoded.sorted { $0.date > $1.date }
        }
    }

    deinit { save() }

    func ingest(snapshot: MetricSnapshot, now: Date = Date()) -> [ChargebackDay] {
        let today = Calendar.current.startOfDay(for: now)
        var day = days.first { Calendar.current.isDate($0.date, inSameDayAs: today) }
            ?? ChargebackDay(date: today)
        var projects = Dictionary(uniqueKeysWithValues: day.projects.map { ($0.name, $0) })

        var hours: [String: Double] = [:]
        for agent in snapshot.agentHealth {
            guard let project = agent.project else { continue }
            let wall = agent.wallSeconds
            if let previous = agentWalls[agent.pid],
               Calendar.current.isDate(previous.day, inSameDayAs: today),
               wall >= previous.lastWall {
                hours[project, default: 0] += (wall - previous.lastWall) / 3600
            }
            agentWalls[agent.pid] = (today, wall)
        }

        for project in snapshot.projects {
            var record = projects[project.name] ?? ProjectCharge(date: today, name: project.name)
            record.agentTokens = max(record.agentTokens, project.agentTokens)
            record.agentCost = max(record.agentCost, project.agentCost)
            record.energyWh = max(record.energyWh, project.energyWh)
            record.energyCost = max(record.energyCost, project.cost)
            record.agentHours += hours[project.name] ?? 0
            record.memory = project.memory
            record.processes = project.processCount
            record.ports = project.ports.map(\.port).sorted()
            projects[project.name] = record
        }

        day.projects = projects.values.sorted { $0.totalCost == $1.totalCost ? $0.name < $1.name : $0.totalCost > $1.totalCost }
        let live = Set(snapshot.agentHealth.map(\.pid))
        agentWalls = agentWalls.filter { live.contains($0.key) }
        if let index = days.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: today) }) {
            days[index] = day
        } else {
            days.append(day)
        }
        trim(now: now)
        saveIfNeeded(now: now)
        return days.sorted { $0.date > $1.date }
    }

    func summary(range: ChargebackRange, snapshot: MetricSnapshot, now: Date = Date()) -> ChargebackSummary {
        Self.summary(days: snapshot.chargebackDays, range: range, snapshot: snapshot, now: now)
    }

    static func summary(days history: [ChargebackDay], range: ChargebackRange, snapshot: MetricSnapshot, now: Date = Date()) -> ChargebackSummary {
        let start = range.start(now: now)
        var days = history
        if days.isEmpty {
            days = [currentDay(from: snapshot, now: now)]
        }
        let filtered = days.filter { day in
            guard let start else { return true }
            return day.date >= start
        }

        var lines: [String: ChargebackLine] = [:]
        var uniqueDays = Set<Date>()
        for day in filtered {
            uniqueDays.insert(day.date)
            for project in day.projects {
                var line = lines[project.name] ?? ChargebackLine(name: project.name)
                line.agentTokens += project.agentTokens
                line.agentCost += project.agentCost
                line.energyWh += project.energyWh
                line.energyCost += project.energyCost
                line.agentHours += project.agentHours
                line.processes = max(line.processes, project.processes)
                line.ports = Array(Set(line.ports + project.ports)).sorted()
                line.days += 1
                lines[project.name] = line
            }
        }

        let sorted = lines.values.sorted {
            $0.totalCost == $1.totalCost ? $0.name < $1.name : $0.totalCost > $1.totalCost
        }
        return ChargebackSummary(
            range: range,
            start: start,
            end: now,
            lines: sorted,
            dayCount: uniqueDays.count
        )
    }

    private static func currentDay(from snapshot: MetricSnapshot, now: Date) -> ChargebackDay {
        let today = Calendar.current.startOfDay(for: now)
        var hours: [String: Double] = [:]
        for agent in snapshot.agentHealth {
            guard let project = agent.project else { continue }
            hours[project, default: 0] += agent.wallSeconds / 3600
        }
        let projects = snapshot.projects.map { project in
            ProjectCharge(
                date: today,
                name: project.name,
                agentTokens: project.agentTokens,
                agentCost: project.agentCost,
                energyWh: project.energyWh,
                energyCost: project.cost,
                agentHours: hours[project.name] ?? 0,
                memory: project.memory,
                processes: project.processCount,
                ports: project.ports.map(\.port).sorted()
            )
        }
        return ChargebackDay(date: today, projects: projects)
    }

    private func trim(now: Date) {
        let cutoff = now.addingTimeInterval(-Double(retentionDays) * 86_400)
        days.removeAll { $0.date < cutoff }
    }

    private func saveIfNeeded(now: Date) {
        guard now.timeIntervalSince(lastSave) >= 30 else { return }
        save()
    }

    private func save() {
        lastSave = Date()
        guard let data = try? JSONEncoder().encode(Array(days.suffix(retentionDays))) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
