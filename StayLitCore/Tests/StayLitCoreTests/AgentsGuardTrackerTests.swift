import Foundation
import Testing
@testable import StayLitCore

struct AgentsGuardTrackerTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    private func at(_ seconds: TimeInterval) -> Date {
        start.addingTimeInterval(seconds)
    }

    @Test func isNotDueBeforeAnyRecord() {
        #expect(!AgentsGuardTracker().isDue(at: at(10_000), delay: .standard))
    }

    @Test func isNotArmedWithoutWorkSeen() {
        var tracker = AgentsGuardTracker()
        tracker.record(.idle, at: at(0))

        #expect(!tracker.isDue(at: at(10_000), delay: .standard))
    }

    @Test func isNotDueWhileWorking() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.working, at: at(10_000))

        #expect(!tracker.isDue(at: at(10_000), delay: .standard))
    }

    @Test func isDueAfterOneMinuteIdle() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.idle, at: at(10))

        #expect(!tracker.isDue(at: at(69), delay: .standard))
        #expect(tracker.isDue(at: at(70), delay: .standard))
    }

    @Test func waitsTenMinutesWhenASessionIsWaiting() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.waiting, at: at(10))

        #expect(!tracker.isDue(at: at(609), delay: .standard))
        #expect(tracker.isDue(at: at(610), delay: .standard))
    }

    @Test func aShortDelayDoesNotCutTheTenMinutesOfAWaitingSession() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.waiting, at: at(0))

        #expect(!tracker.isDue(at: at(599), delay: .oneMinute))
        #expect(tracker.isDue(at: at(600), delay: .oneMinute))
    }

    @Test func aLongDelayWinsOverTheTenMinutesOfAWaitingSession() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.waiting, at: at(0))

        #expect(!tracker.isDue(at: at(1_799), delay: .thirtyMinutes))
        #expect(tracker.isDue(at: at(1_800), delay: .thirtyMinutes))
    }

    @Test func aWaitingSessionThatEndsCountsFromTheLastWork() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.waiting, at: at(10))
        tracker.record(.idle, at: at(300))

        #expect(tracker.isDue(at: at(300), delay: .standard))
    }

    @Test func workResumingRestartsTheCount() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.idle, at: at(10))
        tracker.record(.working, at: at(50))
        tracker.record(.idle, at: at(60))

        #expect(!tracker.isDue(at: at(119), delay: .standard))
        #expect(tracker.isDue(at: at(120), delay: .standard))
    }

    @Test func resetDisarmsTheTracker() {
        var tracker = AgentsGuardTracker()
        tracker.record(.working, at: at(0))
        tracker.record(.idle, at: at(10))
        tracker.reset()
        tracker.record(.idle, at: at(20))

        #expect(!tracker.isDue(at: at(10_000), delay: .standard))
    }
}
