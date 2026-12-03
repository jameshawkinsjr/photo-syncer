import AppKit
import PhotoSyncerCore

/// For checking the window without screen-recording permission: with
/// PHOTO_SYNCER_SNAPSHOT=<folder> set, the app draws its window into PNGs (each pane, each
/// Settings tab and the collapsed sidebar, in light and then dark, then the Sync pane again
/// after syncing everything) and quits. Use it together with PHOTO_SYNCER_HOME so it runs
/// against throwaway settings.
@MainActor
enum SnapshotMode {
    static func runIfRequested(_ model: AppModel) async {
        guard let folder = ProcessInfo.processInfo.environment["PHOTO_SYNCER_SNAPSHOT"], !folder.isEmpty else { return }
        let out = URL(fileURLWithPath: folder, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        for dark in [false, true] {
            NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            let suffix = dark ? "-dark" : ""
            // settings.png is Settings on General; the other tabs follow it.
            for pane in Pane.allCases {
                model.pane = pane
                try? await Task.sleep(nanoseconds: 800_000_000)
                capture(to: out.appendingPathComponent("\(pane.rawValue)\(suffix).png"))
            }
            for tab in SettingsPage.allCases where tab != .general {
                model.settingsTab = tab
                try? await Task.sleep(nanoseconds: 800_000_000)
                capture(to: out.appendingPathComponent("settings-\(tab.rawValue)\(suffix).png"))
            }
            model.settingsTab = .general
            model.pane = .sync
            // The sidebar collapsed, then put back as it was: it's the app's own remembered setting.
            let collapsed = UserDefaults.standard.bool(forKey: "sidebarCollapsed")
            UserDefaults.standard.set(true, forKey: "sidebarCollapsed")
            try? await Task.sleep(nanoseconds: 800_000_000)
            capture(to: out.appendingPathComponent("sync-collapsed\(suffix).png"))
            UserDefaults.standard.set(collapsed, forKey: "sidebarCollapsed")
        }
        NSApp.appearance = nil
        model.syncAll()
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        capture(to: out.appendingPathComponent("sync-running.png"))
        while model.isSyncing { try? await Task.sleep(nanoseconds: 300_000_000) }
        try? await Task.sleep(nanoseconds: 800_000_000)
        capture(to: out.appendingPathComponent("sync-done.png"))
        NSApp.terminate(nil)
    }

    static func capture(to url: URL) {
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.contentView != nil }),
              let view = window.contentView?.superview ?? window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
