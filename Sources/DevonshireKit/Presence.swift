#if canImport(AppKit)
import AppKit
import Combine

/// The Dock icon and menu bar icon switches. The Dock icon always shows while the window is open;
/// "Show Dock icon" decides whether it stays once the window is closed. The app shows or hides its
/// own menu bar icon from `showMenuBarIcon`, and shows its window whenever it is opened again.
@MainActor public final class AppPresence: ObservableObject {
    public var showDockIcon: Bool {
        get { dockIcon }
        set { if newValue != dockIcon { dockIcon = newValue; defaults.set(newValue, forKey: "showDockIcon") } }
    }
    public var showMenuBarIcon: Bool {
        get { menuBarIcon }
        set { if newValue != menuBarIcon { menuBarIcon = newValue; defaults.set(newValue, forKey: "showMenuBarIcon") } }
    }
    // Behind the guards above: @Published announces every assignment, equal or not, and a binding that
    // writes back what it read (`MenuBarExtra(isInserted:)`) then loops.
    @Published private var dockIcon: Bool
    @Published private var menuBarIcon: Bool
    private let defaults: UserDefaults

    /// `hasMenuBarIcon` is whether the app has one at all; Show menu bar icon starts on when it does.
    public init(defaults: UserDefaults = .standard, dockIconDefault: Bool = true, hasMenuBarIcon: Bool) {
        self.defaults = defaults
        dockIcon = defaults.object(forKey: "showDockIcon") as? Bool ?? dockIconDefault
        menuBarIcon = defaults.object(forKey: "showMenuBarIcon") as? Bool ?? hasMenuBarIcon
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
