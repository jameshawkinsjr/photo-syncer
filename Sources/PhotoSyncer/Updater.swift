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
        return KitCopy.versionLabel(version, build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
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
        state = UpdateReducer.beforeCheck(state, canCheck: controller.updater.canCheckForUpdates,
                                          sessionInProgress: controller.updater.sessionInProgress)
        controller.updater.checkForUpdates()
    }

    /// The sync is over: let a held-back relaunch go.
    func syncDidFinish() {
        guard let relaunch = postponedRelaunch else { return }
        postponedRelaunch = nil
        if case .waiting(let latest) = state { state = .installing(latest: latest) }
        relaunch()
    }

    /// Sparkle's errors in the kit's words. The domain is checked too, since another domain can use the same code.
    nonisolated static func outcome(_ error: Error?) -> UpdateOutcome {
        guard let error = error as NSError? else { return .finished }
        switch (error.domain, error.code) {
        case (SUSparkleErrorDomain, Int(SUError.noUpdateError.rawValue)): return .noUpdate
        // Declined the installer's password prompt: the update is still there to install.
        case (SUSparkleErrorDomain, Int(SUError.installationCanceledError.rawValue)): return .installDeclined
        default: return .failed(message: error.localizedDescription)
        }
    }

    nonisolated func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        UserDefaults.standard.bool(forKey: "updates.beta") ? ["beta"] : []
    }

    nonisolated func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let latest = KitCopy.versionLabel(item.displayVersionString, build: item.versionString)
        MainActor.assumeIsolated { state = .available(latest: latest) }
    }

    nonisolated func updater(_ updater: SPUUpdater, willInstallUpdate item: SUAppcastItem) {
        let latest = KitCopy.versionLabel(item.displayVersionString, build: item.versionString)
        MainActor.assumeIsolated { state = .installing(latest: latest) }
    }

    nonisolated func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        MainActor.assumeIsolated { state = UpdateReducer.afterCheck(Self.outcome(error), was: state) }
    }

    nonisolated func updater(_ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem, untilInvokingBlock installHandler: @escaping () -> Void) -> Bool {
        let latest = KitCopy.versionLabel(item.displayVersionString, build: item.versionString)
        return MainActor.assumeIsolated {
            guard isSyncing() else { return false }
            postponedRelaunch = installHandler
            state = .waiting(latest: latest)
            return true
        }
    }
}
