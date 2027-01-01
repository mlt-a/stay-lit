import StayLitCore
import SwiftUI

/// Chooses how long after the last agent the agents guard acts. Greyed out while the guard is off.
struct AgentsDoneDelayPicker: View {
    let model: AppModel

    var body: some View {
        SettingMenu(
            title: "Delay",
            identifier: "agentsDoneDelayPicker",
            selection: model.agentsDoneDelay,
            isDisabled: model.isBusy || !model.isAgentsGuardEnabled,
            set: model.setAgentsDoneDelay
        ) {
            ForEach(AgentsDoneDelay.allCases, id: \.self) { delay in
                Text(delay.shortLabel)
                    .accessibilityLabel(delay.spokenLabel)
                    .tag(delay)
            }
        }
    }
}

private extension AgentsDoneDelay {
    var shortLabel: String {
        switch self {
        case .oneMinute: "1 min"
        case .thirtyMinutes: "30 min"
        case .oneHour: "1 h"
        case .twoHours: "2 h"
        case .fourHours: "4 h"
        }
    }

    /// What VoiceOver reads.
    var spokenLabel: String {
        switch self {
        case .oneMinute: "1 minute"
        case .thirtyMinutes: "30 minutes"
        case .oneHour: "1 hour"
        case .twoHours: "2 hours"
        case .fourHours: "4 hours"
        }
    }
}
