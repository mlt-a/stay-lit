import Foundation

/// The timing rule of the agents guard. The model feeds it the activity at every refresh and
/// asks whether it is time to act.
public struct AgentsGuardTracker: Sendable, Equatable {
    /// A session is blocked on a question: give the user time to answer.
    public static let waitingDelay: TimeInterval = 600

    private enum State: Sendable, Equatable {
        /// No work seen yet since the sleep block began: blocking sleep for another reason
        /// must not trigger the guard.
        case unarmed
        case working
        /// Nothing works since `since`; `waiting` when a session is blocked on a question.
        case stopped(since: Date, waiting: Bool)
    }

    private var state = State.unarmed

    public init() {}

    public mutating func record(_ activity: AgentActivity, at date: Date) {
        let waiting = activity == .waiting
        switch (activity, state) {
        case (.working, _):
            state = .working
        case (_, .unarmed):
            break
        case (_, .working):
            state = .stopped(since: date, waiting: waiting)
        case (_, .stopped(let since, _)):
            state = .stopped(since: since, waiting: waiting)
        }
    }

    public mutating func reset() {
        state = .unarmed
    }

    /// `delay` is the user's choice. A waiting session gets `waitingDelay` if that is longer.
    public func isDue(at date: Date, delay: AgentsDoneDelay) -> Bool {
        guard case .stopped(let since, let waiting) = state else { return false }
        return date.timeIntervalSince(since) >= (waiting ? max(Self.waitingDelay, delay.interval) : delay.interval)
    }
}
