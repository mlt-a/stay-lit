import SwiftUI

/// The menu of a setting row. Its label is hidden but read by VoiceOver.
/// Each option is tagged with the value it stands for.
struct SettingMenu<Value: Hashable, Options: View>: View {
    let title: String
    let identifier: String
    let selection: Value
    let isDisabled: Bool
    let set: (Value) async -> Void
    @ViewBuilder let options: Options

    var body: some View {
        Picker(
            title,
            selection: Binding(
                get: { selection },
                set: { value in Task { await set(value) } }
            )
        ) {
            options
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .controlSize(.small)
        .fixedSize()
        .disabled(isDisabled)
        .accessibilityIdentifier(identifier)
    }
}
