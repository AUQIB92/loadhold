import Foundation

// MARK: - Byte formatting

enum Fmt {
    static let formatterCache = NSCache<NSString, ByteCountFormatter>()

    static func bytes(_ value: UInt64, style: ByteCountFormatter.CountStyle = .memory) -> String {
        let b = ByteCountFormatter()
        b.countStyle = style
        b.allowedUnits = style == .file ? [.useKB, .useMB, .useGB] : [.useMB, .useGB]
        b.includesUnit = true
        b.isAdaptive = true
        b.zeroPadsFractionDigits = false
        return b.string(fromByteCount: Int64(value))
    }

    static func bytesShort(_ value: UInt64) -> String {
        let v = Double(value)
        if v >= 1_000_000_000_000 { return String(format: "%.2f TB", v / 1_000_000_000_000) }
        if v >= 1_000_000_000 { return String(format: v >= 100_000_000_000 ? "%.1f GB" : "%.2f GB", v / 1_000_000_000) }
        if v >= 1_000_000 { return String(format: "%.0f MB", v / 1_000_000) }
        if v >= 1_000 { return String(format: "%.0f KB", v / 1_000) }
        return "\(value) B"
    }

    /// Memory is binary (the Mac's 64 GB), storage is decimal (the Finder's 994 GB).
    static func mem(_ value: UInt64) -> String {
        let gib = Double(value) / 1_073_741_824
        if gib >= 100 { return String(format: "%.0f GB", gib) }
        return String(format: "%.2f GB", gib)
    }

    static func memCompact(_ value: UInt64) -> String {
        let gib = Double(value) / 1_073_741_824
        if gib >= 10 { return String(format: "%.0f GB", gib) }
        return String(format: "%.1f GB", gib)
    }

    static func memParts(_ value: UInt64) -> (String, String) {
        let gib = Double(value) / 1_073_741_824
        if gib >= 100 { return (String(format: "%.0f", gib), "GB") }
        return (String(format: "%.2f", gib), "GB")
    }

    static func rate(_ bps: Double) -> String {
        let v = max(0, bps)
        if v >= 1_000_000_000 { return String(format: "%.1f GB/s", v / 1_000_000_000) }
        if v >= 1_000_000 { return String(format: v >= 100_000_000 ? "%.0f MB/s" : "%.1f MB/s", v / 1_000_000) }
        if v >= 1_000 { return String(format: "%.0f kB/s", v / 1_000) }
        return String(format: "%.0f B/s", v)
    }

    static func percent(_ value: Double, decimals: Int = 0) -> String {
        String(format: "%.\(decimals)f%%", value)
    }

    static func compactCount(_ value: Int) -> String {
        if value >= 1_000_000 { return String(format: "%.2fM", Double(value) / 1_000_000) }
        if value >= 1_000 { return String(format: "%.1fk", Double(value) / 1_000) }
        return "\(value)"
    }

    static func money(_ value: Double, decimals: Int? = nil) -> String {
        if value <= 0 { return "$0.00" }
        if value < 0.01 { return "<$0.01" }
        if let decimals { return String(format: "$%.\(decimals)f", value) }
        if value >= 1_000 { return String(format: "$%.0f", value) }
        return String(format: "$%.2f", value)
    }

    static func tokensPerMinute(_ value: Double) -> String {
        value < 1 ? "0 tok/min" : "\(compactCount(Int(value))) tok/min"
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        let d = s / 86_400, h = (s % 86_400) / 3600, m = (s % 3600) / 60
        if d > 0 { return "\(d)d \(h)h" }
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    /// A tighter countdown for cache TTLs, where the last minute matters.
    static func cacheCountdown(_ seconds: TimeInterval) -> String {
        if seconds <= 0 { return "expired" }
        let total = Int(seconds.rounded(.up))
        if total < 60 { return "\(total)s" }
        let minutes = total / 60
        let remainder = total % 60
        if minutes < 60 {
            return remainder == 0 ? "\(minutes)m" : "\(minutes)m \(remainder)s"
        }
        let hours = minutes / 60
        let mins = minutes % 60
        return mins == 0 ? "\(hours)h" : "\(hours)h \(mins)m"
    }

    static func uptime(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        let d = s / 86_400, h = (s % 86_400) / 3600, m = (s % 3600) / 60
        if d > 0 { return "\(d)d \(h)h" }
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

extension Date {
    var shortTime: String {
        formatted(date: .omitted, time: .shortened)
    }
}
