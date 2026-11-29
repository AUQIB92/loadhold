import AppKit
import Carbon

/// A system-wide hot key. Carbon's RegisterEventHotKey does not need
/// Accessibility/Input Monitoring permission, which keeps the guard usable
/// from anywhere without a permission prompt.
final class GlobalHotKey {
    static let display = "⌃⌥⌘H"

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let callback: () -> Void
    private let hotKeyID = EventHotKeyID(signature: OSType(0x42454152), id: 1) // 'BEAR'

    init(
        keyCode: UInt32 = UInt32(kVK_ANSI_H),
        modifiers: UInt32 = UInt32(controlKey | optionKey | cmdKey),
        callback: @escaping () -> Void
    ) {
        self.callback = callback

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async { hotKey.callback() }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )
        RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let handlerRef { RemoveEventHandler(handlerRef) }
    }
}
