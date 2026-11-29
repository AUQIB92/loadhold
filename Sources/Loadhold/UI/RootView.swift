import SwiftUI
import AppKit

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.renderMode) private var renderMode

    private var palette: Palette {
        Palette.make(id: model.themeID, dark: colorScheme == .dark)
    }

    private var preferredScheme: ColorScheme? {
        switch model.themeID {
        case "vitals": nil
        case "paper": .light
        default: .dark
        }
    }

    var body: some View {
        ZStack {
            palette.bg.ignoresSafeArea()
            LinearGradient(colors: [palette.accent.opacity(0.04), .clear], startPoint: .top, endPoint: .center)
                .frame(height: 260)
                .frame(maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TitleBar()
                Rectangle().fill(palette.line).frame(height: 0.8)
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .clipped()
            }
            .frame(width: renderMode ? 1280 : nil, height: renderMode ? 840 : nil, alignment: .top)
            .clipped()

            if model.askOpen {
                AskLoadholdView()
                    .transition(.opacity)
                    .zIndex(20)
            } else if model.shortcutsOpen {
                ShortcutsView()
                    .transition(.opacity)
                    .zIndex(15)
            } else if model.paletteOpen {
                CommandPalette()
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .environment(\.palette, palette)
        .preferredColorScheme(preferredScheme)
        .sheet(item: $model.inspectorProcess) { process in
            ProcessInspectorView(process: process)
                .environmentObject(model)
                .environment(\.palette, palette)
                .frame(minWidth: 640, minHeight: 620)
        }
        .sheet(item: $model.stopTarget) { target in
            StopPreviewView(target: target)
                .environmentObject(model)
                .environment(\.palette, palette)
        }
        .sheet(isPresented: $model.settingsOpen) {
            SettingsView()
                .environmentObject(model)
                .environment(\.palette, palette)
                .frame(width: 560, height: 620)
        }
        .sheet(isPresented: $model.licenseOpen) {
            LicenseView()
                .environmentObject(model)
                .environment(\.palette, palette)
                .interactiveDismissDisabled(model.license.needsActivation)
        }
        .onAppear {
            if !model.demoMode && !model.isSampling { model.start() }
            if !renderMode, model.license.needsActivation { model.licenseOpen = true }
        }
        .background(WindowDragArea())
    }

    @ViewBuilder private var content: some View {
        switch model.selectedTab {
        case .overview:
            OverviewView()
        case .timeline:
            TimelineDetailView()
        case .cpu:
            CPUDetailView()
        case .memory:
            MemoryDetailView()
        case .disk:
            DiskDetailView()
        case .network:
            NetworkDetailView()
        case .gpu:
            GPUDetailView()
        case .battery:
            BatteryDetailView()
        case .fans:
            FansDetailView()
        case .sound:
            SoundDetailView()
        case .bluetooth:
            BluetoothDetailView()
        case .developer:
            DeveloperView()
        case .agents:
            AgentsDetailView()
        case .tokens:
            TokensDetailView()
        }
    }
}

// MARK: - Title bar

struct TitleBar: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode

    var body: some View {
        ZStack(alignment: .leading) {
            if renderMode {
                HStack(spacing: 8) {
                    Circle().fill(Color(hex: 0xFF5F57)).frame(width: 12, height: 12)
                    Circle().fill(Color(hex: 0xFEBC2E)).frame(width: 12, height: 12)
                    Circle().fill(Color(hex: 0x28C840)).frame(width: 12, height: 12)
                }
                .padding(.leading, 18)
            }
            HStack(spacing: 10) {
            // Native traffic lights occupy the first ~70 points.
            TabStrip()
            Spacer(minLength: 6)
            Button {
                model.refreshNow()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(palette.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .help("Refresh now")

            Button {
                model.shortcutsOpen = true
            } label: {
                Image(systemName: "keyboard")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(palette.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .help("Keyboard shortcuts (⌘/)")

            Button {
                model.settingsOpen = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(palette.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
            .padding(.leading, 78)
            .padding(.trailing, 12)
            .padding(.top, 18)
            .padding(.bottom, 10)
            .background(palette.bg.opacity(0.94))
        }
    }
}

struct TabNavEntry: Identifiable {
    let id: String
    let label: String
    let symbol: String
    let tabs: [AppTab]

    var isGroup: Bool { tabs.count > 1 }
}

enum TabNav {
    /// Ordered by how often the destination is used. The agent ledger stays
    /// one click from the home screen; the commodity hardware panels sit
    /// together, and the occasional system panels sit at the end.
    static let entries: [TabNavEntry] = [
        TabNavEntry(
            id: "overview",
            label: "Overview",
            symbol: "square.grid.2x2",
            tabs: [.overview]
        ),
        TabNavEntry(
            id: "agents",
            label: "Agents",
            symbol: "sparkles",
            tabs: [.agents, .tokens, .developer]
        ),
        TabNavEntry(
            id: "performance",
            label: "Performance",
            symbol: "speedometer",
            tabs: [.cpu, .memory, .gpu, .disk, .network]
        ),
        TabNavEntry(
            id: "timeline",
            label: "Timeline",
            symbol: "clock.arrow.circlepath",
            tabs: [.timeline]
        ),
        TabNavEntry(
            id: "system",
            label: "System",
            symbol: "slider.horizontal.3",
            tabs: [.battery, .fans, .sound, .bluetooth]
        ),
    ]
}

struct TabStrip: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode

    var body: some View {
        if renderMode {
            strip
        } else {
            ScrollView(.horizontal, showsIndicators: false) { strip }
        }
    }

    private var strip: some View {
        HStack(spacing: 2) {
            ForEach(TabNav.entries) { entry in
                entryView(entry)
            }
        }
        .padding(3)
        .fixedSize(horizontal: true, vertical: false)
        .background(palette.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
    }

    @ViewBuilder
    private func entryView(_ entry: TabNavEntry) -> some View {
        if entry.tabs.count == 1, let tab = entry.tabs.first {
            Button {
                select(tab)
            } label: {
                navLabel(entry, active: model.selectedTab == tab ? tab : nil)
            }
            .buttonStyle(.plain)
            .help(tab.title)
        } else if renderMode {
            navLabel(entry, active: activeTab(in: entry))
                .help(helpText(for: entry))
                .allowsHitTesting(false)
        } else {
            Menu {
                ForEach(entry.tabs) { tab in
                    Button {
                        select(tab)
                    } label: {
                        Label(
                            tab.title,
                            systemImage: model.selectedTab == tab ? "checkmark" : tab.symbol
                        )
                    }
                }
            } label: {
                navLabel(entry, active: activeTab(in: entry))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(helpText(for: entry))
        }
    }

    private func activeTab(in entry: TabNavEntry) -> AppTab? {
        entry.tabs.first { $0 == model.selectedTab }
    }

    private func helpText(for entry: TabNavEntry) -> String {
        guard entry.isGroup else { return entry.label }
        return "\(entry.label): \(entry.tabs.map(\.title).joined(separator: ", "))"
    }

    private func select(_ tab: AppTab) {
        withAnimation(.snappy(duration: 0.22)) { model.open(tab) }
    }

    private func navLabel(_ entry: TabNavEntry, active: AppTab?) -> some View {
        let tint = palette.color(for: (active ?? entry.tabs.first ?? .overview).kind)
        return HStack(spacing: 5) {
            Image(systemName: active?.symbol ?? entry.symbol)
                .font(.system(size: 10.5, weight: .semibold))
            Text(active?.title ?? entry.label)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
            if entry.isGroup {
                Image(systemName: "chevron.down")
                    .font(.system(size: 7, weight: .bold))
                    .opacity(active == nil ? 0.5 : 0.8)
            }
        }
        .foregroundStyle(active == nil ? palette.ink2 : tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            active == nil ? .clear : tint.opacity(0.14),
            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
        )
        .contentShape(Rectangle())
    }
}


// MARK: - Window dragging

struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        DraggableView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DraggableView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }
    }
}
