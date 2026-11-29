import AppKit

/// Arrow-key scrolling for the SwiftUI `ScrollView` that backs the current
/// window. SwiftUI does not focus its scroll views for keyboard input on
/// macOS, so this small app-local monitor finds the visible vertical scroll
/// view and moves the clip view directly.
///
/// Text fields and editors keep their normal arrow-key behavior.
final class KeyboardScroller {
    static let shared = KeyboardScroller()

    private var monitor: Any?

    private init() {}

    func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event) ?? event
        }
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        // Leave menu shortcuts and modified keys alone.
        let modifiers = event.modifierFlags.intersection([.command, .option, .control])
        guard modifiers.isEmpty else { return event }
        guard let window = event.window ?? NSApp.keyWindow,
              window == NSApp.keyWindow,
              !isTextInput(window.firstResponder)
        else { return event }

        let key = event.keyCode
        guard [125, 126, 121, 116, 115, 119].contains(key) else { return event }
        guard let scrollView = targetScrollView(in: window) else { return event }

        let clip = scrollView.contentView
        let visible = max(1, clip.bounds.height)
        let documentHeight = scrollView.documentView?.bounds.height ?? visible
        let maxY = max(0, documentHeight - visible)
        let current = clip.bounds.origin.y
        let line: CGFloat = 52
        let forward: CGFloat = (scrollView.documentView?.isFlipped ?? true) ? 1 : -1

        let target: CGFloat
        switch key {
        case 125: target = current + line * forward            // down arrow
        case 126: target = current - line * forward            // up arrow
        case 121: target = current + visible * 0.86 * forward  // page down
        case 116: target = current - visible * 0.86 * forward  // page up
        case 119: target = forward > 0 ? maxY : 0              // end
        case 115: target = forward > 0 ? 0 : maxY              // home
        default: return event
        }

        let clamped = min(max(0, target), maxY)
        clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: clamped))
        scrollView.reflectScrolledClipView(clip)
        return nil
    }

    private func isTextInput(_ responder: NSResponder?) -> Bool {
        if responder is NSTextView || responder is NSTextField { return true }
        if let view = responder as? NSView, view is NSTextField { return true }
        return false
    }

    private func targetScrollView(in window: NSWindow) -> NSScrollView? {
        guard let content = window.contentView else { return nil }
        var candidates: [NSScrollView] = []
        collect(content, into: &candidates)
        let viable = candidates.filter { qualifies($0, in: window) }
        guard !viable.isEmpty else { return nil }

        // Prefer the scroll view under the pointer. This makes nested panels
        // and the settings sheet feel natural without changing focus.
        let mouse = window.mouseLocationOutsideOfEventStream
        if let hit = content.hitTest(mouse) {
            var view: NSView? = hit
            while let current = view {
                if let scroll = current as? NSScrollView,
                   viable.contains(where: { $0 === scroll }) {
                    return scroll
                }
                view = current.superview
            }
        }

        // Fall back to the largest visible vertical scroll view: the main
        // page, or the sheet's content.
        return viable.max { area($0) < area($1) }
    }

    private func collect(_ view: NSView, into result: inout [NSScrollView]) {
        if let scroll = view as? NSScrollView { result.append(scroll) }
        for child in view.subviews { collect(child, into: &result) }
    }

    private func qualifies(_ scroll: NSScrollView, in window: NSWindow) -> Bool {
        guard !scroll.isHidden, scroll.alphaValue > 0.05 else { return false }
        guard let document = scroll.documentView else { return false }
        guard document.bounds.height > scroll.contentView.bounds.height + 12 else { return false }
        let frame = scroll.convert(scroll.bounds, to: nil)
        return frame.intersects(window.contentView?.bounds ?? window.contentLayoutRect)
    }

    private func area(_ scroll: NSScrollView) -> CGFloat {
        let frame = scroll.convert(scroll.bounds, to: nil)
        let bounds = scroll.window?.contentView?.bounds ?? scroll.window?.contentLayoutRect ?? frame
        let visible = frame.intersection(bounds)
        return max(0, visible.width) * max(0, visible.height)
    }
}
