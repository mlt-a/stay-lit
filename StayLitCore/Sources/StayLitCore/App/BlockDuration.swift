/// How long sleep stays blocked before the app allows it again by itself.
/// `allCases` is the display order.
///
/// The raw values are stored in UserDefaults: never rename a case.
public enum BlockDuration: String, Sendable, CaseIterable, Hashable {
    case untilTurnedOff
    case thirtyMinutes
    case oneHour
    case twoHours
    case fourHours
    case eightHours

    /// `nil` when nothing ends the block but the user.
    public var interval: Duration? {
        switch self {
        case .untilTurnedOff: nil
        case .thirtyMinutes: .seconds(30 * 60)
        case .oneHour: .seconds(3600)
        case .twoHours: .seconds(2 * 3600)
        case .fourHours: .seconds(4 * 3600)
        case .eightHours: .seconds(8 * 3600)
        }
    }
}
