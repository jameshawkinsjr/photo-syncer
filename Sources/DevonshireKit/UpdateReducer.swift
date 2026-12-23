#if canImport(AppKit)
import Foundation

/// What an update cycle reports, in the kit's words. An app maps Sparkle's errors to these (the kit doesn't import Sparkle).
public enum UpdateOutcome: Equatable, Sendable {
    /// The cycle ended with no error.
    case finished
    /// Sparkle's "no update" error: the app is current.
    case noUpdate
    /// The user declined the installer's password prompt. The update is still there to install.
    case installDeclined
    /// Any other error, with its text.
    case failed(message: String?)
}

/// The one set of rules for where the update help stands, so every Sparkle app agrees at the edges.
public enum UpdateReducer {
    /// Check now. An install held back or running keeps its sentence. Nothing changes while Sparkle can't check
    /// (it never started, so no cycle would end and "Checking…" would stick) or while a session is in progress.
    public static func beforeCheck(_ current: UpdateState, canCheck: Bool, sessionInProgress: Bool) -> UpdateState {
        switch current {
        case .waiting, .installing: return current
        default: return canCheck && !sessionInProgress ? .checking : current
        }
    }

    /// Where a cycle leaves things. A declined install is `.available` again, never a failure.
    public static func afterCheck(_ outcome: UpdateOutcome, was current: UpdateState, checkedAt: Date = Date()) -> UpdateState {
        switch outcome {
        case .noUpdate: return .upToDate(checkedAt: checkedAt)
        case .failed(let message): return .failed(message: message)
        case .installDeclined:
            if case .installing(let latest) = current { return .available(latest: latest) }
            return current == .checking ? .idle : current
        case .finished:
            return current == .checking ? .idle : current
        }
    }
}
#endif
