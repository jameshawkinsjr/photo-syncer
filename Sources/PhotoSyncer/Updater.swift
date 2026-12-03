import AppKit
import DevonshireKit
import Sparkle

/// Sparkle, fed from the appcast at `SUFeedURL` (see Resources/Info.plist). Sparkle shows its own
/// windows; this only starts it, exposes the two switches and where it is (`state`), picks the
/// update channels, and holds an update's relaunch while a sync is running.
@MainActor
final class Updater: NSObject, ObservableObject, SPUUpdaterDelegate {
    private static let betaKey = "updates.beta"

    /// "1.2 (34)"; nil when not running from a built .app (swift run, tests), where Sparkle isn't started.
    let label: String?
    nonisolated static let bundleLabel: String? = {
        let bundle = Bundle.main
        guard bundle.bundleURL.pathExtension == "app" else { return nil }
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        return "\(version) (\(bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"))"
    }()
    private var controller: SPUStandardUpdaterController?
    private let isSyncing: () -> Bool
    /// Sparkle's "go ahead and relaunch", kept while a sync runs and called once when it ends.
    private var postponedRelaunch: (() -> Void)?

    /// What Settings › General says about updates; `.unsupported` when not running from a built .app.
    @Published private(set) var state: UpdateState

    @Published var automaticallyUpdates: Bool {
        didSet { controller?.updater.automaticallyDownloadsUpdates = automaticallyUpdates }
    }

    @Published var beta: Bool {
        didSet {
            UserDefaults.standard.set(beta, forKey: Self.betaKey)
            controller?.updater.resetUpdateCycleAfterShortDelay()
        }
    }

    init(isSyncing: @escaping () -> Bool) {
        self.isSyncing = isSyncing
        label = Self.bundleLabel
        state = label == nil ? .unsupported : .idle
        automaticallyUpdates = true
        beta = UserDefaults.standard.bool(forKey: Self.betaKey)
        super.init()
        if label != nil {
            controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
            automaticallyUpdates = controller?.updater.automaticallyDownloadsUpdates ?? true
        }
    }

    func start() { controller?.startUpdater() }

    /// Sparkle's own "Check for Updates" window.
    func check() {
        guard let controller else { return }
        state = Self.state(beforeCheck: state, sessionInProgress: controller.updater.sessionInProgress)
        controller.updater.checkForUpdates()
    }

    /// What Check now shows: an install that's held back or under way keeps its sentence (so `syncDidFinish`
    /// still finds it), and nothing changes while a session is in progress, since Sparkle then starts no new check.
    nonisolated static func state(beforeCheck current: UpdateState, sessionInProgress: Bool) -> UpdateState {
        switch current {
        case .waiting, .installing: return current
        default: return sessionInProgress ? current : .checking
        }
    }

    /// The sync is over: let a held-back relaunch go.
    func syncDidFinish() {
        guard let relaunch = postponedRelaunch else { return }
        postponedRelaunch = nil
        if case .waiting(let latest) = state { state = .installing(latest: latest) }
        relaunch()
    }

    /// Where a check leaves things: no update, an error, or (no error) whatever the cycle already said.
    nonisolated static func state(afterCheck error: Error?, was current: UpdateState) -> UpdateState {
        guard let error = error as NSError? else { return current == .checking ? .idle : current }
        switch error.code {
        case Int(SUError.noUpdateError.rawValue): return .upToDate(checkedAt: Date())
        // Declined the installer's password prompt: the update is still there to install.
        case Int(SUError.installationCanceledError.rawValue): return current == .checking ? .idle : current
        default: return .failed(message: error.localizedDescription)
        }
    }

    nonisolated func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        UserDefaults.standard.bool(forKey: "updates.beta") ? ["beta"] : []
    }

    nonisolated func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let latest = item.displayVersionString
        MainActor.assumeIsolated { state = .available(latest: latest) }
    }

    nonisolated func updater(_ updater: SPUUpdater, willInstallUpdate item: SUAppcastItem) {
        let latest = item.displayVersionString
        MainActor.assumeIsolated { state = .installing(latest: latest) }
    }

    nonisolated func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        MainActor.assumeIsolated { state = Self.state(afterCheck: error, was: state) }
    }

    nonisolated func updater(_ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem, untilInvokingBlock installHandler: @escaping () -> Void) -> Bool {
        let latest = item.displayVersionString
        return MainActor.assumeIsolated {
            guard isSyncing() else { return false }
            postponedRelaunch = installHandler
            state = .waiting(latest: latest)
            return true
        }
    }
}
