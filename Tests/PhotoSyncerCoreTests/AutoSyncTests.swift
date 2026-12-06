import Foundation
import Testing

@testable import PhotoSyncerCore

@Suite("Auto-sync schedule")
struct AutoSyncTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func mapping(every minutes: Int?, lastSynced: Date? = nil, enabled: Bool = true) -> Mapping {
        var mapping = Mapping(source: .folder(path: "~/Pictures"), accountId: UUID(),
                              destination: DestinationRef(id: "1", name: "Family"), enabled: enabled, lastSynced: lastSynced)
        mapping.autoSyncMinutes = minutes
        return mapping
    }

    @Test func dueOnceTheIntervalHasPassed() {
        let due = mapping(every: 60, lastSynced: now.addingTimeInterval(-3600))
        let notYet = mapping(every: 60, lastSynced: now.addingTimeInterval(-3599))
        #expect(AutoSyncSchedule.due([due, notYet], lastAttempts: [:], now: now).map(\.id) == [due.id])
    }

    @Test func offOrPausedNeverRuns() {
        let old = now.addingTimeInterval(-86400 * 30)
        #expect(AutoSyncSchedule.due([mapping(every: nil, lastSynced: old), mapping(every: 15, lastSynced: old, enabled: false)],
                                     lastAttempts: [:], now: now).isEmpty)
        #expect(AutoSyncSchedule.nextRun(mapping(every: nil), lastAttempt: nil) == nil)
    }

    @Test func neverSyncedIsDueAtOnce() {
        #expect(AutoSyncSchedule.due([mapping(every: 1440)], lastAttempts: [:], now: now).count == 1)
    }

    @Test func aFailedTryWaitsAWholeInterval() {
        let failing = mapping(every: 15, lastSynced: now.addingTimeInterval(-86400))
        #expect(AutoSyncSchedule.due([failing], lastAttempts: [failing.id: now.addingTimeInterval(-60)], now: now).isEmpty)
        #expect(AutoSyncSchedule.due([failing], lastAttempts: [failing.id: now.addingTimeInterval(-900)], now: now).count == 1)
    }

    @Test func changingTheIntervalTakesEffectAtOnce() {
        var m = mapping(every: 1440, lastSynced: now.addingTimeInterval(-3600))
        #expect(AutoSyncSchedule.due([m], lastAttempts: [:], now: now).isEmpty)
        m.autoSyncMinutes = 15
        #expect(AutoSyncSchedule.due([m], lastAttempts: [:], now: now).count == 1)
    }

    @Test func labels() {
        #expect(AutoSyncSchedule.choices.map(AutoSyncSchedule.label) == ["Every 15 minutes", "Every hour", "Every 6 hours", "Every day"])
    }

    @Test func settingsRoundTripWithAndWithoutAutoSync() throws {
        var config = AppConfig()
        config.mappings = [mapping(every: 60), mapping(every: nil)]
        let decoded = try JSONDecoder.syncer.decode(AppConfig.self, from: JSONEncoder.syncer.encode(config))
        #expect(decoded.mappings.map(\.autoSyncMinutes) == [60, nil])
    }
}
