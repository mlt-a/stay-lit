import StayLitCore
import SwiftUI

/// Chooses how long sleep stays blocked. Changing it while sleep is blocked restarts the timer.
/// The battery guard leaves it alone: a duration can be chosen before plugging in.
struct DurationPicker: View {
    let model: AppModel

    var body: some View {
        Picker(
            "Duration",
            selection: Binding(
                get: { model.blockDuration },
                set: { model.setBlockDuration($0) }
            )
        ) {
            ForEach(BlockDuration.allCases, id: \.self) { duration in
                segment(duration)
                    .accessibilityLabel(duration.spokenLabel)
                    .tag(duration)
            }
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .controlSize(.small)
        .fixedSize()
        .disabled(model.isBusy || model.authorization == nil)
        .accessibilityIdentifier("durationPicker")
    }

    @ViewBuilder private func segment(_ duration: BlockDuration) -> some View {
        if let label = duration.shortLabel {
            Text(label)
        } else {
            Image(systemName: "infinity")
        }
    }
}
