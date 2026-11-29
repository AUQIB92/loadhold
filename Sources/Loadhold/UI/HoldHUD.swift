import SwiftUI
import AppKit

struct HoldNotice: Equatable {
    var agent: String
    var project: String?
    var memory: UInt64
    var risk: Int
    var held: Bool
    var empty = false
}

struct HoldHUDView: View {
    var notice: HoldNotice

    private let paper = Color(hex: 0xF2EDE2)
    private let ink = Color(hex: 0x12110E)
    private let muted = Color(hex: 0x5A5449)
    private let signal = Color(hex: 0xC2410C)
    private let green = Color(hex: 0x2E6B4F)
    private let line = Color.black.opacity(0.16)

    private var tint: Color {
        if notice.empty { return muted }
        return notice.held ? signal : green
    }

    var body: some View {
        HStack(alignment: .center, spacing: 13) {
            Image(systemName: notice.empty ? "questionmark" : notice.held ? "pause.fill" : "play.fill")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(notice.empty ? "LOADHOLD" : notice.held ? "HELD" : "RESUMED")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(tint)
                    Spacer(minLength: 0)
                    Text(GlobalHotKey.display)
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundStyle(muted.opacity(0.8))
                }

                Text(notice.empty ? "No active agent" : notice.agent)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ink)
                    .lineLimit(1)

                if notice.empty {
                    Text("Start Claude, Codex or OpenCode")
                        .font(.system(size: 10))
                        .foregroundStyle(muted)
                } else {
                    HStack(spacing: 5) {
                        Text(String(format: "%.1f GB", Double(notice.memory) / 1_073_741_824))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(ink)
                        Text("· risk \(notice.risk)/100")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(muted)
                        if let project = notice.project {
                            Text("· \(project)")
                                .font(.system(size: 10))
                                .foregroundStyle(muted)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
        .padding(13)
        .frame(width: 372, height: 112, alignment: .leading)
        .background(paper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(line, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
    }
}

@MainActor
final class HoldHUDController {
    static let shared = HoldHUDController()

    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 396, height: 136),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        return panel
    }

    func show(_ notice: HoldNotice) {
        let panel = self.panel ?? makePanel()
        self.panel = panel

        let host = NSHostingView(rootView: HoldHUDView(notice: notice).padding(8))
        host.frame = NSRect(x: 0, y: 0, width: 396, height: 136)
        panel.contentView = host

        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let visible = screen.visibleFrame
            panel.setFrame(
                NSRect(
                    x: visible.maxX - 396 - 24,
                    y: visible.maxY - 136 - 24,
                    width: 396,
                    height: 136
                ),
                display: true
            )
        }

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            panel.animator().alphaValue = 1
        }

        hideWork?.cancel()
        let work = DispatchWorkItem { [weak panel] in
            guard let panel else { return }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.25
                panel.animator().alphaValue = 0
            } completionHandler: {
                panel.orderOut(nil)
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.2, execute: work)
    }
}
