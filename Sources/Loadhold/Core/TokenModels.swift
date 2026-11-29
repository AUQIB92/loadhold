import Foundation

// MARK: - Token classes

/// The four token classes the CLIs bill differently. Never collapse them into
/// one number: a cache read is roughly a tenth of fresh input, and output is
/// several times more expensive than either.
struct TokenCounts: Sendable, Equatable, Hashable, Codable {
    var input: Int = 0
    var output: Int = 0
    var cacheRead: Int = 0
    var cacheWrite: Int = 0

    var total: Int { input + output + cacheRead + cacheWrite }
    var billed: Int { total }

    var cacheHit: Double {
        let denominator = input + cacheRead + cacheWrite
        guard denominator > 0 else { return 0 }
        return Double(cacheRead) / Double(denominator)
    }

    static func + (lhs: TokenCounts, rhs: TokenCounts) -> TokenCounts {
        TokenCounts(
            input: lhs.input + rhs.input,
            output: lhs.output + rhs.output,
            cacheRead: lhs.cacheRead + rhs.cacheRead,
            cacheWrite: lhs.cacheWrite + rhs.cacheWrite
        )
    }

    static func += (lhs: inout TokenCounts, rhs: TokenCounts) {
        lhs = lhs + rhs
    }
}

// MARK: - Per-turn usage points

/// One assistant turn as written by the CLI itself: a timestamp, the token
/// classes for that turn, and the cheapest local price we can derive. This is
/// the only honest way to build a rolling 5-hour or weekly window; session
/// totals cannot be sliced back into time.
struct TokenUsagePoint: Sendable, Equatable, Identifiable, Codable {
    var date: Date
    var tokens: TokenCounts
    var cost: Double
    var agent: String
    var sessionID: String
    var model: String?

    var id: String {
        let millis = Int(date.timeIntervalSince1970 * 1000)
        return "\(agent)|\(sessionID)|\(millis)|\(tokens.total)"
    }

    var tokenTotal: Int { tokens.total }
}

// MARK: - Session ledger

struct TokenModelUsage: Sendable, Equatable, Identifiable, Codable {
    var name: String
    var tokens: TokenCounts
    var cost: Double?

    var id: String { name }
}

struct TokenSession: Identifiable, Sendable, Equatable, Codable {
    var id: String
    var agent: String
    var project: String?
    var cwd: String?
    var branch: String?
    var started: Date
    var updated: Date
    var tokens: TokenCounts
    var turns: Int = 0
    var toolCalls: Int = 0
    var models: [TokenModelUsage] = []

    /// Cumulative cost written by the CLI itself, when it writes one.
    var reportedCost: Double?
    /// Today's cost, computed from today's token classes and the local price table.
    var dailyCost: Double = 0
    /// Live burn, smoothed by the reader.
    var burnTokensPerMinute: Double = 0
    var burnUSDPerHour: Double = 0

    var modelLabel: String {
        let names = models.map(\.name).filter { !$0.isEmpty }
        if names.isEmpty { return "unknown model" }
        if names.count == 1 { return Self.prettyModel(names[0]) }
        return "\(Self.prettyModel(names[0])) +\(names.count - 1)"
    }

    var title: String {
        project ?? cwd.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Unattributed"
    }

    /// The session cost to show on a card: the vendor total when present,
    /// otherwise today's computed cost.
    var sessionCost: Double {
        if let reportedCost, reportedCost > 0 { return reportedCost }
        return dailyCost
    }

    static func prettyModel(_ raw: String) -> String {
        var value = raw
        for prefix in ["anthropic/", "openai/", "google/"] where value.hasPrefix(prefix) {
            value.removeFirst(prefix.count)
        }
        value = value
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
        var words = value.split(separator: " ").map(String.init)

        // "claude-opus-5-5" reads better as "Claude Opus 5.5".
        if words.count >= 3,
           let major = Int(words[words.count - 2]),
           let minor = Int(words[words.count - 1]) {
            words.removeLast(2)
            words.append("\(major).\(minor)")
        }

        return words
            .map { word in
                switch word.lowercased() {
                case "gpt": return "GPT"
                case "codex": return "Codex"
                case "pro": return "Pro"
                default: break
                }
                if word.first?.isNumber == true { return word }
                return word.prefix(1).uppercased() + String(word.dropFirst())
            }
            .joined(separator: " ")
    }
}

struct TokenTotals: Sendable, Equatable {
    var tokens = TokenCounts()
    var cost: Double = 0
    var sessions: Int = 0
    var turns: Int = 0
    var byAgent: [String: TokenCounts] = [:]
    var costByAgent: [String: Double] = [:]
    var generated: Date = .distantPast

    var cacheHit: Double { tokens.cacheHit }
}

// MARK: - The slice attached to a live agent card

struct AgentTokenSlice: Sendable, Equatable {
    var sessionID: String
    var model: String
    var tokens: TokenCounts
    var dailyCost: Double
    var sessionCost: Double
    var burnTokensPerMinute: Double
    var burnUSDPerHour: Double
    var cacheHit: Double
    var budgetUSD: Double
    var budgetFraction: Double
    var breach: Bool
    var warn: Bool
    /// Last assistant usage timestamp, used to keep an otherwise-idle process
    /// from being parked while tokens are still flowing.
    var lastTurn: Date = .distantPast
}

// MARK: - Prices

struct ModelPrice: Codable, Sendable, Equatable {
    var input: Double
    var output: Double
    var cacheWrite: Double
    var cacheRead: Double
}

/// A local, editable price table. Every number is per million tokens, in USD.
/// Nothing is fetched; unknown models are shown as unpriced rather than guessed.
struct PriceTable: Codable, Sendable {
    var models: [String: ModelPrice]
    var updated: String

    static let defaults = PriceTable(
        models: [
            "claude-opus-5-5": ModelPrice(input: 15, output: 75, cacheWrite: 18.75, cacheRead: 1.50),
            "claude-sonnet-5-5": ModelPrice(input: 3, output: 15, cacheWrite: 3.75, cacheRead: 0.30),
            "claude-haiku-5-5": ModelPrice(input: 0.80, output: 4, cacheWrite: 1.00, cacheRead: 0.08),
            "gpt-5-codex": ModelPrice(input: 1.25, output: 10, cacheWrite: 1.25, cacheRead: 0.125),
            "gpt-5": ModelPrice(input: 1.25, output: 10, cacheWrite: 1.25, cacheRead: 0.125),
            "gemini-2.5-pro": ModelPrice(input: 1.25, output: 10, cacheWrite: 1.25, cacheRead: 0.31)
        ],
        updated: "2026-11-29"
    )

    static var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Loadhold/prices.json")
    }

    static func load() -> PriceTable {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(PriceTable.self, from: data),
              !decoded.models.isEmpty
        else {
            writeDefaults()
            return defaults
        }
        // Merge new defaults for models the user has not overridden.
        var merged = decoded
        for (key, value) in defaults.models where merged.models[key] == nil {
            merged.models[key] = value
        }
        return merged
    }

    static func writeDefaults() {
        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(defaults) {
            try? data.write(to: fileURL)
        }
    }

    func price(for model: String) -> ModelPrice? {
        let normalized = model
            .lowercased()
            .replacingOccurrences(of: "anthropic/", with: "")
            .replacingOccurrences(of: "openai/", with: "")
            .replacingOccurrences(of: "google/", with: "")

        if let exact = models[normalized] { return exact }

        // Stable vendor families: a new dated snapshot should inherit the family
        // price until the user adds an exact row.
        let families: [(String, String)] = [
            ("claude-opus", "claude-opus-5-5"),
            ("claude-sonnet", "claude-sonnet-5-5"),
            ("claude-haiku", "claude-haiku-5-5"),
            ("opus", "claude-opus-5-5"),
            ("sonnet", "claude-sonnet-5-5"),
            ("haiku", "claude-haiku-5-5"),
            ("gpt-5-codex", "gpt-5-codex"),
            ("gpt-5", "gpt-5"),
            ("gemini-2.5-pro", "gemini-2.5-pro")
        ]
        for (needle, key) in families where normalized.contains(needle) {
            if let price = models[key] { return price }
        }
        return nil
    }

    func cost(_ tokens: TokenCounts, model: String) -> Double {
        guard let price = price(for: model) else { return 0 }
        return (Double(tokens.input) * price.input
            + Double(tokens.output) * price.output
            + Double(tokens.cacheWrite) * price.cacheWrite
            + Double(tokens.cacheRead) * price.cacheRead) / 1_000_000
    }

    func cost(models: [TokenModelUsage]) -> Double {
        models.reduce(0) { total, model in
            total + cost(model.tokens, model: model.name)
        }
    }

    var pricedModelCount: Int { models.count }
}
