import SwiftUI

/// Small custom controls. They render identically offscreen and onscreen, and
/// keep the app's visual language instead of inheriting AppKit chrome.
struct LoadholdToggle: View {
    var isOn: Bool
    var action: () -> Void
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? palette.accent : palette.cardHi)
                    .frame(width: 38, height: 22)
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.15), radius: 1, y: 0.5)
                    .frame(width: 18, height: 18)
                    .padding(2)
            }
        }
        .buttonStyle(.plain)
    }
}

struct LoadholdSegmented<Option: Hashable>: View {
    var options: [(Option, String)]
    @Binding var selection: Option
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { option in
                let selected = selection == option.0
                Button {
                    withAnimation(.snappy(duration: 0.18)) { selection = option.0 }
                } label: {
                    Text(option.1)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(selected ? palette.ink : palette.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(selected ? palette.raised : .clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(selected ? palette.line : .clear, lineWidth: 0.6)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(palette.cardHi.opacity(0.7), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

struct StepPicker: View {
    var values: [Double]
    @Binding var selection: Double
    var suffix: String = "s"
    var prefix: String = ""
    var decimals: Int = 0
    var width: CGFloat = 34
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 1) {
            ForEach(values, id: \.self) { value in
                let selected = selection == value
                Button {
                    selection = value
                } label: {
                    Text("\(prefix)\(String(format: "%.\(decimals)f", value))\(suffix)")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(selected ? palette.ink : palette.ink2)
                        .frame(width: width, height: 22)
                        .background(selected ? palette.raised : .clear, in: RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(palette.cardHi.opacity(0.7), in: RoundedRectangle(cornerRadius: 7))
    }
}

/// A text field that also renders cleanly in the offscreen screenshot
/// renderer, where SwiftUI's native TextField cannot create a field editor.
struct LoadholdTextField: View {
    @Binding var text: String
    var placeholder: String
    var width: CGFloat = 220
    var monospaced = false
    @Environment(\.palette) private var palette
    @Environment(\.renderMode) private var renderMode

    var body: some View {
        Group {
            if renderMode {
                Text(text.isEmpty ? placeholder : text)
                    .font(.system(size: 10, weight: text.isEmpty ? .regular : .medium, design: monospaced ? .monospaced : .default))
                    .foregroundStyle(text.isEmpty ? palette.ink3 : palette.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(palette.cardHi.opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.line, lineWidth: 0.6))
            } else {
                TextField(placeholder, text: $text)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 10, weight: .regular, design: monospaced ? .monospaced : .default))
            }
        }
        .frame(width: width)
    }
}

struct LoadholdSlider: View {
    @Binding var value: Double
    var tint: Color
    @Environment(\.palette) private var palette

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(palette.cardHi).frame(height: 5)
                Capsule().fill(tint).frame(width: max(6, width * value), height: 5)
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
                    .overlay(Circle().strokeBorder(tint.opacity(0.4), lineWidth: 0.8))
                    .frame(width: 13, height: 13)
                    .offset(x: max(0, min(width - 13, width * value - 6.5)))
            }
            .frame(height: 20)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        value = min(1, max(0, gesture.location.x / max(1, width)))
                    }
            )
        }
        .frame(height: 20)
    }
}

struct StaticSlider: View {
    var value: Double
    var tint: Color
    @Environment(\.palette) private var palette

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(palette.cardHi).frame(height: 4)
                Capsule().fill(tint.opacity(0.7)).frame(width: max(4, width * value), height: 4)
                Circle().fill(.white).overlay(Circle().strokeBorder(tint.opacity(0.35), lineWidth: 0.7))
                    .frame(width: 10, height: 10)
                    .offset(x: max(0, min(width - 10, width * value - 5)))
            }
            .frame(height: 14)
        }
        .frame(height: 14)
    }
}

struct PillButton: View {
    var title: String
    var tint: Color
    var action: () -> Void
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(tint.opacity(0.12), in: Capsule())
                .overlay(Capsule().strokeBorder(tint.opacity(0.18), lineWidth: 0.6))
        }
        .buttonStyle(.plain)
    }
}
