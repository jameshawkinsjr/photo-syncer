import DevonshireKit
import Foundation
import Sparkle
import Testing

@testable import PhotoSyncer

@Suite("Sparkle's results as update outcomes")
struct UpdaterStateTests {
    private func sparkleError(_ code: SUError) -> NSError {
        NSError(domain: SUSparkleErrorDomain, code: Int(code.rawValue), userInfo: [NSLocalizedDescriptionKey: "Sparkle said no"])
    }

    @Test func aCycleWithoutErrorFinished() {
        #expect(Updater.outcome(nil) == .finished)
    }

    @Test func noUpdateErrorIsNoUpdate() {
        #expect(Updater.outcome(sparkleError(.noUpdateError)) == .noUpdate)
    }

    @Test func decliningTheInstallerIsDeclinedNotFailed() {
        #expect(Updater.outcome(sparkleError(.installationCanceledError)) == .installDeclined)
    }

    @Test func otherSparkleErrorsShowTheirText() {
        #expect(Updater.outcome(sparkleError(.downloadError)) == .failed(message: "Sparkle said no"))
    }

    @Test func aCodeFromAnotherDomainIsNotSparkles() {
        let other = NSError(domain: NSURLErrorDomain, code: Int(SUError.noUpdateError.rawValue))
        #expect(Updater.outcome(other) == .failed(message: other.localizedDescription))
    }
}
