import Foundation

/// A portable, local team ledger. There is no cloud account: each Mac exports
/// its own JSON, and the files merge by (date, project) on any machine.
enum TeamLedger {
    static let schema = 1

    struct Export: Codable {
        var schema: Int
        var machine: String
        var generated: Date
        var days: [Day]
    }

    struct Day: Codable {
        var date: Date
        var projects: [Row]
    }

    struct Row: Codable {
        var project: String
        var tokens: Int
        var cost: Double
        var energyWh: Double
        var energyCost: Double
        var agentHours: Double
        var processes: Int
    }

    static func export(snapshot: MetricSnapshot, machine: String, now: Date = Date()) -> Export {
        let days = snapshot.chargebackDays.map { day in
            Day(
                date: Calendar.current.startOfDay(for: day.date),
                projects: day.projects.map { project in
                    Row(
                        project: project.name,
                        tokens: project.agentTokens,
                        cost: project.agentCost,
                        energyWh: project.energyWh,
                        energyCost: project.energyCost,
                        agentHours: project.agentHours,
                        processes: project.processes
                    )
                }
            )
        }
        return Export(schema: schema, machine: machine, generated: now, days: days)
    }

    static func json(_ export: Export) -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(export) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    static func csv(_ export: Export) -> String {
        var lines = ["machine,date,project,tokens,cost_usd,energy_wh,energy_cost_usd,agent_hours,processes"]
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        for day in export.days {
            for row in day.projects {
                let fields = [
                    export.machine,
                    formatter.string(from: day.date),
                    row.project.replacingOccurrences(of: ",", with: " "),
                    String(row.tokens),
                    String(format: "%.4f", row.cost),
                    String(format: "%.3f", row.energyWh),
                    String(format: "%.4f", row.energyCost),
                    String(format: "%.2f", row.agentHours),
                    String(row.processes)
                ]
                lines.append(fields.joined(separator: ","))
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Merge one or more exports. Rows for the same day and project add up;
    /// machines keep their own identity in the header list.
    static func merge(_ urls: [URL]) -> (export: Export, sources: [String], skipped: [String]) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var machines: [String] = []
        var skipped: [String] = []
        var buckets: [Date: [String: Row]] = [:]

        for url in urls {
            guard let data = try? Data(contentsOf: url),
                  let export = try? decoder.decode(Export.self, from: data)
            else {
                skipped.append(url.lastPathComponent)
                continue
            }
            machines.append(export.machine)
            for day in export.days {
                let key = Calendar.current.startOfDay(for: day.date)
                for row in day.projects {
                    var bucket = buckets[key] ?? [:]
                    if var existing = bucket[row.project] {
                        existing.tokens += row.tokens
                        existing.cost += row.cost
                        existing.energyWh += row.energyWh
                        existing.energyCost += row.energyCost
                        existing.agentHours += row.agentHours
                        existing.processes += row.processes
                        bucket[row.project] = existing
                    } else {
                        bucket[row.project] = row
                    }
                    buckets[key] = bucket
                }
            }
        }

        let days = buckets.keys.sorted().map { date in
            Day(date: date, projects: (buckets[date] ?? [:]).values.sorted { $0.cost > $1.cost })
        }
        return (
            Export(schema: schema, machine: machines.joined(separator: "+"), generated: Date(), days: days),
            machines,
            skipped
        )
    }
}
