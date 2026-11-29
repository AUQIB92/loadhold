import SwiftUI

// MARK: - Palette

/// A complete color + type palette for one of the eight Loadhold themes.
struct Palette: Equatable {
    var id: String
    var name: String
    var detail: String
    var isDark: Bool
    var bg: Color
    var card: Color
    var cardHi: Color
    var raised: Color
    var ink: Color
    var ink2: Color
    var ink3: Color
    var line: Color
    var accent: Color
    var cpu: Color
    var memory: Color
    var neural: Color
    var disk: Color
    var network: Color
    var gpu: Color
    var battery: Color
    var projects: Color
    var agents: Color
    var claude: Color
    var codex: Color
    var sound: Color
    var bluetooth: Color
    var red: Color
    /// Rounded numbers use this design (`.rounded`, `.monospaced`, `.serif`).
    var numberDesign: Font.Design
    var usesPixelFont: Bool = false

    var shadow: Color { isDark ? .black.opacity(0.55) : Color(hex: 0x0F1E46).opacity(0.18) }

    /// The soft gradient wash used behind the titlebar and overview.
    var glow: LinearGradient {
        LinearGradient(
            colors: [accent.opacity(isDark ? 0.16 : 0.10), cpu.opacity(0.05), .clear],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    func color(for kind: MetricKind) -> Color {
        switch kind {
        case .cpu: return cpu
        case .memory: return memory
        case .gpu: return gpu
        case .disk: return disk
        case .network: return network
        case .neural: return neural
        case .battery: return battery
        case .agents: return agents
        case .projects: return projects
        case .fans: return disk
        case .sound: return sound
        case .bluetooth: return bluetooth
        }
    }
}

struct ThemeDescriptor: Identifiable, Hashable {
    let id: String
    let name: String
}

extension Palette {
    static func make(id: String, dark: Bool) -> Palette {
        switch id {
        case "terminal":
            return Palette(
                id: id, name: "Terminal", detail: "Phosphor green on near-black, with Geist Pixel numbers.",
                isDark: true, bg: Color(hex: 0x060B07), card: Color(hex: 0x0C140E),
                cardHi: Color(hex: 0x121D14), raised: Color(hex: 0x0A110C),
                ink: Color(hex: 0xE6FFEE), ink2: Color(hex: 0x8FBF9D), ink3: Color(hex: 0x4F7559),
                line: Color.white.opacity(0.10), accent: Color(hex: 0x39FF7A),
                cpu: Color(hex: 0x39FF7A), memory: Color(hex: 0x2EE6D6), neural: Color(hex: 0xB59CFF),
                disk: Color(hex: 0xC6F24E), network: Color(hex: 0x5CC8FF), gpu: Color(hex: 0xFF6FD8),
                battery: Color(hex: 0x7DFF5A), projects: Color(hex: 0xFFB000), agents: Color(hex: 0xB59CFF),
                claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                numberDesign: .monospaced, usesPixelFont: true
            )
        case "amber":
            return Palette(
                id: id, name: "Amber", detail: "The amber of an old screen on near-black, with SF Mono numbers.",
                isDark: true, bg: Color(hex: 0x0E0A04), card: Color(hex: 0x171006),
                cardHi: Color(hex: 0x211708), raised: Color(hex: 0x120C05),
                ink: Color(hex: 0xFFF3D6), ink2: Color(hex: 0xC2A671), ink3: Color(hex: 0x7A6539),
                line: Color(hex: 0xFFB000).opacity(0.14), accent: Color(hex: 0xFFB000),
                cpu: Color(hex: 0xFFB000), memory: Color(hex: 0xFF7A3D), neural: Color(hex: 0xC6A0F0),
                disk: Color(hex: 0xFFE066), network: Color(hex: 0x7FC8C2), gpu: Color(hex: 0xF08AA8),
                battery: Color(hex: 0xC9D86A), projects: Color(hex: 0xFF5E2B), agents: Color(hex: 0xC6A0F0),
                claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                numberDesign: .monospaced
            )
        case "midnight":
            return Palette(
                id: id, name: "Midnight", detail: "Deep navy, with blues and violets.",
                isDark: true, bg: Color(hex: 0x0B1120), card: Color(hex: 0x121A2E),
                cardHi: Color(hex: 0x1A2440), raised: Color(hex: 0x0E1628),
                ink: Color(hex: 0xEAF0FF), ink2: Color(hex: 0x9AAAC8), ink3: Color(hex: 0x5C6C8C),
                line: Color.white.opacity(0.10), accent: Color(hex: 0x6E9BFF),
                cpu: Color(hex: 0x6E9BFF), memory: Color(hex: 0xA68CFF), neural: Color(hex: 0xC99BFF),
                disk: Color(hex: 0xF5C76B), network: Color(hex: 0x4FD8CB), gpu: Color(hex: 0xF59AC4),
                battery: Color(hex: 0x62E0A0), projects: Color(hex: 0xFF8F6B), agents: Color(hex: 0xC99BFF),
                claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                numberDesign: .rounded
            )
        case "plum":
            return Palette(
                id: id, name: "Plum", detail: "Dark plum, with lavender and pink.",
                isDark: true, bg: Color(hex: 0x150E17), card: Color(hex: 0x1E141F),
                cardHi: Color(hex: 0x291B2B), raised: Color(hex: 0x19101B),
                ink: Color(hex: 0xFBEFFC), ink2: Color(hex: 0xC3A6C8), ink3: Color(hex: 0x7E6784),
                line: Color.white.opacity(0.10), accent: Color(hex: 0xF28CC4),
                cpu: Color(hex: 0xC79BF2), memory: Color(hex: 0xF28CC4), neural: Color(hex: 0xB7A2FF),
                disk: Color(hex: 0xF2C98B), network: Color(hex: 0x8BD0F2), gpu: Color(hex: 0xE57FD2),
                battery: Color(hex: 0x9BE3B0), projects: Color(hex: 0xF5A08B), agents: Color(hex: 0xB7A2FF),
                claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                numberDesign: .rounded
            )
        case "neon":
            return Palette(
                id: id, name: "Neon", detail: "Deep purple, with yellow, orange and cyan, and SF Mono numbers.",
                isDark: true, bg: Color(hex: 0x2D2B55), card: Color(hex: 0x35336A),
                cardHi: Color(hex: 0x3F3C7C), raised: Color(hex: 0x302E60),
                ink: Color(hex: 0xFFFDF4), ink2: Color(hex: 0xC8C3E8), ink3: Color(hex: 0x8D88B8),
                line: Color.white.opacity(0.13), accent: Color(hex: 0xFAD000),
                cpu: Color(hex: 0xFAD000), memory: Color(hex: 0xB362FF), neural: Color(hex: 0xA599E9),
                disk: Color(hex: 0xFF9D00), network: Color(hex: 0x9EFFFF), gpu: Color(hex: 0xFB94FF),
                battery: Color(hex: 0xA5FF90), projects: Color(hex: 0xFF628C), agents: Color(hex: 0xA599E9),
                claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                numberDesign: .monospaced
            )
        case "champagne":
            return Palette(
                id: id, name: "Champagne", detail: "Warm dark, with golds and New York numbers.",
                isDark: true, bg: Color(hex: 0x15120C), card: Color(hex: 0x1E1A12),
                cardHi: Color(hex: 0x292419), raised: Color(hex: 0x19150E),
                ink: Color(hex: 0xFFF8E8), ink2: Color(hex: 0xCBBE9F), ink3: Color(hex: 0x877B5E),
                line: Color.white.opacity(0.10), accent: Color(hex: 0xE6C88E),
                cpu: Color(hex: 0xE6C88E), memory: Color(hex: 0xDDA9A2), neural: Color(hex: 0xBFA9DE),
                disk: Color(hex: 0xF0DDA6), network: Color(hex: 0xA9C7B8), gpu: Color(hex: 0xD898AE),
                battery: Color(hex: 0xBCD392), projects: Color(hex: 0xE8A272), agents: Color(hex: 0xBFA9DE),
                claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                numberDesign: .serif
            )
        case "paper":
            return Palette(
                id: id, name: "Paper", detail: "Warm off-white, with charts in ink and New York numbers.",
                isDark: false, bg: Color(hex: 0xF4EEE2), card: Color(hex: 0xEDE6D8),
                cardHi: Color(hex: 0xE3DACA), raised: Color(hex: 0xF9F4EA),
                ink: Color(hex: 0x1D1D1F), ink2: Color(hex: 0x5C574E), ink3: Color(hex: 0x948D80),
                line: Color.black.opacity(0.09), accent: Color(hex: 0x1F3A5F),
                cpu: Color(hex: 0x1F3A5F), memory: Color(hex: 0x5E3A6E), neural: Color(hex: 0x5A478A),
                disk: Color(hex: 0x9A6B12), network: Color(hex: 0x2E6E64), gpu: Color(hex: 0x93365A),
                battery: Color(hex: 0x3E6B2E), projects: Color(hex: 0xB0452A), agents: Color(hex: 0x5A478A),
                claude: Color(hex: 0xD97757), codex: Color(hex: 0x10A37F), sound: Color(hex: 0xC2379B),
                bluetooth: Color(hex: 0x0891B2), red: Color(hex: 0xE0352B),
                numberDesign: .serif
            )
        default:
            if dark {
                return Palette(
                    id: "vitals", name: "Loadhold", detail: "Loadhold’s own: the Mac’s light or dark, and every chart in its own color.",
                    isDark: true, bg: Color(hex: 0x131315), card: Color(hex: 0x1F1F22),
                    cardHi: Color(hex: 0x27272B), raised: Color(hex: 0x1A1A1D),
                    ink: Color(hex: 0xF5F5F7), ink2: Color(hex: 0xA1A1A6), ink3: Color(hex: 0x6E6E73),
                    line: Color.white.opacity(0.10), accent: Color(hex: 0x0A84FF),
                    cpu: Color(hex: 0x3987E5), memory: Color(hex: 0x9085E9), neural: Color(hex: 0x9085E9),
                    disk: Color(hex: 0xC98500), network: Color(hex: 0x199E70), gpu: Color(hex: 0xD55181),
                    battery: Color(hex: 0x2FA83A), projects: Color(hex: 0xD95926), agents: Color(hex: 0xB37DF7),
                    claude: Color(hex: 0xE38B6E), codex: Color(hex: 0x2BC095), sound: Color(hex: 0xD955B3),
                    bluetooth: Color(hex: 0x22A8CC), red: Color(hex: 0xFF5A50),
                    numberDesign: .rounded
                )
            }
            return Palette(
                id: "vitals", name: "Loadhold", detail: "Loadhold’s own: the Mac’s light or dark, and every chart in its own color.",
                isDark: false, bg: Color(hex: 0xFFFFFF), card: Color(hex: 0xF5F5F7),
                cardHi: Color(hex: 0xE8E8ED), raised: Color(hex: 0xFFFFFF),
                ink: Color(hex: 0x1D1D1F), ink2: Color(hex: 0x6E6E73), ink3: Color(hex: 0xA1A1A6),
                line: Color.black.opacity(0.08), accent: Color(hex: 0x007AFF),
                cpu: Color(hex: 0x2A78D6), memory: Color(hex: 0x4A3AA7), neural: Color(hex: 0x4A3AA7),
                disk: Color(hex: 0xEDA100), network: Color(hex: 0x1BAF7A), gpu: Color(hex: 0xE87BA4),
                battery: Color(hex: 0x008300), projects: Color(hex: 0xEB6834), agents: Color(hex: 0x7E3AD6),
                claude: Color(hex: 0xD97757), codex: Color(hex: 0x10A37F), sound: Color(hex: 0xC2379B),
                bluetooth: Color(hex: 0x0891B2), red: Color(hex: 0xE0352B),
                numberDesign: .rounded
            )
        }
    }

    static let themes: [ThemeDescriptor] = [
        ThemeDescriptor(id: "vitals", name: "Loadhold"), ThemeDescriptor(id: "terminal", name: "Terminal"),
        ThemeDescriptor(id: "amber", name: "Amber"), ThemeDescriptor(id: "midnight", name: "Midnight"),
        ThemeDescriptor(id: "plum", name: "Plum"), ThemeDescriptor(id: "neon", name: "Neon"),
        ThemeDescriptor(id: "champagne", name: "Champagne"), ThemeDescriptor(id: "paper", name: "Paper")
    ]
}

// MARK: - Environment

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.make(id: "vitals", dark: false)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

// MARK: - Hex

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

// MARK: - Typography

extension Font {
    static func vitalsNumber(_ size: CGFloat, palette: Palette) -> Font {
        if palette.usesPixelFont {
            return .custom("Geist Pixel Square", size: size * 0.9)
        }
        return .system(size: size, weight: .semibold, design: palette.numberDesign)
    }

    static func vitalsLabel(_ size: CGFloat = 11.5) -> Font {
        .system(size: size, weight: .medium)
    }
}
