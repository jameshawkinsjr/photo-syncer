#if canImport(AppKit)
import AppKit
import Combine

/// The Dock icon and menu bar icon switches. The Dock icon always shows while the window is open;
/// "Show Dock icon" decides whether it stays once the window is closed. The app shows or hides its
/// own menu bar icon from `showMenuBarIcon`, and shows its window whenever it is opened again.
@MainActor public final class AppPresence: ObservableObject {
    @Published public var showDockIcon: Bool { didSet { defaults.set(showDockIcon, forKey: "showDockIcon") } }
    @Published public var showMenuBarIcon: Bool { didSet { defaults.set(showMenuBarIcon, forKey: "showMenuBarIcon") } }
    private let defaults: UserDefaults

    /// `hasMenuBarIcon` is whether the app has one at all; Show menu bar icon starts on when it does.
    public init(defaults: UserDefaults = .standard, dockIconDefault: Bool = true, hasMenuBarIcon: Bool) {
        self.defaults = defaults
        showDockIcon = defaults.object(forKey: "showDockIcon") as? Bool ?? dockIconDefault
        showMenuBarIcon = defaults.object(forKey: "showMenuBarIcon") as? Bool ?? hasMenuBarIcon
    }

    public func windowOpened() {
        NSApp.setActivationPolicy(Self.policy(windowOpen: true, showDockIcon: showDockIcon))
    }

    public func windowClosed() {
        NSApp.setActivationPolicy(Self.policy(windowOpen: false, showDockIcon: showDockIcon))
    }

    public nonisolated static func policy(windowOpen: Bool, showDockIcon: Bool) -> NSApplication.ActivationPolicy {
        windowOpen || showDockIcon ? .regular : .accessory
    }
}
#endif
