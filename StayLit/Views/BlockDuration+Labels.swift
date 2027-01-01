import StayLitCore

extension BlockDuration {
    var shortLabel: String {
        switch self {
        case .untilTurnedOff: "Never"
        case .thirtyMinutes: "30 min"
        case .oneHour: "1 h"
        case .twoHours: "2 h"
        case .fourHours: "4 h"
        case .eightHours: "8 h"
        }
    }

    /// What VoiceOver reads.
    var spokenLabel: String {
        switch self {
        case .untilTurnedOff: "Never"
        case .thirtyMinutes: "30 minutes"
        case .oneHour: "1 hour"
        case .twoHours: "2 hours"
        case .fourHours: "4 hours"
        case .eightHours: "8 hours"
        }
    }
}
