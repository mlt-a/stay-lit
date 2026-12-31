/// The charge, in percent, at or below which the battery guard acts.
/// `allCases` is the display order.
///
/// The raw values are stored in UserDefaults: a removed one falls back to `standard`.
public enum BatteryThreshold: Int, Sendable, CaseIterable, Hashable {
    case five = 5
    case ten = 10
    case fifteen = 15
    case twenty = 20

    /// The one in use until the user chooses.
    public static let standard = twenty

    public var percent: Int { rawValue }
}
