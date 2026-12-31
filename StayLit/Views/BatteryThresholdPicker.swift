import StayLitCore
import SwiftUI

/// Chooses the charge at which the battery guard acts. Greyed out while the guard is off.
struct BatteryThresholdPicker: View {
    let model: AppModel

    var body: some View {
        Picker(
            "Battery level",
            selection: Binding(
                get: { model.batteryThreshold },
                set: { threshold in Task { await model.setBatteryThreshold(threshold) } }
            )
        ) {
            ForEach(BatteryThreshold.allCases, id: \.self) { threshold in
                Text("\(threshold.percent)%").tag(threshold)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .controlSize(.small)
        .fixedSize()
        .disabled(model.isBusy || !model.isBatteryGuardEnabled)
        .accessibilityIdentifier("batteryThresholdPicker")
    }
}
