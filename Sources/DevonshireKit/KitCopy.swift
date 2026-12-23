#if canImport(AppKit)
import Foundation

/// Where an app's updater is. `.unsupported` is a copy that isn't installed (run from source).
public enum UpdateState: Equatable, Sendable {
    case idle, checking, upToDate(checkedAt: Date), available(latest: String),
         waiting(latest: String), installing(latest: String), failed(message: String?), unsupported
}

/// The General tab's sentences, filled in from `KitCopyText`'s templates.
public enum KitCopy {
    /// A version as the apps show it: "1.0.0 (17)", or "1.0.0" with no build. Pass it as the `version` and `latest` of an update.
    public static func versionLabel(_ version: String, build: String?) -> String {
        guard let build, !build.isEmpty else { return version }
        return "\(version) (\(build))"
    }

    /// The help under "Automatically update". `when` is the app's own clause for the idle sentence
    /// (" when no run is in progress, then reopens", " when you quit"); `waitFor` finishes the waiting one ("no run is in progress").
    public static func updateHelp(app: String, version: String, state: UpdateState, when: String? = nil, waitFor: String? = nil) -> String {
        let t = KitCopyText.self
        var values = ["app": app, "version": version, "latest": "", "time": "", "when": when ?? "", "waitFor": waitFor ?? ""]
        let sentence: String
        switch state {
        case .unsupported: return t.updateUnsupported
        // The error's own text goes in as it is, never filled.
        case .failed(let message): return fill(t.updateVersion, values) + (message.flatMap { $0.isEmpty ? nil : $0 } ?? t.updateFailed)
        case .idle, .checking: sentence = t.updateIdle
        case .upToDate(let checkedAt): sentence = t.updateUpToDate; values["time"] = checkedAt.formatted(date: .omitted, time: .shortened)
        case .available(let latest): sentence = t.updateAvailable; values["latest"] = latest
        case .waiting(let latest): sentence = t.updateWaiting; values["latest"] = latest
        case .installing(let latest): sentence = t.updateInstalling; values["latest"] = latest
        }
        return fill(t.updateVersion + sentence, values)
    }

    public static func dockIconHelp(app: String, hasMenuBarIcon: Bool) -> String {
        fill(hasMenuBarIcon ? KitCopyText.helpDockIcon : KitCopyText.helpDockIconNoMenuBar, ["app": app])
    }

    public static func menuBarIconHelp(app: String) -> String {
        fill(KitCopyText.helpMenuBarIcon, ["app": app])
    }

    private static func fill(_ template: String, _ values: [String: String]) -> String {
        values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
    }
}
#endif
