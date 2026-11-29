import SwiftUI

/// A single key cap, used by the shortcut sheet and the command palette.
struct KeyCap: View {
    var text: String
    @Environment(\.palette) private var palette

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold, design: .rounded))
            .foregroundStyle(palette.ink)
            .frame(minWidth: 20, minHeight: 20)
            .padding(.horizontal, 4)
            .background(palette.cardHi, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                    .strokeBorder(palette.line, lineWidth: 0.8)
            )
            .overlay(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(palette.line.opacity(0.55))
                    .frame(height: 1)
                    .padding(.horizontal, 3)
                    .padding(.bottom, 2.5)
            }
            .shadow(color: .black.opacity(palette.isDark ? 0.35 : 0.07), radius: 1, y: 1)
    }
}

private struct ShortcutItem: Identifiable {
    let id = UUID()
    var keys: [String]
    var title: String
    var detail: String
    var symbol: String
    var tint: Color
}

private struct ShortcutGroup: Identifiable {
    let id = UUID()
    var title: String
    var items: [ShortcutItem]
}

struct ShortcutsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode

    private var groups: [ShortcutGroup] {
        [
            ShortcutGroup(title: "Ask & act", items: [
                ShortcutItem(keys: ["⌘", "J"], title: "Ask Loadhold", detail: "On-device answer from local telemetry", symbol: "sparkles", tint: palette.agents),
                ShortcutItem(keys: ["⌘", "K"], title: "Command palette", detail: "Tabs, themes and actions", symbol: "command", tint: palette.accent),
                ShortcutItem(keys: ["⌘", "R"], title: "Sample now", detail: "Take a fresh reading", symbol: "arrow.clockwise", tint: palette.network),
                ShortcutItem(keys: ["⌘", ","], title: "Settings", detail: "Budgets, alerts, menu bar and theme", symbol: "gearshape", tint: palette.ink2),
                ShortcutItem(keys: ["⌃⌥⌘H"], title: "Hold / resume", detail: "Pause the riskiest session from anywhere", symbol: "pause.circle", tint: palette.red),
                ShortcutItem(keys: ["⇧", "⌘", "R"], title: "Share session receipt", detail: "PNG of the riskiest session", symbol: "doc.on.doc", tint: palette.accent)
            ]),
            ShortcutGroup(title: "Move around", items: [
                ShortcutItem(keys: ["⌘", "1"], title: "Overview", detail: "Score, signals and every gauge", symbol: "square.grid.2x2", tint: palette.cpu),
                ShortcutItem(keys: ["⌘", "2"], title: "Timeline", detail: "Scrub what changed", symbol: "clock.arrow.circlepath", tint: palette.memory),
                ShortcutItem(keys: ["⌘", "3"], title: "CPU", detail: "Cores, load and top processes", symbol: "cpu", tint: palette.cpu),
                ShortcutItem(keys: ["⌘", "4"], title: "Memory", detail: "Pressure, swap and app groups", symbol: "memorychip", tint: palette.memory),
                ShortcutItem(keys: ["⌘", "5"], title: "Disk", detail: "Volumes, throughput and space", symbol: "internaldrive", tint: palette.disk),
                ShortcutItem(keys: ["⌘", "6"], title: "Network", detail: "Interfaces and live throughput", symbol: "network", tint: palette.network),
                ShortcutItem(keys: ["⌘", "7"], title: "GPU", detail: "Utilisation, memory and engines", symbol: "cpu.fill", tint: palette.gpu),
                ShortcutItem(keys: ["⌘", "8"], title: "Battery", detail: "Charge, health and time left", symbol: "battery.75percent", tint: palette.battery),
                ShortcutItem(keys: ["⌘", "9"], title: "Fans", detail: "RPM, sensors and thermal state", symbol: "fan", tint: palette.disk)
            ]),
            ShortcutGroup(title: "Agents & developers", items: [
                ShortcutItem(keys: ["⌘", "⇧", "J"], title: "Jump to Agents", detail: "Watchdog, sessions and budgets", symbol: "sparkles", tint: palette.agents),
                ShortcutItem(keys: ["⌘", "⇧", "T"], title: "Jump to Tokens", detail: "Spend, burn rate and session ledger", symbol: "creditcard", tint: palette.agents),
                ShortcutItem(keys: ["⌘", "⇧", "D"], title: "Jump to Developer", detail: "Projects, ports and containers", symbol: "hammer", tint: palette.projects),
                ShortcutItem(keys: ["⌘", "⇧", "C"], title: "Copy snapshot", detail: "The whole reading as JSON", symbol: "doc.on.doc", tint: palette.memory)
            ]),
            ShortcutGroup(title: "In any panel", items: [
                ShortcutItem(keys: ["esc"], title: "Close the panel", detail: "Ask, palette or this sheet", symbol: "xmark", tint: palette.ink2),
                ShortcutItem(keys: ["↑", "↓"], title: "Move the selection", detail: "Command palette results", symbol: "arrow.up.arrow.down", tint: palette.ink2),
                ShortcutItem(keys: ["↑", "↓"], title: "Scroll the page", detail: "When no text field is focused", symbol: "arrow.up.and.down", tint: palette.ink2),
                ShortcutItem(keys: ["⏎"], title: "Run the selection", detail: "Command palette result", symbol: "return", tint: palette.ink2),
                ShortcutItem(keys: ["⌘", "/"], title: "This sheet", detail: "Every shortcut, anywhere", symbol: "keyboard", tint: palette.accent)
            ])
        ]
    }

    var body: some View {
        ZStack {
            if !renderMode {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture { model.shortcutsOpen = false }
            }

            VStack(spacing: 0) {
                header
                Divider().opacity(0.5)
                Group {
                    if renderMode {
                        VStack(alignment: .leading, spacing: 18) { content }
                    } else {
                        ScrollView { VStack(alignment: .leading, spacing: 18) { content } }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 18)

                Divider().opacity(0.5)
                footer
            }
            .frame(width: 640)
            .background(palette.raised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(palette.line, lineWidth: 0.8)
            )
            .shadow(color: .black.opacity(0.3), radius: 30, y: 12)
            .offset(y: renderMode ? 0 : -30)
        }
        .onExitCommand { model.shortcutsOpen = false }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "keyboard")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.accent)
                .frame(width: 30, height: 30)
                .background(palette.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text("Keyboard shortcuts")
                    .font(.system(size: 13.5, weight: .semibold))
                Text("Work the whole app without leaving the keys.")
                    .font(.system(size: 9.5))
                    .foregroundStyle(palette.ink2)
            }
            Spacer()
            KeyCap(text: "esc")
            Button {
                model.shortcutsOpen = false
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(palette.ink2)
                    .frame(width: 24, height: 24)
                    .background(palette.cardHi, in: Circle())
            }
            .buttonStyle(.plain)
            .help("Close")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private var content: some View {
        ForEach(groups) { group in
            VStack(alignment: .leading, spacing: 7) {
                Text(group.title.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(palette.ink3)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], alignment: .leading, spacing: 3) {
                    ForEach(group.items) { item in
                        row(item)
                    }
                }
            }
        }
    }

    private func row(_ item: ShortcutItem) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 3) {
                ForEach(item.keys, id: \.self) { key in
                    KeyCap(text: key)
                }
            }
            .frame(width: 78, alignment: .leading)
            Image(systemName: item.symbol)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(item.tint)
                .frame(width: 13)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(.system(size: 10.5, weight: .medium))
                Text(item.detail)
                    .font(.system(size: 8.5))
                    .foregroundStyle(palette.ink3)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 6)
        .background(palette.card.opacity(0.42), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: "command")
            Text("Shortcuts work anywhere in the main window, even with a panel open.")
            Spacer()
            KeyCap(text: "⌘ /")
        }
        .font(.system(size: 8.5))
        .foregroundStyle(palette.ink3)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
