import SwiftUI
import AppKit
import CoreText

enum FontLoader {
    static func register() {
        let candidates = [
            Bundle.main.url(forResource: "GeistPixel-Square", withExtension: "ttf"),
            URL(fileURLWithPath: "Resources/GeistPixel-Square.ttf"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Resources/GeistPixel-Square.ttf"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Loadhold/Resources/GeistPixel-Square.ttf")
        ].compactMap { $0 }

        for url in candidates where FileManager.default.fileExists(atPath: url.path) {
            var error: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                return
            }
            if let error { _ = error.takeRetainedValue() }
        }
    }
}

struct LoadholdApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup(id: "main") {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 1120, minHeight: 720)
                .task { model.start() }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1280, height: 840)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Ask Loadhold…") {
                    model.paletteOpen = false
                    model.shortcutsOpen = false
                    model.askOpen = true
                }
                .keyboardShortcut("j", modifiers: .command)
                Button("Command Palette…") {
                    model.shortcutsOpen = false
                    model.paletteOpen.toggle()
                }
                .keyboardShortcut("k", modifiers: .command)
                Button("Refresh Now") { model.refreshNow() }
                    .keyboardShortcut("r", modifiers: .command)
                Divider()
                Button("Settings…") { model.settingsOpen = true }
                    .keyboardShortcut(",", modifiers: .command)
                Button("License…") { model.licenseOpen = true }
                Button("Keyboard Shortcuts…") {
                    model.paletteOpen = false
                    model.askOpen = false
                    model.shortcutsOpen = true
                }
                .keyboardShortcut("/", modifiers: .command)
                Divider()
                Button("Hold / Resume Top Session") { model.toggleHold() }
                Button("Share Session Receipt") { model.shareTopReceipt() }
                    .keyboardShortcut("r", modifiers: [.command, .shift])
                Divider()
                ForEach(Array(AppTab.allCases.enumerated()), id: \.element.id) { index, tab in
                    if index < 9 {
                        Button(tab.title) { model.open(tab) }
                            .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
                    }
                }
                Divider()
                Button("Jump to Agents") { model.open(.agents) }
                    .keyboardShortcut("j", modifiers: [.command, .shift])
                Button("Jump to Developer") { model.open(.developer) }
                    .keyboardShortcut("d", modifiers: [.command, .shift])
                Button("Jump to Tokens") { model.open(.tokens) }
                    .keyboardShortcut("t", modifiers: [.command, .shift])
                Button("Copy Snapshot as JSON") { model.copySnapshotJSON() }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
            }
        }

        MenuBarExtra {
            MenuBarPanel()
                .environmentObject(model)
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}
