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
    private var windowObservers: [AnyCancellable] = []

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

    /// Follows the main window so the app doesn't have to: the window's becoming key opens it, its closing closes it.
    /// `isMainWindow` says which window that is (SwiftUI's identifier for a `Window`, or one the app set). Call it once.
    public func trackMainWindow(where isMainWindow: @escaping (NSWindow) -> Bool) {
        let center = NotificationCenter.default
        windowObservers = [
            center.publisher(for: NSWindow.didBecomeKeyNotification)
                .compactMap { $0.object as? NSWindow }
                .filter(isMainWindow)
                .sink { [weak self] _ in self?.windowOpened() },
            center.publisher(for: NSWindow.willCloseNotification)
                .compactMap { $0.object as? NSWindow }
                .filter(isMainWindow)
                .sink { [weak self] _ in self?.windowClosed() },
        ]
    }

    /// For `applicationShouldHandleReopen`: brings the main window back when the app is opened with none showing.
    /// SwiftUI doesn't reopen a closed `Window` by itself. Returns whether it found the window.
    @discardableResult public func reopenMainWindow(where isMainWindow: (NSWindow) -> Bool) -> Bool {
        guard let window = NSApp.windows.first(where: isMainWindow) else { return false }
        window.makeKeyAndOrderFront(nil)
        return true
    }

    public nonisolated static func policy(windowOpen: Bool, showDockIcon: Bool) -> NSApplication.ActivationPolicy {
        windowOpen || showDockIcon ? .regular : .accessory
    }
}
#endif
