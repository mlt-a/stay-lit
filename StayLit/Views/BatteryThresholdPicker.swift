import StayLitCore
import SwiftUI

/// Chooses the charge at which the battery guard acts. Greyed out while the guard is off.
struct BatteryThresholdPicker: View {
    let model: AppModel

    var body: some View {
        SettingMenu(
            title: "Battery level",
            identifier: "batteryThresholdPicker",
            selection: model.batteryThreshold,
            isDisabled: model.isBusy || !model.isBatteryGuardEnabled,
            set: model.setBatteryThreshold
        ) {
            ForEach(BatteryThreshold.allCases, id: \.self) { threshold in
                Text("\(threshold.percent)%").tag(threshold)
            }
        }
    }
}
