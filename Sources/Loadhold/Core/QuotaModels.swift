import Foundation

/// Local plan label. Loadhold never calls a vendor usage API, so the tier is a
/// label and the token caps are user-entered estimates, not vendor facts.
enum QuotaPlanTier: String, CaseIterable, Identifiable, Sendable {
    case claudePro = "Claude Pro"
    case claudeMax = "Claude Max"
    case claudeUltra = "Claude Ultra"
    case codex = "Codex"
    case api = "API"
    case custom = "Custom"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .claudePro: "Pro"
        case .claudeMax: "Max"
        case .claudeUltra: "Ultra"
        case .codex: "Codex"
        case .api: "API"
        case .custom: "Custom"
        }
    }

    var note: String {
        switch self {
        case .claudePro: "Claude Pro — set the 5-hour and weekly token caps from your plan page."
        case .claudeMax: "Claude Max — set the caps manually; Loadhold does not read vendor limits."
        case .claudeUltra: "Claude Ultra — set the caps manually; Loadhold does not read vendor limits."
        case .codex: "Codex — use the local token ledger with your own 5-hour/weekly caps."
        case .api: "Pay-as-you-go API — use a daily dollar budget; quota windows are optional."
        case .custom: "Custom — name your plan and set either token cap."
        }
    }
}

struct QuotaWindow: Sendable, Equatable {
    var windowSeconds: TimeInterval = 0
    var usedTokens: Int = 0
    var capTokens: Int = 0
    var burnTokensPerMinute: Double = 0
    var timeToWall: TimeInterval? = nil
    /// How much of the window the local sample history actually covers.
    var coverage: TimeInterval = 0

    var fraction: Double {
        guard capTokens > 0 else { return 0 }
        return min(1.5, Double(usedTokens) / Double(capTokens))
    }

    var isConfigured: Bool { capTokens > 0 }

    var isAtWall: Bool { capTokens > 0 && usedTokens >= capTokens }
}

struct QuotaPacerState: Sendable, Equatable {
    var plan: QuotaPlanTier = .claudeMax
    var fiveHour = QuotaWindow(windowSeconds: 5 * 3600)
    var weekly = QuotaWindow(windowSeconds: 7 * 86_400)
    var timeToWall: TimeInterval? = nil
    var anomaly: Bool = false
    var anomalyRatio: Double = 0
    var updated: Date = .distantPast
    var sampleCoverage: TimeInterval = 0

    var isConfigured: Bool { fiveHour.isConfigured || weekly.isConfigured }

    var nearestWindow: QuotaWindow? {
        let windows = [fiveHour, weekly].filter(\.isConfigured)
        guard !windows.isEmpty else { return nil }
        if let atWall = windows.first(where: \.isAtWall) { return atWall }
        return windows.min { ($0.timeToWall ?? .greatestFiniteMagnitude) < ($1.timeToWall ?? .greatestFiniteMagnitude) }
    }
}
