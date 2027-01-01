import StayLitCore
import SwiftUI

/// "Let me sleep when": the conditions that end a block, one row each.
struct SleepConditionsSection: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Let me sleep when")
                .sectionHeaderStyle()
            GuardRow(
                condition: .agentsFinished,
                identifier: "agentsGuard",
                reported: reported,
                isOn: model.isAgentsGuardEnabled,
                isDisabled: model.isBusy,
                set: model.setAgentsGuardEnabled
            ) {
                AgentsDoneDelayPicker(model: model)
            }
            SettingRow(symbol: RestoreReason.Kind.timer.symbol, title: Text(RestoreReason.Kind.timer.settingTitle)) {
                DurationPicker(model: model)
                // This row has no switch: an invisible one keeps its menu in the column of the others.
                // Not `.hidden()`, which lays the switch out at the regular size.
                SettingSwitch(title: RestoreReason.Kind.timer.settingTitle, identifier: "", isOn: false, isDisabled: true) { _ in }
                    .opacity(0)
                    .accessibilityHidden(true)
            }
            if model.hasBattery {
                GuardRow(
                    condition: .lowBattery,
                    caption: "On battery only.",
                    identifier: "batteryGuard",
                    isBlocking: model.sleepControl == .blockedByBatteryGuard,
                    reported: reported,
                    isOn: model.isBatteryGuardEnabled,
                    isDisabled: model.isBusy,
                    set: model.setBatteryGuardEnabled
                ) {
                    BatteryThresholdPicker(model: model)
                }
            }
            GuardRow(
                condition: .highTemperature,
                caption: "When macOS reports serious heat.",
                identifier: "temperatureGuard",
                isBlocking: model.sleepControl == .blockedByTemperatureGuard,
                reported: reported,
                isOn: model.isTemperatureGuardEnabled,
                isDisabled: model.isBusy,
                set: model.setTemperatureGuardEnabled
            ) {
                EmptyView()
            }
        }
    }

    /// The guard that cut the last block short, until a new block starts.
    private var reported: RestoreReason.Kind? {
        model.isSleepDisabled ? nil : model.blockEndNotice?.interruptingGuard
    }
}

extension RestoreReason.Kind {
    /// The title of the condition's row, also quoted by the message under the main switch.
    var settingTitle: String {
        switch self {
        case .agentsFinished: "Agents are done"
        case .timer: "Time is up"
        case .lowBattery: "Battery is low"
        case .highTemperature: "I get too hot"
        }
    }
}

/// The row of a guard: its switch, an optional caption and a menu that may be empty. The
/// row turns amber while the guard keeps sleep allowed; the message under the main switch says
/// why. Its identifiers are `identifier` followed by `Caption` and `Toggle`.
private struct GuardRow<Menu: View>: View {
    let condition: RestoreReason.Kind
    var caption: String?
    let identifier: String
    var isBlocking = false
    let reported: RestoreReason.Kind?
    let isOn: Bool
    let isDisabled: Bool
    let set: (Bool) async -> Void
    @ViewBuilder let menu: Menu

    var body: some View {
        SettingRow(symbol: condition.symbol, isAlerted: isBlocking || reported == condition, title: Text(condition.settingTitle)) {
            if let caption {
                Text(caption)
                    .captionStyle()
                    .accessibilityIdentifier("\(identifier)Caption")
            }
        } control: {
            menu
            SettingSwitch(
                title: condition.settingTitle,
                identifier: "\(identifier)Toggle",
                isOn: isOn,
                isDisabled: isDisabled,
                set: set
            )
        }
    }
}
