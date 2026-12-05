#if os(macOS)
import SwiftUI
import AppKit

/// Open windows that called `inDock()`.
@MainActor private var dockWindows = 0

extension View {
    /// For a menu bar app (activation policy `.accessory`): shows the app in the Dock and the app switcher while this window
    /// is open, and hides it again when the last such window closes.
    public func inDock() -> some View {
        onAppear {
            dockWindows += 1
            NSApp.setActivationPolicy(.regular)
        }
        .onDisappear {
            dockWindows -= 1
            if dockWindows == 0 { NSApp.setActivationPolicy(.accessory) }
        }
    }
}
#endif
