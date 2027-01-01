import Foundation
import Testing
@testable import StayLitCore

/// The countdown runs while the lid is closed: the lid starts closed unless a test says otherwise.
private struct Rig {
    let system = FakeSystem(authorized: true)
    let time = ManualTimeSource()
    let lid: FakeLidReader
    let model: AppModel

    @MainActor
    init(lidClosed: Bool = true, blockDuration: BlockDuration = .untilTurnedOff, hasLid: Bool = true) {
        lid = FakeLidReader(isClosed: lidClosed, hasLid: hasLid)
        model = makeModel(system, lid: lid, blockDuration: blockDuration, time: time)
    }
}

@MainActor
struct BlockTimerTests {
    private let hour = Duration.seconds(3600)

    @Test func theDeadlineAllowsSleepAgain() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        let start = time.now

        await model.setSleepDisabled(true)
        await time.waitForSleeper()
        #expect(model.restoreDeadline == start.addingTimeInterval(3600))

        time.advance(by: .seconds(3599))
        await letQueuedWorkRun()
        #expect(model.isSleepDisabled)
        #expect(system.withState(\.writes) == 1)

        time.advance(by: .seconds(1))
        await settle { !model.isSleepDisabled && !model.isBusy }

        #expect(!model.isSleepDisabled)
        #expect(system.withState(\.writes) == 2)
        #expect(model.restoreDeadline == nil)
        #expect(model.error == nil)
        #expect(!model.isBusy)
    }

    @Test func untilTurnedOffArmsNothing() async {
        let rig = Rig()

        await rig.model.setSleepDisabled(true)

        #expect(rig.model.restoreDeadline == nil)
        #expect(rig.time.sleeperCount == 0)
    }

    @Test func aFiniteDurationChosenWhileSleepIsAllowedArmsNothingUntilTheBlock() async {
        let rig = Rig()
        let (time, model) = (rig.time, rig.model)

        model.setBlockDuration(.fourHours)
        await model.refresh()
        #expect(model.blockDuration == .fourHours)
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)

        await model.setSleepDisabled(true)
        #expect(model.restoreDeadline == time.now.addingTimeInterval(4 * 3600))
        await time.waitForSleeper()
        #expect(time.sleeperCount == 1)
    }

    // MARK: The countdown follows the lid

    @Test func theCountdownStartsAtEachCloseAndStopsAtEachOpen() async {
        let rig = Rig(lidClosed: false, blockDuration: .oneHour)
        let (time, lid, model) = (rig.time, rig.lid, rig.model)

        await model.setSleepDisabled(true)
        await model.refresh()
        #expect(model.isSleepDisabled)
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)

        // The wait was long: the countdown starts at the close, not before.
        time.advance(by: hour * 3)
        lid.isClosed = true
        await model.refresh()
        #expect(model.restoreDeadline == time.now.addingTimeInterval(3600))
        await time.waitForSleeper()

        time.advance(by: .seconds(1800))
        lid.isClosed = false
        await model.refresh()
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)

        // Closed again: the full hour, not what was left of it.
        time.advance(by: .seconds(600))
        lid.isClosed = true
        await model.refresh()
        #expect(model.restoreDeadline == time.now.addingTimeInterval(3600))
        await time.waitForSleeper()

        time.advance(by: .seconds(3599))
        await letQueuedWorkRun()
        #expect(model.isSleepDisabled)
        time.advance(by: .seconds(1))
        await settle { !model.isSleepDisabled && !model.isBusy }
        #expect(!model.isSleepDisabled)
        #expect(model.lastAutomaticRestore == .timer)
    }

    @Test func theBusyPathFollowsTheLidToo() async {
        let rig = Rig(lidClosed: false, blockDuration: .oneHour)
        let (system, time, lid, model) = (rig.system, rig.time, rig.lid, rig.model)
        await model.setSleepDisabled(true)
        await model.refresh()

        // An operation holds the queue: the periodic refresh only reads the lid.
        let gate = Gate()
        system.withState { $0.readGate = gate }
        let refresh = Task { await model.refresh() }
        await gate.waitUntilArrived()
        lid.isClosed = true
        await model.refreshPeriodically()
        #expect(model.restoreDeadline == time.now.addingTimeInterval(3600))

        lid.isClosed = false
        await model.refreshPeriodically()
        #expect(model.restoreDeadline == nil)

        await gate.open()
        await refresh.value
    }

    @Test func changingTheDurationWithTheLidOpenArmsNothing() async {
        let rig = Rig(lidClosed: false, blockDuration: .oneHour)
        let (time, lid, model) = (rig.time, rig.lid, rig.model)
        await model.setSleepDisabled(true)

        model.setBlockDuration(.fourHours)

        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
        lid.isClosed = true
        await model.refresh()
        #expect(model.restoreDeadline == time.now.addingTimeInterval(4 * 3600))
    }

    @Test func aMacWithoutALidCountsFromTheBlock() async {
        let rig = Rig(lidClosed: false, blockDuration: .oneHour, hasLid: false)
        let (time, model) = (rig.time, rig.model)

        await model.setSleepDisabled(true)
        #expect(model.restoreDeadline == time.now.addingTimeInterval(3600))
        await time.waitForSleeper()

        // Readings never reopen a lid that is not there.
        time.advance(by: .seconds(600))
        await model.refresh()
        #expect(model.restoreDeadline != nil)

        model.setBlockDuration(.twoHours)
        #expect(model.restoreDeadline == time.now.addingTimeInterval(2 * 3600))
    }

    @Test func theCountdownDoesNotStartAfterAFailedResetOfTheTimer() async {
        let failure = SleepControlError.commandFailed(command: "pmset", exitCode: 2, message: "boom")
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()
        system.withState { $0.writeFailure = failure }
        time.advance(by: hour)
        await settle { model.actionError != nil && !model.isBusy && model.restoreDeadline == nil }

        await model.refresh()

        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
    }

    @Test func theCountdownOnCloseIsKnownOnlyWhileOneCanStart() async {
        let open = Rig(lidClosed: false, blockDuration: .oneHour)
        #expect(open.model.countdownOnClose == nil)
        await open.model.setSleepDisabled(true)
        #expect(open.model.countdownOnClose == .oneHour)
        open.lid.isClosed = true
        await open.model.refresh()
        #expect(open.model.restoreDeadline != nil)
        #expect(open.model.countdownOnClose == nil)

        let infinite = Rig(lidClosed: false)
        await infinite.model.setSleepDisabled(true)
        #expect(infinite.model.countdownOnClose == nil)
    }

    @Test func noCountdownOnCloseAfterAFailedResetOfTheTimer() async {
        let failure = SleepControlError.commandFailed(command: "pmset", exitCode: 2, message: "boom")
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()
        system.withState { $0.writeFailure = failure }
        time.advance(by: hour)
        await settle { model.actionError != nil && !model.isBusy && model.restoreDeadline == nil }

        #expect(model.isSleepDisabled)
        #expect(model.countdownOnClose == nil)
    }

    // MARK: Other ways the timer ends

    @Test func turningSleepBackOnCancelsTheTimer() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        await model.setSleepDisabled(false)
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)

        time.advance(by: hour * 2)
        await letQueuedWorkRun()
        #expect(system.withState(\.writes) == 2)
    }

    @Test func aChangeMadeOutsideTheAppCancelsTheTimerAtTheNextRefresh() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        system.withState { $0.isSleepDisabled = false }
        await model.refresh()

        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
        time.advance(by: hour * 2)
        await letQueuedWorkRun()
        #expect(system.withState(\.writes) == 1)
    }

    @Test func losingTheAuthorizationCancelsTheTimer() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        // The rule disappears while sleep stays blocked: the reset could not be written.
        system.withState { $0.isAuthorized = false }
        await model.refresh()

        #expect(model.isSleepDisabled)
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
    }

    @Test func removingTheAuthorizationCancelsTheTimer() async {
        let rig = Rig(blockDuration: .oneHour)
        let (time, model) = (rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        await model.removeAuthorization()

        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
    }

    @Test func changingTheDurationWhileBlockedRestartsThenRemovesTheTimer() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        time.advance(by: .seconds(1800))
        model.setBlockDuration(.twoHours)
        #expect(model.restoreDeadline == time.now.addingTimeInterval(2 * 3600))
        #expect(time.sleeperCount == 0)
        await time.waitForSleeper()
        #expect(time.sleeperCount == 1)

        // The first deadline passes without effect.
        time.advance(by: .seconds(1800))
        await letQueuedWorkRun()
        #expect(model.isSleepDisabled)
        #expect(system.withState(\.writes) == 1)

        // Two hours after the change: the new deadline.
        time.advance(by: .seconds(1.5 * 3600))
        await settle { !model.isSleepDisabled && !model.isBusy }
        #expect(!model.isSleepDisabled)
        #expect(system.withState(\.writes) == 2)
    }

    @Test func choosingUntilTurnedOffWhileBlockedRemovesTheTimer() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        model.setBlockDuration(.untilTurnedOff)

        #expect(model.isSleepDisabled)
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
        time.advance(by: hour * 2)
        await letQueuedWorkRun()
        #expect(model.isSleepDisabled)
        #expect(system.withState(\.writes) == 1)
    }

    @Test func aResetQueuedBehindAnOperationIsIgnoredWhenTheTimerWasRestarted() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        // A refresh holds the queue while the deadline passes.
        let gate = Gate()
        system.withState { $0.readGate = gate }
        let refresh = Task { await model.refresh() }
        await gate.waitUntilArrived()
        time.advance(by: hour)
        // The reset waits behind the refresh. It does not count as busy until it has its turn.
        await letQueuedWorkRun()
        #expect(!model.isBusy)
        model.setBlockDuration(.twoHours)

        await gate.open()
        await refresh.value
        await letQueuedWorkRun()

        #expect(!model.isBusy)
        #expect(model.isSleepDisabled)
        #expect(system.withState(\.writes) == 1)
        #expect(model.restoreDeadline != nil)
    }

    @Test func aStaleDeadlineLeavesTheErrorAndTheBusyStateAlone() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()
        system.withState { $0.installFailure = AuthorizationError.scriptFailed(exitCode: 1, message: "boom") }
        await model.installAuthorization()
        #expect(model.actionError != nil)

        let busyChanged = flagChanges { _ = model.isBusy }

        // The wait ends, then the timer restarts before the task that queues the reset runs.
        time.advance(by: hour)
        model.setBlockDuration(.twoHours)
        await letQueuedWorkRun()

        #expect(model.actionError != nil)
        #expect(!busyChanged.isRaised)
        #expect(system.withState(\.writes) == 1)
    }

    @Test func aFailedResetShowsAnActionErrorAndIsNotRetried() async {
        let failure = SleepControlError.commandFailed(command: "pmset", exitCode: 2, message: "boom")
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()
        system.withState { $0.writeFailure = failure }

        time.advance(by: hour)
        await settle { model.actionError != nil && !model.isBusy && model.restoreDeadline == nil }

        #expect(model.actionError == .sleepControl(failure))
        #expect(model.isSleepDisabled)
        // The deadline passed: it does not stay on screen, and nothing waits for it again.
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
        #expect(model.lastAutomaticRestore == nil)

        system.withState { $0.writeFailure = nil }
        time.advance(by: hour * 4)
        await letQueuedWorkRun()
        await model.refresh()
        #expect(system.withState(\.writes) == 2)
        #expect(model.isSleepDisabled)
    }

    @Test func theDeadlineIsTheLastAutomaticRestoreUntilTheUserActs() async {
        let system = FakeSystem(authorized: true)
        let time = ManualTimeSource()
        let power = FakePowerMonitor(.onBattery(80))
        let notifier = FakeSleepRestoreNotifier()
        let lid = FakeLidReader(isClosed: true)
        let model = makeModel(system, power: power, lid: lid, notifier: notifier, blockDuration: .oneHour, time: time)
        model.startMonitoring()
        await model.setSleepDisabled(true)
        await time.waitForSleeper()
        #expect(model.lastAutomaticRestore == nil)

        time.advance(by: hour)
        await settle { model.lastAutomaticRestore != nil && !model.isBusy }
        #expect(model.lastAutomaticRestore == .timer)
        #expect(notifier.notifications == [.timer])

        // Only the low battery news goes away with the charger.
        power.send(.onACPower(80))
        await letQueuedWorkRun()
        #expect(model.lastAutomaticRestore == .timer)

        model.setBlockDuration(.twoHours)
        #expect(model.lastAutomaticRestore == nil)
    }

    @Test func quittingCancelsTheTimerAndNothingRearmsIt() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        await model.allowSleepBeforeQuitting()
        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
        #expect(system.withState(\.writes) == 2)

        model.setBlockDuration(.twoHours)
        #expect(model.restoreDeadline == nil)
        time.advance(by: hour * 4)
        await letQueuedWorkRun()
        #expect(system.withState(\.writes) == 2)
    }

    @Test func aToggleThatEndsAfterTheQuitDoesNotArmTheTimer() async {
        let rig = Rig(blockDuration: .oneHour)
        let (system, time, model) = (rig.system, rig.time, rig.model)
        let gate = Gate()
        system.withState { $0.writeGate = gate }

        let toggle = Task { await model.setSleepDisabled(true) }
        await gate.waitUntilArrived()
        let quit = Task { await model.allowSleepBeforeQuitting() }
        await gate.open()
        await toggle.value
        await quit.value

        #expect(model.restoreDeadline == nil)
        #expect(time.sleeperCount == 0)
    }

    // MARK: The stored setting

    @Test func theInitialDurationComesFromTheStoredSetting() {
        let model = makeModel(blockDuration: .twoHours)

        #expect(model.blockDuration == .twoHours)
    }

    @Test func changingTheDurationHandsItToBeStoredOnlyWhenItChanges() {
        let saved = SavedDurations()
        let model = makeModel(blockDuration: .oneHour, onBlockDurationChange: saved.save)

        model.setBlockDuration(.oneHour)
        #expect(saved.values.isEmpty)

        model.setBlockDuration(.fourHours)
        model.setBlockDuration(.fourHours)
        model.setBlockDuration(.untilTurnedOff)
        #expect(saved.values == [.fourHours, .untilTurnedOff])
    }

    @Test func aRestoredDurationArmsTheTimerAtOnceWithTheLidClosed() async {
        let rig = Rig(blockDuration: .twoHours)
        let (time, model) = (rig.time, rig.model)
        let deadline = time.now.addingTimeInterval(2 * 3600)

        await model.setSleepDisabled(true)
        await time.waitForSleeper()

        #expect(model.restoreDeadline == deadline)
        #expect(time.sleeperCount == 1)

        // A refresh that keeps the lid closed keeps the deadline.
        time.advance(by: .seconds(600))
        await model.refresh()
        #expect(model.restoreDeadline == deadline)
    }

    @Test func theRawValuesAreStable() {
        #expect(BlockDuration.allCases.map(\.rawValue) == [
            "untilTurnedOff", "thirtyMinutes", "oneHour", "twoHours", "fourHours", "eightHours",
        ])
    }

    @Test(arguments: [
        (BlockDuration.untilTurnedOff, nil),
        (.thirtyMinutes, Duration.seconds(1800)),
        (.oneHour, .seconds(3600)),
        (.twoHours, .seconds(7200)),
        (.fourHours, .seconds(14400)),
        (.eightHours, .seconds(28800)),
    ])
    func theChoicesCarryTheirInterval(duration: BlockDuration, interval: Duration?) {
        #expect(duration.interval == interval)
        #expect(BlockDuration.allCases.contains(duration))
    }
}

/// The durations the model handed over to be stored.
@MainActor
private final class SavedDurations {
    private(set) var values: [BlockDuration] = []

    func save(_ value: BlockDuration) { values.append(value) }
}
