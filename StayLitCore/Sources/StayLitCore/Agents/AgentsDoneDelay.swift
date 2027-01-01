import Foundation

/// How long after the last agent is done the agents guard acts, in minutes.
/// `allCases` is the display order.
///
/// The raw values are stored in UserDefaults: a removed one falls back to `standard`.
public enum AgentsDoneDelay: Int, Sendable, CaseIterable, Hashable {
    case oneMinute = 1
    case thirtyMinutes = 30
    case oneHour = 60
    case twoHours = 120
    case fourHours = 240

    /// The one in use until the user chooses.
    public static let standard = oneMinute

    public var interval: TimeInterval { TimeInterval(rawValue * 60) }
}
