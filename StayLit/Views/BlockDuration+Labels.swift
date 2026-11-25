import StayLitCore

extension BlockDuration {
    /// Short enough for four segments beside the title. `nil` for "until turned off".
    var shortLabel: String? {
        switch self {
        case .untilTurnedOff: nil
        case .oneHour: "1 h"
        case .twoHours: "2 h"
        case .fourHours: "4 h"
        }
    }

    /// What VoiceOver reads.
    var spokenLabel: String {
        switch self {
        case .untilTurnedOff: "Until turned off"
        case .oneHour: "1 hour"
        case .twoHours: "2 hours"
        case .fourHours: "4 hours"
        }
    }
}
