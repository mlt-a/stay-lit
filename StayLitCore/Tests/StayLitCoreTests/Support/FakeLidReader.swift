@testable import StayLitCore

/// A lid the test opens and closes by hand.
final class FakeLidReader: LidReading, Sendable {
    private let closed: LockedValue<Bool>

    let hasLid: Bool

    init(isClosed: Bool = false, hasLid: Bool = true) {
        closed = LockedValue(isClosed)
        self.hasLid = hasLid
    }

    var isClosed: Bool {
        get { closed.value }
        set { closed.value = newValue }
    }

    func isLidClosed() -> Bool { isClosed }
}
