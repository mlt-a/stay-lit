import StayLitCore
import SwiftUI

/// Chooses how long sleep stays blocked. Changing it while sleep is blocked restarts the timer.
/// The battery guard leaves it alone: a duration can be chosen before plugging in.
struct DurationPicker: View {
    let model: AppModel

    var body: some View {
        SettingMenu(
            title: "Duration",
            identifier: "durationPicker",
            selection: model.blockDuration,
            isDisabled: model.isBusy || model.authorization == nil,
            set: model.setBlockDuration
        ) {
            ForEach(BlockDuration.allCases, id: \.self) { duration in
                Text(duration.shortLabel)
                    .accessibilityLabel(duration.spokenLabel)
                    .tag(duration)
            }
        }
    }
}
