import Testing
@testable import StayLitCore

struct BatteryGuardTests {
    @Test(arguments: BatteryThreshold.allCases)
    func theBatteryIsLowOnBatteryAtTheThresholdOrBelow(threshold: BatteryThreshold) {
        let percent = threshold.percent
        #expect(!BatteryGuard.isLow(.onBattery(percent + 1), threshold: threshold))
        #expect(BatteryGuard.isLow(.onBattery(percent), threshold: threshold))
        #expect(BatteryGuard.isLow(.onBattery(percent - 1), threshold: threshold))
        #expect(!BatteryGuard.isLow(.onACPower(percent - 1), threshold: threshold))
        #expect(!BatteryGuard.isLow(nil, threshold: threshold))
    }

    /// The raw values are stored: changing one loses the user's choice.
    @Test func theThresholdsAreFiveToTwentyPercent() {
        #expect(BatteryThreshold.allCases.map(\.rawValue) == [5, 10, 15, 20])
        #expect(BatteryThreshold.standard == .twenty)
    }
}
