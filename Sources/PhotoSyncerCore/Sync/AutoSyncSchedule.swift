import Foundation

/// When mappings with auto-sync on are due. Pure: the app's timer asks it once a minute.
public enum AutoSyncSchedule {
    /// The intervals offered, in minutes.
    public static let choices = [15, 60, 360, 1440]

    public static func label(minutes: Int) -> String {
        switch minutes {
        case 60: return "Every hour"
        case 1440: return "Every day"
        case let m where m % 60 == 0: return "Every \(m / 60) hours"
        default: return "Every \(minutes) minutes"
        }
    }

    /// When a mapping next syncs on its own, or nil if it doesn't. Counts from its last sync on any Mac
    /// (`lastSynced` is shared) or this Mac's last try, whichever is later, so a failing mapping waits
    /// a whole interval and two Macs don't both sync it.
    public static func nextRun(_ mapping: Mapping, lastAttempt: Date?) -> Date? {
        guard mapping.enabled, let minutes = mapping.autoSyncMinutes, minutes > 0 else { return nil }
        guard let last = [mapping.lastSynced, lastAttempt].compactMap({ $0 }).max() else { return .distantPast }
        return last.addingTimeInterval(TimeInterval(minutes) * 60)
    }

    public static func due(_ mappings: [Mapping], lastAttempts: [UUID: Date], now: Date) -> [Mapping] {
        mappings.filter { mapping in
            nextRun(mapping, lastAttempt: lastAttempts[mapping.id]).map { $0 <= now } ?? false
        }
    }
}
