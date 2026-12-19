import AppKit
import DevonshireKit
import PhotoSyncerCore
import SwiftUI

/// The Settings panel's tabs. "Settings…" in the menu bar always opens General.
enum SettingsPage: String, CaseIterable {
    case general, syncData = "sync-data", thisMac = "this-mac"

    var title: String {
        switch self {
        case .general: return KitCopyText.labelGeneral
        case .syncData: return "Sync data"
        case .thisMac: return "This Mac"
        }
    }
}

/// Settings: launching and updates, where the sync data lives (and so how it's shared with other Macs), and this Mac.
struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var pendingFolder: URL?
    @State private var folderHasData = false
    @State private var error: String?
    @State private var cloudStatus: Bool?
    @State private var lockHolder: SyncLock.Holder?

    var body: some View {
        SettingsPanel(tabs: [
            SettingsTab(id: SettingsPage.general.rawValue, title: SettingsPage.general.title) { GeneralTab(updater: model.updater) },
            SettingsTab(id: SettingsPage.syncData.rawValue, title: SettingsPage.syncData.title) { syncData },
            SettingsTab(id: SettingsPage.thisMac.rawValue, title: SettingsPage.thisMac.title) { thisMac },
        ], selection: Binding(get: { model.settingsTab.rawValue }, set: { model.settingsTab = SettingsPage(rawValue: $0) ?? .general }))
        .navigationTitle("Settings")
        .task {
            lockHolder = model.lock.blocker()
            if PhotosLibrary.isAuthorized {
                cloudStatus = await Task.detached { PhotosLibrary.cloudIdentifiersAvailable() }.value
            }
        }
        .confirmationDialog(dialogTitle, isPresented: Binding(get: { pendingFolder != nil }, set: { if !$0 { pendingFolder = nil } })) {
            if folderHasData {
                Button("Use the Settings There") { apply(moveData: false) }
            } else {
                Button("Move My Data There") { apply(moveData: true) }
            }
        } message: {
            Text(folderHasData
                 ? "This Mac will use the mappings and sync history already in that folder. Your current data stays where it is."
                 : "Your mappings, sync history and logs move to that folder. Sign-ins stay on this Mac.")
        }
    }

    @ViewBuilder private var syncData: some View {
        SettingsRow("Folder", help: model.storage.dataPath) {
            Button("Change…", action: chooseFolder).disabled(model.isSyncing)
            Button("Show in Finder") { NSWorkspace.shared.open(model.storage.dataRoot) }
        }
        .buttonStyle(KitSmallButtonStyle())
        .textSelection(.enabled)
        if let error {
            Text(error).font(.system(size: KitMetric.settingsHelpSize)).foregroundStyle(KitColor.danger)
        }
        Text("Your mappings, what each one has synced, and the logs. Put this folder somewhere every Mac can reach (iCloud Drive, Dropbox, a shared drive) and point each Mac's Photo Syncer at it to share one setup. Sign-ins and Google tokens stay on each Mac: sign in once on each.")
            .font(.system(size: KitMetric.settingsHelpSize))
            .foregroundStyle(KitColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var thisMac: some View {
        SettingsRow("Name") { Text(ThisMac.name).foregroundStyle(KitColor.muted) }
        SettingsRow("Photos across Macs") {
            switch cloudStatus {
            case .some(true):
                Label("Matched through iCloud Photos", systemImage: "checkmark.icloud").foregroundStyle(KitColor.ok)
            case .some(false):
                Label("iCloud Photos isn't on: Photos history only applies to this Mac", systemImage: "icloud.slash")
                    .foregroundStyle(KitColor.warning)
            case .none:
                Text(PhotosLibrary.isAuthorized ? "Checking…" : "Allow Photos access to check").foregroundStyle(KitColor.muted)
            }
        }
        SettingsRow("Syncing elsewhere") {
            if let lockHolder {
                Text("\(lockHolder.mac), since \(lockHolder.started.formatted(date: .omitted, time: .shortened))")
            } else {
                Text("No").foregroundStyle(KitColor.muted)
            }
        }
    }

    private var dialogTitle: String {
        let name = pendingFolder.map { PortablePath.display($0.path) } ?? ""
        return folderHasData ? "\(name) already has Photo Syncer settings" : "Move sync data to \(name)?"
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Choose"
        panel.message = "Choose a folder for Photo Syncer's sync data, or a folder another Mac already uses."
        panel.directoryURL = model.storage.dataRoot.deletingLastPathComponent()
        guard panel.runModal() == .OK, var folder = panel.url else { return }
        // Picking a general folder (Dropbox, iCloud Drive) puts the data in "Photo Syncer" inside it.
        if !Storage.hasSyncData(at: folder) && folder.lastPathComponent != "Photo Syncer" {
            folder.appendPathComponent("Photo Syncer", isDirectory: true)
        }
        guard folder.standardizedFileURL != model.storage.dataRoot.standardizedFileURL else { return }
        folderHasData = Storage.hasSyncData(at: folder)
        pendingFolder = folder
    }

    private func apply(moveData: Bool) {
        guard let folder = pendingFolder else { return }
        pendingFolder = nil
        do {
            try model.moveDataFolder(to: folder, moveData: moveData)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// Settings › General: Launch at login, the Dock and menu bar icons, then the kit's update rows over Sparkle
/// (which shows its own windows for the rest).
private struct GeneralTab: View {
    @ObservedObject var updater: Updater
    @EnvironmentObject var presence: AppPresence
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var loginItemError: String?

    var body: some View {
        GeneralSettings(
            app: "Photo Syncer",
            launchAtLogin: Binding(get: { launchAtLogin }, set: { on in
                // The switch moves only once macOS has taken the change, so a failure leaves it where it was.
                do {
                    try LoginItem.setEnabled(on)
                    launchAtLogin = on
                } catch {
                    loginItemError = error.localizedDescription
                }
            }),
            launchAtLoginHelp: "Opens Photo Syncer when you log in.",
            showDockIcon: $presence.showDockIcon, showMenuBarIcon: $presence.showMenuBarIcon,
            updates: UpdateRows(version: updater.label ?? "", state: updater.state,
                                automatic: $updater.automaticallyUpdates, beta: $updater.beta,
                                when: " when no sync is running", waitFor: "the running sync finishes",
                                checkNow: { updater.check() })
        ) {
            Text("Closing the window leaves Photo Syncer running, so auto-sync carries on while the Mac is awake. Turn auto-sync on in a mapping's ⋯ menu. After an update, macOS may ask for Photos access again.")
                .font(.system(size: KitMetric.settingsHelpSize))
                .foregroundStyle(KitColor.muted)
        }
        .alert("Couldn't change Launch at login", isPresented: Binding(get: { loginItemError != nil }, set: { if !$0 { loginItemError = nil } })) {
            Button("OK") {}
        } message: {
            Text(loginItemError ?? "")
        }
    }
}
