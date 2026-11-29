import SwiftUI

private struct RenderModeKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var renderMode: Bool {
        get { self[RenderModeKey.self] }
        set { self[RenderModeKey.self] = newValue }
    }
}
