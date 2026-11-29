import Foundation

enum ChargebackRange: String, CaseIterable, Identifiable, Sendable, Hashable {
    case today = "Today"
    case week = "7 days"
    case month = "30 days"
    case all = "All"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .today: "Today"
        case .week: "7d"
        case .month: "30d"
        case .all: "All"
        }
    }

    func start(now: Date = Date()) -> Date? {
        let calendar = Calendar.current
        switch self {
        case .today:
            return calendar.startOfDay(for: now)
        case .week:
            return calendar.startOfDay(for: calendar.date(byAdding: .day, value: -6, to: now) ?? now)
        case .month:
            return calendar.startOfDay(for: calendar.date(byAdding: .day, value: -29, to: now) ?? now)
        case .all:
            return nil
        }
    }
}

enum ChargebackFormat: String, Sendable {
    case csv = "CSV"
    case pdf = "PDF"
}

struct ProjectCharge: Codable, Identifiable, Sendable, Equatable {
    var date: Date
    var name: String
    var agentTokens: Int = 0
    var agentCost: Double = 0
    var energyWh: Double = 0
    var energyCost: Double = 0
    var agentHours: Double = 0
    var memory: UInt64 = 0
    var processes: Int = 0
    var ports: [Int] = []

    var id: String { "\(date.timeIntervalSince1970)-\(name)" }
    var totalCost: Double { agentCost + energyCost }
}

struct ChargebackDay: Codable, Identifiable, Sendable, Equatable {
    var date: Date
    var projects: [ProjectCharge] = []
    var id: Date { date }
}

struct ChargebackLine: Identifiable, Sendable, Equatable {
    var name: String
    var agentTokens: Int = 0
    var agentCost: Double = 0
    var energyWh: Double = 0
    var energyCost: Double = 0
    var agentHours: Double = 0
    var processes: Int = 0
    var ports: [Int] = []
    var days: Int = 0

    var id: String { name }
    var totalCost: Double { agentCost + energyCost }
}

struct ChargebackSummary: Sendable, Equatable {
    var range: ChargebackRange
    var start: Date?
    var end: Date
    var lines: [ChargebackLine]
    var dayCount: Int = 0

    var totalTokens: Int { lines.map(\.agentTokens).reduce(0, +) }
    var totalAgentCost: Double { lines.map(\.agentCost).reduce(0, +) }
    var totalEnergyWh: Double { lines.map(\.energyWh).reduce(0, +) }
    var totalEnergyCost: Double { lines.map(\.energyCost).reduce(0, +) }
    var totalAgentHours: Double { lines.map(\.agentHours).reduce(0, +) }
    var totalCost: Double { totalAgentCost + totalEnergyCost }
    var totalProcesses: Int { lines.map(\.processes).reduce(0, +) }

    var periodLabel: String {
        let startText = start?.formatted(date: .abbreviated, time: .omitted) ?? "First sample"
        return "\(startText) – \(end.formatted(date: .abbreviated, time: .omitted))"
    }
}
