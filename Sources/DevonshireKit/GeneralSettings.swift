#if canImport(AppKit)
import SwiftUI

/// "Automatically update" with its Check now button, and "Get beta builds" when `beta` isn't nil.
/// `when` and `waitFor` are the app's own words for the help text (see `KitCopy.updateHelp`).
public struct UpdateRows {
    let version: String
    let state: UpdateState
    let automatic: Binding<Bool>
    let beta: Binding<Bool>?
    let when: String?
    let waitFor: String?
    let checkNow: () -> Void

    public init(version: String, state: UpdateState, automatic: Binding<Bool>, beta: Binding<Bool>?,
                when: String? = nil, waitFor: String? = nil, checkNow: @escaping () -> Void) {
        self.version = version
        self.state = state
        self.automatic = automatic
        self.beta = beta
        self.when = when
        self.waitFor = waitFor
        self.checkNow = checkNow
    }

    /// A copy that isn't installed can't update itself, so its switches are off limits.
    var switchesEnabled: Bool { state != .unsupported }

    var checkNowEnabled: Bool {
        switch state {
        case .unsupported, .checking, .installing: return false
        default: return true
        }
    }
}

/// The General tab. A nil binding leaves that row out. `extra` is the app's own rows, shown after the standard ones.
public struct GeneralSettings<Extra: View>: View {
    private let app: String
    private let launchAtLogin: Binding<Bool>?
    private let launchAtLoginHelp: String?
    private let managesLoginItem: Bool
    private let showDockIcon: Binding<Bool>?
    private let showMenuBarIcon: Binding<Bool>?
    private let updates: UpdateRows?
    private let extra: Extra

    /// `managesLoginItem: true` gives the app's own login item to the kit (`LoginItem`, with its failure alert), and
    /// `launchAtLogin` is then ignored. Otherwise the app keeps the value and the row shows its binding.
    public init(app: String, launchAtLogin: Binding<Bool>?, launchAtLoginHelp: String? = nil, managesLoginItem: Bool = false,
                showDockIcon: Binding<Bool>?, showMenuBarIcon: Binding<Bool>?, updates: UpdateRows?,
                @ViewBuilder extra: () -> Extra) {
        self.app = app
        self.launchAtLogin = launchAtLogin
        self.launchAtLoginHelp = launchAtLoginHelp
        self.managesLoginItem = managesLoginItem
        self.showDockIcon = showDockIcon
        self.showMenuBarIcon = showMenuBarIcon
        self.updates = updates
        self.extra = extra()
    }

    /// The labels of the rows shown, in the spec's order.
    static func rowLabels(launchAtLogin: Bool, showDockIcon: Bool, showMenuBarIcon: Bool, updates: Bool, beta: Bool) -> [String] {
        let t = KitCopyText.self
        return [(launchAtLogin, t.labelLaunchAtLogin), (showDockIcon, t.labelShowDockIcon), (showMenuBarIcon, t.labelShowMenuBarIcon),
                (updates, t.labelAutomaticallyUpdate), (beta, t.labelBetaBuilds)].filter { $0.0 }.map { $0.1 }
    }

    public var body: some View {
        let labels = Self.rowLabels(launchAtLogin: launchAtLogin != nil || managesLoginItem, showDockIcon: showDockIcon != nil,
                                    showMenuBarIcon: showMenuBarIcon != nil, updates: updates != nil, beta: updates?.beta != nil)
        VStack(alignment: .leading, spacing: KitMetric.settingsRowSpacing) {
            ForEach(labels, id: \.self) { row($0) }
            extra
        }
    }

    @ViewBuilder private func row(_ label: String) -> some View {
        let t = KitCopyText.self
        switch label {
        case t.labelLaunchAtLogin:
            if managesLoginItem {
                LoginItemRow(help: launchAtLoginHelp)
            } else if let on = launchAtLogin {
                SettingsRow(label, help: launchAtLoginHelp) { kitSwitch(label, on) }
            }
        case t.labelShowDockIcon:
            if let on = showDockIcon {
                SettingsRow(label, help: KitCopy.dockIconHelp(app: app, hasMenuBarIcon: showMenuBarIcon?.wrappedValue == true)) { kitSwitch(label, on) }
            }
        case t.labelShowMenuBarIcon:
            if let on = showMenuBarIcon { SettingsRow(label, help: KitCopy.menuBarIconHelp(app: app)) { kitSwitch(label, on) } }
        case t.labelAutomaticallyUpdate:
            if let u = updates {
                SettingsRow(label, help: KitCopy.updateHelp(app: app, version: u.version, state: u.state, when: u.when, waitFor: u.waitFor)) {
                    Button(u.state == .checking ? t.labelChecking : t.labelCheckNow) { u.checkNow() }
                        .buttonStyle(KitSmallButtonStyle())
                        .disabled(!u.checkNowEnabled)
                    kitSwitch(label, u.automatic).disabled(!u.switchesEnabled)
                }
            }
        case t.labelBetaBuilds:
            if let u = updates, let on = u.beta {
                SettingsRow(label, help: t.helpBetaBuilds) { kitSwitch(label, on).disabled(!u.switchesEnabled) }
            }
        default:
            EmptyView()
        }
    }

    private func kitSwitch(_ label: String, _ isOn: Binding<Bool>) -> some View {
        Toggle(label, isOn: isOn).toggleStyle(KitToggleStyle())
    }
}

/// "Launch at login" over the app's own login item. The switch keeps its value and moves only once `setEnabled`
/// returns, so a failure leaves it where it was and shows the kit's alert.
private struct LoginItemRow: View {
    let help: String?
    @State private var enabled = LoginItem.isEnabled
    @State private var failure: String?

    var body: some View {
        let t = KitCopyText.self
        SettingsRow(t.labelLaunchAtLogin, help: help) {
            Toggle(t.labelLaunchAtLogin, isOn: Binding(get: { enabled }, set: { on in
                do {
                    try LoginItem.setEnabled(on)
                    enabled = on
                } catch {
                    failure = error.localizedDescription
                }
            })).toggleStyle(KitToggleStyle())
        }
        // It may have changed in System Settings while the app was in the background.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in enabled = LoginItem.isEnabled }
        .alert(t.labelLaunchAtLoginFailed, isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button(t.labelOk) {}
        } message: {
            Text(failure ?? "")
        }
    }
}
#endif
