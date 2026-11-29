import SwiftUI

struct AskLoadholdView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode
    @StateObject private var ask: AskModel
    @FocusState private var focused: Bool

    init(previewAnswer: String? = nil) {
        _ask = StateObject(wrappedValue: AskModel(preview: previewAnswer))
    }

    private let suggestions = [
        "Why is my Mac slow right now?",
        "What changed in the last hour?",
        "What is using the most memory?",
        "Is it safe to quit Docker?"
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.24)
                .ignoresSafeArea()
                .onTapGesture { model.askOpen = false }

            VStack(spacing: 0) {
                header
                Divider().opacity(0.5)
                Group {
                    if renderMode {
                        VStack(alignment: .leading, spacing: 14) { content }
                    } else {
                        ScrollView { VStack(alignment: .leading, spacing: 14) { content } }
                    }
                }
                .frame(height: 330, alignment: .top)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .clipped()

                Divider().opacity(0.5)
                inputBar
                footer
            }
            .frame(width: 640)
            .background(palette.raised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(palette.line, lineWidth: 0.8))
            .shadow(color: .black.opacity(0.3), radius: 30, y: 12)
            .offset(y: -40)
        }
        .onAppear {
            focused = true
            if let prompt = model.askPrompt, !renderMode {
                model.askPrompt = nil
                ask.ask(prompt, snapshot: model.snapshot, history: model.history, events: model.events, health: model.health)
            }
        }
        .onExitCommand { model.askOpen = false }
    }

    @ViewBuilder private var content: some View {
        if let answer = ask.answer {
            answerBlock(answer)
        } else if ask.isThinking {
            thinkingBlock
        } else {
            introBlock
        }

        if let error = ask.error {
            Text(error).font(.system(size: 9)).foregroundStyle(palette.disk)
        }

        evidence
    }

    private var header: some View {
        HStack(spacing: 9) {
            Image(systemName: "location.north.circle.fill")
                .font(.system(size: 19))
                .foregroundStyle(palette.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text("Ask Loadhold").font(.system(size: 13, weight: .semibold))
                Text("Answers from this Mac's own telemetry")
                    .font(.system(size: 8.5)).foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 4) {
                Circle().fill(ask.onDeviceAvailable ? palette.battery : palette.disk).frame(width: 5, height: 5)
                Text(ask.onDeviceAvailable ? "On-device" : "Local rules")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(palette.card, in: Capsule())

            Button { model.askOpen = false } label: {
                Image(systemName: "xmark").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var introBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ask about what is running. Loadhold sends nothing to a server.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            FlowLayout(spacing: 6) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        ask.ask(suggestion, snapshot: model.snapshot, history: model.history, events: model.events, health: model.health)
                    } label: {
                        Text(suggestion)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(palette.ink2)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(palette.card, in: Capsule())
                            .overlay(Capsule().strokeBorder(palette.line, lineWidth: 0.6))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func answerBlock(_ answer: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles").font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.accent)
                Text(ask.usedFallback ? "Local answer" : "Loadhold, on this Mac")
                    .font(.system(size: 8.5, weight: .semibold)).foregroundStyle(.secondary)
                Spacer()
                Button {
                    ask.reset()
                    focused = true
                } label: {
                    Text("Ask another").font(.system(size: 8.5, weight: .medium)).foregroundStyle(palette.accent)
                }
                .buttonStyle(.plain)
            }
            Text(answer)
                .font(.system(size: 12.5))
                .lineSpacing(3)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Text(ask.question)
                .font(.system(size: 9)).foregroundStyle(.tertiary).lineLimit(2)
        }
        .padding(11)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var thinkingBlock: some View {
        HStack(spacing: 9) {
            ProgressView().controlSize(.small)
            VStack(alignment: .leading, spacing: 1) {
                Text("Reading local telemetry…").font(.system(size: 11, weight: .medium))
                Text("CPU, memory, ports, agents and the last hour of history.")
                    .font(.system(size: 8.5)).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 11))
    }

    private var evidence: some View {
        let top = model.snapshot.apps.max(by: { $0.cpu < $1.cpu })
        return VStack(alignment: .leading, spacing: 6) {
            Text("EVIDENCE USED").font(.system(size: 7.5, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary)
            FlowLayout(spacing: 5) {
                chip("CPU \(Fmt.percent(model.snapshot.cpu.total))", "cpu", palette.cpu)
                chip("Memory \(Fmt.memCompact(model.snapshot.memory.used))", "memorychip", palette.memory)
                if let top { chip("Top \(top.name)", "chart.bar", palette.gpu) }
                chip("\(model.snapshot.ports.count) ports", "network", palette.projects)
                chip("\(model.snapshot.agents.count) agents", "sparkles", palette.agents)
                chip("\(model.events.count) events", "clock", palette.memory)
            }
        }
    }

    private func chip(_ text: String, _ symbol: String, _ tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 8)).foregroundStyle(tint)
            Text(text).font(.system(size: 8.5, weight: .medium)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(palette.card.opacity(0.6), in: Capsule())
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 10)).foregroundStyle(.tertiary)
            if renderMode {
                Text("Ask about CPU, memory, ports, agents or what changed")
                    .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                Spacer()
            } else {
                TextField("Ask about CPU, memory, ports, agents or what changed", text: $ask.question)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5))
                    .focused($focused)
                    .onSubmit {
                        ask.ask(snapshot: model.snapshot, history: model.history, events: model.events, health: model.health)
                    }
            }
            Button {
                ask.ask(snapshot: model.snapshot, history: model.history, events: model.events, health: model.health)
            } label: {
                Image(systemName: ask.isThinking ? "hourglass" : "arrow.up")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(palette.accent, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(ask.isThinking)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var footer: some View {
        HStack(spacing: 5) {
            Image(systemName: "lock.shield")
            Text(ask.onDeviceAvailable ? "Apple Intelligence runs on this Mac. No network, no account, no analytics." : "On-device model unavailable; answers use local rules over the same data.")
            Spacer()
            Text("⌘J").font(.system(size: 8, weight: .medium)).foregroundStyle(.tertiary)
        }
        .font(.system(size: 8))
        .foregroundStyle(.tertiary)
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }
}

/// Wrapping HStack used for suggestion and evidence chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 600
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
