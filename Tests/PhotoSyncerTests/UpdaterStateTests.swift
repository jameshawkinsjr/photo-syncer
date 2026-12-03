import DevonshireKit
import Foundation
import Sparkle
import Testing

@testable import PhotoSyncer

@Suite("Update state after a check")
struct UpdaterStateTests {
    private func sparkleError(_ code: SUError) -> NSError {
        NSError(domain: SUSparkleErrorDomain, code: Int(code.rawValue), userInfo: [NSLocalizedDescriptionKey: "Sparkle said no"])
    }

    @Test func noUpdateIsUpToDate() {
        guard case .upToDate = Updater.state(afterCheck: sparkleError(.noUpdateError), was: .checking) else {
            Issue.record("expected upToDate")
            return
        }
    }

    @Test func otherErrorsShowTheirText() {
        #expect(Updater.state(afterCheck: sparkleError(.downloadError), was: .checking) == .failed(message: "Sparkle said no"))
    }

    @Test func aCheckWithoutErrorKeepsWhatItFound() {
        #expect(Updater.state(afterCheck: nil, was: .checking) == .idle)
        #expect(Updater.state(afterCheck: nil, was: .available(latest: "1.3")) == .available(latest: "1.3"))
    }

    @Test func checkNowKeepsAHeldBackOrRunningInstall() {
        #expect(Updater.state(beforeCheck: .waiting(latest: "1.3"), sessionInProgress: false) == .waiting(latest: "1.3"))
        #expect(Updater.state(beforeCheck: .installing(latest: "1.3"), sessionInProgress: false) == .installing(latest: "1.3"))
    }

    @Test func checkNowShowsCheckingOnlyWhenSparkleStartsOne() {
        #expect(Updater.state(beforeCheck: .idle, sessionInProgress: false) == .checking)
        #expect(Updater.state(beforeCheck: .failed(message: nil), sessionInProgress: false) == .checking)
        #expect(Updater.state(beforeCheck: .available(latest: "1.3"), sessionInProgress: true) == .available(latest: "1.3"))
    }

    @Test func decliningTheInstallerKeepsTheUpdate() {
        #expect(Updater.state(afterCheck: sparkleError(.installationCanceledError), was: .available(latest: "1.3")) == .available(latest: "1.3"))
        #expect(Updater.state(afterCheck: sparkleError(.installationCanceledError), was: .checking) == .idle)
    }
}
