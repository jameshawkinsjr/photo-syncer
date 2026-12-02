import AppKit
import Sparkle

/// Sparkle, fed from the appcast at `SUFeedURL` (see Resources/Info.plist). Sparkle shows its own
/// windows; this only starts it, exposes the two switches, picks the update channels, and holds
/// an update's relaunch while a sync is running.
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
    func check() { controller?.updater.checkForUpdates() }

    /// The sync is over: let a held-back relaunch go.
    func syncDidFinish() {
        let relaunch = postponedRelaunch
        postponedRelaunch = nil
        relaunch?()
    }

    nonisolated func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        UserDefaults.standard.bool(forKey: "updates.beta") ? ["beta"] : []
    }

    nonisolated func updater(_ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem, untilInvokingBlock installHandler: @escaping () -> Void) -> Bool {
        MainActor.assumeIsolated {
            guard isSyncing() else { return false }
            postponedRelaunch = installHandler
            return true
        }
    }
}
