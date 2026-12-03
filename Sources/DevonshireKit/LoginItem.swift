#if canImport(AppKit)
import ServiceManagement

/// The app's own login item. Bind "Launch at login" through state the view owns, and update that state
/// only after `setEnabled` returns, so a change that throws leaves the switch where it was.
public enum LoginItem {
    @MainActor public static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    @MainActor public static func setEnabled(_ enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }
}
#endif
