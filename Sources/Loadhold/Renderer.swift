import SwiftUI
import AppKit

@MainActor
enum Renderer {
    static func runLive(_ snapshot: MetricSnapshot) {
        FontLoader.register()
        let output = URL(fileURLWithPath: "renders")
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let model = AppModel()
        model.demoMode = true
        model.isSampling = true
        model.snapshot = snapshot
        model.history = MetricSnapshot.demoHistory
        model.selectedTab = .overview
        model.themeID = "vitals"
        let palette = Palette.make(id: "vitals", dark: false)
        let view = RootView()
            .environmentObject(model)
            .environment(\.palette, palette)
            .environment(\.colorScheme, .light)
            .environment(\.renderMode, true)
            .frame(width: 1280, height: 840)
        write(view, to: output.appendingPathComponent("live-overview.png"))
        print("Rendered live overview with \(snapshot.apps.count) app groups")
    }

    static func run() {
        FontLoader.register()
        let output = URL(fileURLWithPath: "renders")
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        render("overview-light", tab: .overview, theme: "vitals", scheme: .light, output: output)
        render("overview-dark", tab: .overview, theme: "vitals", scheme: .dark, output: output)
        render("cpu", tab: .cpu, theme: "vitals", scheme: .light, output: output)
        render("memory", tab: .memory, theme: "vitals", scheme: .light, output: output)
        render("disk", tab: .disk, theme: "vitals", scheme: .light, output: output)
        render("network", tab: .network, theme: "vitals", scheme: .light, output: output)
        render("fans", tab: .fans, theme: "vitals", scheme: .light, output: output)
        render("gpu", tab: .gpu, theme: "vitals", scheme: .light, output: output)
        render("timeline", tab: .timeline, theme: "vitals", scheme: .light, output: output)
        render("battery", tab: .battery, theme: "vitals", scheme: .light, output: output)
        render("sound", tab: .sound, theme: "vitals", scheme: .light, output: output)
        render("bluetooth", tab: .bluetooth, theme: "vitals", scheme: .light, output: output)
        render("developer", tab: .developer, theme: "vitals", scheme: .light, output: output)
        render("agents", tab: .agents, theme: "vitals", scheme: .light, output: output)
        render("tokens", tab: .tokens, theme: "vitals", scheme: .light, output: output)
        render("terminal", tab: .overview, theme: "terminal", scheme: .dark, output: output)
        render("midnight", tab: .memory, theme: "midnight", scheme: .dark, output: output)
        render("paper", tab: .overview, theme: "paper", scheme: .light, output: output)
        renderPalette(output: output)
        renderSettings(output: output)
        renderIcon(output: output)
        renderMenuBar(output: output)
        renderCommandPalette(output: output)
        renderAsk(output: output)
        renderShortcuts(output: output)
        renderReceipt(output: output)
        renderStopPreview(output: output)
        print("Rendered to \(output.path)")
    }

    private static func makeModel(tab: AppTab, theme: String) -> AppModel {
        let model = AppModel()
        model.demoMode = true
        model.isSampling = true
        model.didLoad = true
        model.snapshot = .demo
        model.history = MetricSnapshot.demoHistory
        model.events = LoadholdEvent.demo
        model.health = HealthEngine.evaluate(.demo, history: model.history)
        model.cacheAlertsAvoided = 3
        model.reclaimRecords = [ReclaimRecord(date: Date(), bytes: UInt64(14.2 * 1_073_741_824), processes: 12)]
        model.selectedTab = tab
        model.themeID = theme
        if tab == .developer {
            model.brewPackages = [
                BrewPackage(name: "node", version: "24.1.0"),
                BrewPackage(name: "python@3.13", version: "3.13.2"),
                BrewPackage(name: "ffmpeg", version: "7.1.1"),
                BrewPackage(name: "git", version: "2.49.0"),
                BrewPackage(name: "ripgrep", version: "14.1.1")
            ]
            model.dockerContainers = [
                DockerContainer(id: "1", name: "storefront-db", image: "postgres:17", status: "Up 3 days", ports: "5432"),
                DockerContainer(id: "2", name: "redis", image: "redis:7", status: "Up 3 days", ports: "6379")
            ]
        }
        if tab == .bluetooth {
            model.bluetoothDevices = [
                BluetoothDevice(name: "AirPods Pro", battery: "42%", connected: true, kind: "Headphones"),
                BluetoothDevice(name: "Magic Keyboard", battery: "91%", connected: true, kind: "Keyboard"),
                BluetoothDevice(name: "Beats Fit Pro", battery: nil, connected: false, kind: "Headphones")
            ]
        }
        return model
    }

    private static func render(_ name: String, tab: AppTab, theme: String, scheme: ColorScheme, output: URL) {
        let model = makeModel(tab: tab, theme: theme)
        let palette = Palette.make(id: theme, dark: scheme == .dark)
        let view = RootView()
            .environmentObject(model)
            .environment(\.palette, palette)
            .environment(\.colorScheme, scheme)
            .environment(\.renderMode, true)
            .frame(width: 1280, height: 840)
        write(view, to: output.appendingPathComponent("\(name).png"))
    }

    private static func renderSettings(output: URL) {
        let model = makeModel(tab: .overview, theme: "vitals")
        let view = SettingsView()
            .environmentObject(model)
            .environment(\.palette, Palette.make(id: "vitals", dark: false))
            .environment(\.renderMode, true)
            .frame(width: 560, height: 1600)
        write(view, to: output.appendingPathComponent("settings.png"))
    }

    private static func renderPalette(output: URL) {
        let model = makeModel(tab: .overview, theme: "vitals")
        let view = HStack(spacing: 16) {
            ForEach(Palette.themes, id: \.id) { theme in
                let palette = Palette.make(id: theme.id, dark: true)
                VStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(theme.name).font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.ink)
                        HStack(spacing: 3) {
                            ForEach([palette.cpu, palette.memory, palette.gpu, palette.disk, palette.network], id: \.self) { color in
                                RoundedRectangle(cornerRadius: 2).fill(color).frame(height: 26)
                            }
                        }
                        Text("30%").font(.vitalsNumber(22, palette: palette)).foregroundStyle(palette.ink).monospacedDigit()
                    }
                    .padding(10)
                    .frame(width: 140, height: 104, alignment: .topLeading)
                    .background(palette.bg, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(palette.line))
                    Text(theme.name).font(.system(size: 9)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .background(Color(hex: 0xFFFFFF))
        .environmentObject(model)
        write(view, to: output.appendingPathComponent("themes.png"))
    }

    private static func renderMenuBar(output: URL) {
        let model = makeModel(tab: .overview, theme: "vitals")
        let view = MenuBarPanel()
            .environmentObject(model)
            .environment(\.palette, Palette.make(id: "vitals", dark: false))
            .environment(\.renderMode, true)
            .frame(width: 300, height: 540, alignment: .top)
        write(view, to: output.appendingPathComponent("menu-bar.png"))
    }

    private static func renderStopPreview(output: URL) {
        let model = makeModel(tab: .agents, theme: "vitals")
        guard let agent = model.snapshot.agentHealth.first else { return }
        let view = StopPreviewView(target: .agent(agent))
            .environmentObject(model)
            .environment(\.palette, Palette.make(id: "vitals", dark: false))
            .environment(\.renderMode, true)
            .frame(width: 600, height: 500)
        write(view, to: output.appendingPathComponent("stop-preview.png"))
    }

    private static func renderAsk(output: URL) {
        let model = makeModel(tab: .overview, theme: "vitals")
        let answer = "Figma is the busiest app at 35.0% CPU across 14 processes, holding 912 MB. Google Chrome follows at 18.2% CPU and 19 GB. Memory is at 76% with normal pressure, so nothing needs to be quit."
        let view = AskLoadholdView(previewAnswer: answer)
            .environmentObject(model)
            .environment(\.palette, Palette.make(id: "vitals", dark: false))
            .environment(\.renderMode, true)
            .frame(width: 720, height: 600)
        write(view, to: output.appendingPathComponent("ask-loadhold.png"))
    }

    private static func renderReceipt(output: URL) {
        let view = SessionReceiptView(receipt: .demo)
            .frame(width: 1080, height: 1350)
        write(view, to: output.appendingPathComponent("receipt.png"), scale: 1)
    }

    private static func renderShortcuts(output: URL) {
        let model = makeModel(tab: .overview, theme: "paper")
        let view = ShortcutsView()
            .environmentObject(model)
            .environment(\.palette, Palette.make(id: "paper", dark: false))
            .environment(\.renderMode, true)
            .frame(width: 700, height: 690)
        write(view, to: output.appendingPathComponent("shortcuts.png"), opaque: false)
    }

    private static func renderCommandPalette(output: URL) {
        let model = makeModel(tab: .overview, theme: "vitals")
        model.paletteOpen = true
        let palette = Palette.make(id: "vitals", dark: false)
        let view = RootView()
            .environmentObject(model)
            .environment(\.palette, palette)
            .environment(\.colorScheme, .light)
            .environment(\.renderMode, true)
            .frame(width: 1280, height: 840)
        write(view, to: output.appendingPathComponent("command-palette.png"))
    }

    private static func renderIcon(output: URL) {
        let view = AppIconView().frame(width: 1024, height: 1024)
        write(view, to: output.appendingPathComponent("icon-1024.png"), scale: 1)
    }

    private static func write<V: View>(_ view: V, to url: URL, scale: CGFloat = 2, opaque: Bool = true) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        renderer.isOpaque = opaque
        if #available(macOS 26.0, *) { renderer.allowedDynamicRange = .standard }

        var image: CGImage?
        renderer.render(rasterizationScale: scale) { size, draw in
            let width = Int(size.width * scale)
            let height = Int(size.height * scale)
            guard width > 0, height > 0,
                  let context = CGContext(
                    data: nil,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else { return }
            context.scaleBy(x: scale, y: scale)
            draw(context)
            image = context.makeImage()
        }

        guard let image else {
            print("Failed to render \(url.lastPathComponent)")
            return
        }
        let rep = NSBitmapImageRep(cgImage: image)
        rep.size = NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        guard let png = rep.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: url)
    }}

struct AppIconView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 232, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(hex: 0x0E2A4A), Color(hex: 0x0B5FA5), Color(hex: 0x0A84FF)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))

            RoundedRectangle(cornerRadius: 232, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 8
                )

            // Loadhold ring with a health arc.
            Circle()
                .stroke(.white.opacity(0.13), lineWidth: 22)
                .frame(width: 600, height: 600)
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(Color(hex: 0x35E07F), style: StrokeStyle(lineWidth: 22, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 600, height: 600)
            Circle()
                .trim(from: 0.74, to: 0.9)
                .stroke(Color(hex: 0xFFC24A), style: StrokeStyle(lineWidth: 22, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 600, height: 600)
            Circle()
                .trim(from: 0.92, to: 0.99)
                .stroke(Color(hex: 0xFF6A5E), style: StrokeStyle(lineWidth: 22, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 600, height: 600)

            // Tick marks.
            ForEach(0..<24, id: \.self) { index in
                Rectangle()
                    .fill(.white.opacity(index % 6 == 0 ? 0.55 : 0.22))
                    .frame(width: index % 6 == 0 ? 7 : 4, height: index % 6 == 0 ? 26 : 16)
                    .offset(y: -330)
                    .rotationEffect(.degrees(Double(index) * 15))
            }

            // Compass needle.
            Path { path in
                path.move(to: CGPoint(x: 512, y: 512))
                path.addLine(to: CGPoint(x: 760, y: 300))
                path.addLine(to: CGPoint(x: 588, y: 588))
                path.closeSubpath()
            }
            .fill(.white)
            .shadow(color: Color(hex: 0x001B33).opacity(0.35), radius: 16, y: 10)
            Path { path in
                path.move(to: CGPoint(x: 512, y: 512))
                path.addLine(to: CGPoint(x: 264, y: 724))
                path.addLine(to: CGPoint(x: 436, y: 436))
                path.closeSubpath()
            }
            .fill(.white.opacity(0.28))

            Circle()
                .fill(.white)
                .frame(width: 62, height: 62)
            Circle()
                .fill(Color(hex: 0x0A84FF))
                .frame(width: 26, height: 26)
        }
    }
}
