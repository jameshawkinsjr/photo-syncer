import DevonshireKit
import PhotoSyncerCore
import SwiftUI

@main
struct PhotoSyncerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var model = AppModel()
    /// The Dock and menu bar icon switches in Settings › General.
    @StateObject private var presence = AppDelegate.presence

    var body: some Scene {
        Window("Photo Syncer", id: "main") {
            ContentView()
                .environmentObject(model)
                .environmentObject(presence)
                .onAppear { presence.windowOpened() }
                .frame(minWidth: 820, minHeight: 520)
        }
        // The kit's sidebar runs to the top of the window, under the traffic lights.
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .defaultSize(width: 1040, height: 700)
        .commands {
            CommandGroup(replacing: .appSettings) { SettingsMenuItem(model: model) }
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Sync") {
                Button("Sync All") { model.syncAll() }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                    .disabled(model.isSyncing || model.config.mappings.isEmpty)
                Button("Stop") { model.cancel() }
                    .keyboardShortcut(".", modifiers: .command)
                    .disabled(!model.isSyncing)
                Divider()
                Button("Show Log Files") { model.openLogFolder() }
            }
        }
        MenuBarExtra("Photo Syncer", systemImage: "photo.stack", isInserted: $presence.showMenuBarIcon) {
            MenuBarMenu().environmentObject(model)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static let presence = AppPresence(hasMenuBarIcon: true)

    /// SwiftUI gives the window its scene's id. Its title changes with the page.
    static func isMainWindow(_ window: NSWindow) -> Bool { window.identifier?.rawValue == "main" }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.presence.trackMainWindow(where: Self.isMainWindow)
    }

    /// SwiftUI doesn't reopen a closed window when the app is opened again (from the Dock, say).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { Self.presence.reopenMainWindow(where: Self.isMainWindow) }
        return true
    }

    /// Keeps running with the window closed, so auto-sync carries on, unless that would leave no Dock or
    /// menu bar icon to come back through (or quit from).
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !Self.presence.showMenuBarIcon && !Self.presence.showDockIcon
    }
}

/// The menu bar icon's menu: open the window, sync, see when auto-sync runs next, quit.
private struct MenuBarMenu: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Open Photo Syncer") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Divider()
        if model.isSyncing {
            Text("Syncing…")
            Button("Stop") { model.cancel() }
        } else {
            if let next = model.nextAutoSync {
                Text(next <= Date() ? "Auto-sync due now" : "Next auto-sync \(next.relative)")
            }
            Button("Sync All") { model.syncAll() }
                .disabled(model.config.mappings.filter(\.enabled).isEmpty)
        }
        Divider()
        Button("Quit Photo Syncer") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}

/// "Photo Syncer > Settings…" (⌘,): brings the window forward on Settings › General.
private struct SettingsMenuItem: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(KitCopyText.labelSettingsMenu) {
            model.showSettings()
            openWindow(id: "main")
        }
        .keyboardShortcut(",", modifiers: .command)
    }
}

/// The sidebar's rows; `settings` is the sidebar's pinned Settings row, not a list item.
enum Pane: String, Hashable, CaseIterable {
    case sync, accounts, log, settings

    static let listed: [Pane] = [.sync, .accounts, .log]

    var title: String {
        switch self {
        case .sync: return "Sync"
        case .accounts: return "Accounts"
        case .log: return "Log"
        case .settings: return KitCopyText.labelSettings
        }
    }

    var glyph: Glyph {
        switch self {
        case .sync: return .refreshCw
        case .accounts: return .users
        case .log: return .scrollText
        case .settings: return .settings
        }
    }
}

struct ContentView: View {
    /// Where the sidebar's collapsed state is remembered between launches.
    static let sidebarCollapsedKey = "sidebarCollapsed"
    @EnvironmentObject var model: AppModel
    @AppStorage(ContentView.sidebarCollapsedKey) private var sidebarCollapsed = false

    var body: some View {
        // The title bar's height (the compact toolbar makes it taller than the kit's 28), read before the split
        // view runs up under it: the detail stays below it, and the collapse buttons sit level with the traffic
        // lights, which are centred in it. In full screen the bar is gone, so the kit's own top is the floor.
        GeometryReader { window in
            let titleBar = window.safeAreaInsets.top
            let toggleTop = max(KitMetric.toggleNativeTop, (titleBar - KitMetric.toggleSize) / 2)
            KitSplitView(collapsed: $sidebarCollapsed, toggleTop: toggleTop) {
                KitSidebar(sections: [SidebarSection(items: Pane.listed.map { SidebarItem(id: $0, title: $0.title, glyph: $0.glyph) })],
                           selection: $model.pane,
                           // The kit sets `selection` before clearing this, so clearing it has nothing left to do.
                           showsSettings: Binding(get: { model.pane == .settings }, set: { if $0 { model.pane = .settings } }),
                           collapsed: $sidebarCollapsed, toggleTop: toggleTop)
            } detail: {
                Group {
                    switch model.pane {
                    case .sync: SyncView()
                    case .accounts: AccountsView()
                    case .log: LogView()
                    case .settings: SettingsView()
                    }
                }
                .padding(.top, titleBar)
                .background(KitColor.page)
            }
            .ignoresSafeArea()
        }
        .background(KitColor.page)
        .toolbar {
            if model.pane != .settings {
                ToolbarItem {
                    if model.isSyncing {
                        Button { model.cancel() } label: { Label("Stop", systemImage: "stop.fill") }
                            .help("Stop syncing")
                    } else {
                        Button { model.syncAll() } label: { Label("Sync All", systemImage: "arrow.triangle.2.circlepath") }
                            .labelStyle(.titleAndIcon)
                            .buttonStyle(.borderedProminent)
                            .disabled(model.config.mappings.filter(\.enabled).isEmpty)
                            .help("Push new photos for every mapping")
                    }
                }
            }
        }
        // With no title shown, the toolbar packs its items beside the traffic lights; this flexible space,
        // listed first, puts them at the window's trailing edge instead.
        .toolbar { Spacer() }
        .task { await SnapshotMode.runIfRequested(model) }
        .alert(item: $model.lockConflict) { conflict in
            Alert(title: Text("Another Mac is syncing"),
                  message: Text("\(conflict.holder.mac) started syncing \(conflict.holder.started.formatted(date: .omitted, time: .shortened)) and is still going. Syncing from two Macs at once can upload photos twice. If that Mac crashed or is asleep, sync anyway."),
                  primaryButton: .default(Text("Wait")),
                  secondaryButton: .destructive(Text("Sync Anyway")) { model.syncAnyway(conflict) })
        }
        .sheet(item: $model.signingIn) { account in
            SignInView(account: account) { _ in
                model.signingIn = nil
                Task { await model.verify(account) }
            }
        }
    }
}

extension ServiceKind {
    var icon: String {
        switch self {
        case .amazon: return "a.circle.fill"
        case .google: return "g.circle.fill"
        case .pixstar: return "photo.artframe"
        case .folder: return "folder.fill"
        }
    }

    var tint: Color {
        switch self {
        case .amazon: return .orange
        case .google: return .blue
        case .pixstar: return .purple
        case .folder: return .teal
        }
    }
}

extension Date {
    var relative: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}
