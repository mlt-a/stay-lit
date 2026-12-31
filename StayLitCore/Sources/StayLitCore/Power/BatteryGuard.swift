/// The battery guard rule. The model composes it with the settings and the sleep state.
public enum BatteryGuard {
    /// On battery and at or below the threshold. A Mac without battery is never low.
    public static func isLow(_ power: PowerState?, threshold: BatteryThreshold) -> Bool {
        guard let power else { return false }
        return power.isOnBattery && power.percent <= threshold.percent
    }
}
