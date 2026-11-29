import Foundation

/// Reads Claude Code's local JSONL transcript for prompt-cache state.
///
/// The CLI writes per-request usage rows with the token classes and, on newer
/// versions, the ephemeral cache split (`ephemeral_1h_input_tokens` /
/// `ephemeral_5m_input_tokens`). Loadhold uses those hints instead of guessing
/// whether a session is on a five-minute or one-hour cache.
///
/// Only the tail of each recently modified transcript is read. Nothing is
/// uploaded, and no OAuth token or vendor API is touched.
final class CacheGuardReader {
    private struct FileStamp: Equatable {
        var modified: Date
        var size: Int
        var fallback: TimeInterval
    }

    private struct FileResult {
        var stamp: FileStamp
        var session: CacheGuardSession?
    }

    private var cache: (date: Date, value: [CacheGuardSession])?
    private var files: [String: FileResult] = [:]
    private var lastFallback: TimeInterval?
    private let refreshInterval: TimeInterval = 20
    private let tailBytes = 2_000_000
    private let maxFiles = 40
    private let lookback: TimeInterval = 24 * 3600

    private let isoFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private let iso: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    func scan(now: Date = Date(), fallbackTTL: TimeInterval) -> [CacheGuardSession] {
        let fallback = max(60, fallbackTTL)
        if let cache, now.timeIntervalSince(cache.date) < refreshInterval, lastFallback == fallback {
            return cache.value
        }
        if lastFallback != fallback {
            files.removeAll()
            lastFallback = fallback
        }

        let root = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude/projects", isDirectory: true)
        guard FileManager.default.fileExists(atPath: root.path),
              let enumerator = FileManager.default.enumerator(
                at: root,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey],
                options: [.skipsHiddenFiles]
              )
        else {
            cache = (now, [])
            return []
        }

        struct Candidate {
            var url: URL
            var modified: Date
            var size: Int
        }

        var candidates: [Candidate] = []
        for case let url as URL in enumerator {
            guard url.pathExtension == "jsonl" else { continue }
            guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]),
                  values.isRegularFile == true,
                  let modified = values.contentModificationDate,
                  modified >= now.addingTimeInterval(-lookback),
                  let size = values.fileSize,
                  size > 0
            else { continue }
            candidates.append(Candidate(url: url, modified: modified, size: size))
            if candidates.count >= 400 { break }
        }

        candidates.sort { $0.modified > $1.modified }
        var fresh: [String: FileResult] = [:]
        var sessions: [CacheGuardSession] = []

        for candidate in candidates.prefix(maxFiles) {
            let stamp = FileStamp(modified: candidate.modified, size: candidate.size, fallback: fallback)
            let key = candidate.url.path
            let result: FileResult
            if let cached = files[key], cached.stamp == stamp {
                result = cached
            } else {
                result = FileResult(
                    stamp: stamp,
                    session: parse(url: candidate.url, size: candidate.size, fallback: fallback, now: now)
                )
            }
            fresh[key] = result
            if let session = result.session { sessions.append(session) }
        }

        files = fresh
        var byID: [String: CacheGuardSession] = [:]
        for session in sessions {
            if let existing = byID[session.id], existing.lastTurn > session.lastTurn { continue }
            byID[session.id] = session
        }
        let value = Array(byID.values.sorted { $0.lastTurn > $1.lastTurn }.prefix(20))
        cache = (now, value)
        return value
    }

    // MARK: - Parsing

    private func parse(url: URL, size: Int, fallback: TimeInterval, now: Date) -> CacheGuardSession? {
        guard let data = tail(of: url, size: size) else { return nil }

        struct Row {
            var date: Date
            var usage: TokenCounts
            var ttl: TimeInterval
            var source: CacheTTLSource
        }

        var sessionID = url.deletingPathExtension().lastPathComponent
        var cwd: String?
        var model = "unknown model"
        var isSidechain = false
        var lastTurn: Date?
        var lastUsage = TokenCounts()
        var lastTTL: TimeInterval = fallback
        var lastSource: CacheTTLSource = .fallback
        var knownTTL: (ttl: TimeInterval, source: CacheTTLSource)?
        var rows: [Row] = []
        var seenRequests = Set<String>()

        for line in data.split(separator: 0x0A) {
            guard !line.isEmpty,
                  let object = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any]
            else { continue }

            if let value = object["sessionId"] as? String ?? object["session_id"] as? String {
                sessionID = value
            }
            if let value = object["cwd"] as? String, cwd == nil {
                cwd = value
            }
            if let value = object["isSidechain"] as? Bool, value {
                isSidechain = true
            }

            guard object["type"] as? String == "assistant",
                  let message = object["message"] as? [String: Any],
                  let usage = message["usage"] as? [String: Any]
            else { continue }

            let requestID = object["requestId"] as? String
                ?? object["request_id"] as? String
                ?? message["id"] as? String
                ?? ""
            if !requestID.isEmpty, !seenRequests.insert(requestID).inserted {
                if let stamp = object["timestamp"] as? String, let date = parseDate(stamp) {
                    lastTurn = max(lastTurn ?? date, date)
                }
                continue
            }

            guard let stamp = object["timestamp"] as? String, let date = parseDate(stamp) else { continue }
            if let value = message["model"] as? String, value != "<synthetic>" {
                model = value
            }

            let tokens = TokenCounts(
                input: integer(usage["input_tokens"]),
                output: integer(usage["output_tokens"]),
                cacheRead: integer(usage["cache_read_input_tokens"]),
                cacheWrite: integer(usage["cache_creation_input_tokens"])
            )
            let hint = ttlHint(usage: usage, isSidechain: isSidechain, fallback: fallback)
            let effectiveHint: (ttl: TimeInterval, source: CacheTTLSource)
            if hint.source != .fallback {
                knownTTL = hint
                effectiveHint = hint
            } else if let knownTTL {
                effectiveHint = knownTTL
            } else {
                effectiveHint = hint
            }
            let row = Row(date: date, usage: tokens, ttl: effectiveHint.ttl, source: effectiveHint.source)
            rows.append(row)
            if lastTurn == nil || date > lastTurn! {
                lastTurn = date
                lastUsage = tokens
                lastTTL = effectiveHint.ttl
                lastSource = effectiveHint.source
            }
        }

        guard let lastTurn, lastUsage.total > 0 else { return nil }

        let recent = Array(rows.suffix(8))
        let input = recent.map(\.usage.input).reduce(0, +)
        let read = recent.map(\.usage.cacheRead).reduce(0, +)
        let write = recent.map(\.usage.cacheWrite).reduce(0, +)
        let denominator = input + read + write
        let ratio = denominator > 0 ? Double(read) / Double(denominator) : 0
        let invalidation = recent.count >= 3
            && ratio < 0.12
            && write >= 20_000
            && now.timeIntervalSince(lastTurn) < 20 * 60

        return CacheGuardSession(
            id: sessionID,
            agent: "Claude",
            project: cwd.map { URL(fileURLWithPath: $0).lastPathComponent },
            cwd: cwd,
            model: model,
            lastTurn: lastTurn,
            ttlSeconds: lastTTL,
            expiresAt: lastTurn.addingTimeInterval(lastTTL),
            usage: lastUsage,
            turns: rows.count,
            recentTurns: recent.count,
            cacheReadRatio: ratio,
            invalidationSuspected: invalidation,
            isSidechain: isSidechain,
            ttlSource: lastSource
        )
    }

    private func tail(of url: URL, size: Int) -> Data? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        if size > tailBytes {
            guard (try? handle.seek(toOffset: UInt64(size - tailBytes))) != nil else { return nil }
        }
        return try? handle.readToEnd()
    }

    private func ttlHint(usage: [String: Any], isSidechain: Bool, fallback: TimeInterval) -> (ttl: TimeInterval, source: CacheTTLSource) {
        if let creation = usage["cache_creation"] as? [String: Any] {
            if integer(creation["ephemeral_1h_input_tokens"]) > 0 {
                return (3600, .logOneHour)
            }
            if integer(creation["ephemeral_5m_input_tokens"]) > 0 {
                return (300, .logFiveMinutes)
            }
        }
        if isSidechain { return (300, .subagent) }
        return (fallback, .fallback)
    }

    private func integer(_ value: Any?) -> Int {
        (value as? NSNumber)?.intValue ?? 0
    }

    private func parseDate(_ value: String) -> Date? {
        if value.contains(".") {
            if let date = isoFractional.date(from: value) { return date }
        }
        return iso.date(from: value)
    }
}
