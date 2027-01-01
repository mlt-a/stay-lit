@testable import StayLitCore

/// The one way tests build a model. Every dependency is a double; pass the ones the test drives.
/// Time only moves by hand, and the periodic refresh never comes during a test.
@MainActor
func makeModel(
    _ system: FakeSystem = FakeSystem(),
    launchAtLogin: FakeLaunchAtLogin = FakeLaunchAtLogin(),
    power: FakePowerMonitor = FakePowerMonitor(),
    thermal: FakeThermalMonitor = FakeThermalMonitor(),
    session: FakeSessionMonitor = FakeSessionMonitor(),
    agentSessions: FakeAgentSessionReader = FakeAgentSessionReader(),
    lid: FakeLidReader = FakeLidReader(),
    systemSleeper: FakeSystemSleeper = FakeSystemSleeper(),
    screenLocker: FakeScreenLocker = FakeScreenLocker(),
    notifier: FakeSleepRestoreNotifier = FakeSleepRestoreNotifier(),
    batteryGuardEnabled: Bool = true,
    onBatteryGuardChange: @escaping @MainActor (Bool) -> Void = { _ in },
    batteryThreshold: BatteryThreshold = .standard,
    onBatteryThresholdChange: @escaping @MainActor (BatteryThreshold) -> Void = { _ in },
    temperatureGuardEnabled: Bool = true,
    onTemperatureGuardChange: @escaping @MainActor (Bool) -> Void = { _ in },
    agentsGuardEnabled: Bool = true,
    onAgentsGuardChange: @escaping @MainActor (Bool) -> Void = { _ in },
    agentsDoneDelay: AgentsDoneDelay = .standard,
    onAgentsDoneDelayChange: @escaping @MainActor (AgentsDoneDelay) -> Void = { _ in },
    blockDuration: BlockDuration = .untilTurnedOff,
    onBlockDurationChange: @escaping @MainActor (BlockDuration) -> Void = { _ in },
    time: ManualTimeSource = ManualTimeSource()
) -> AppModel {
    AppModel(
        sleepController: system,
        authorizer: system,
        launchAtLogin: launchAtLogin,
        powerMonitor: power,
        thermalMonitor: thermal,
        sessionMonitor: session,
        agentSessions: agentSessions,
        lid: lid,
        systemSleeper: systemSleeper,
        screenLocker: screenLocker,
        notifier: notifier,
        isBatteryGuardEnabled: batteryGuardEnabled,
        onBatteryGuardChange: onBatteryGuardChange,
        batteryThreshold: batteryThreshold,
        onBatteryThresholdChange: onBatteryThresholdChange,
        isTemperatureGuardEnabled: temperatureGuardEnabled,
        onTemperatureGuardChange: onTemperatureGuardChange,
        isAgentsGuardEnabled: agentsGuardEnabled,
        onAgentsGuardChange: onAgentsGuardChange,
        agentsDoneDelay: agentsDoneDelay,
        onAgentsDoneDelayChange: onAgentsDoneDelayChange,
        blockDuration: blockDuration,
        onBlockDurationChange: onBlockDurationChange,
        timeSource: time,
        refreshInterval: .seconds(3600)
    )
}
