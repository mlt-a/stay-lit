import IOKit

/// Tells whether the lid of the Mac is closed. The app target composes the real implementation,
/// tests use a double.
public protocol LidReading: Sendable {
    /// `false` on a Mac without a lid, which never closes: it cannot start a lid countdown.
    var hasLid: Bool { get }

    /// Read from the system every time.
    func isLidClosed() -> Bool
}

extension LidReading {
    public var hasLid: Bool { true }
}

/// Reads `AppleClamshellState` on `IOPMrootDomain`. A Mac without a lid has no such property.
public struct IOKitLidReader: LidReading {
    public init() {}

    // Not cached: a missed read at launch must not mark a MacBook as lid-less for the whole run.
    public var hasLid: Bool { Self.clamshellState() != nil }

    public func isLidClosed() -> Bool {
        Self.clamshellState() ?? false
    }

    private static func clamshellState() -> Bool? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }
        // "Create" in the name: the value comes back retained, and we own it.
        let value = IORegistryEntryCreateCFProperty(
            service,
            "AppleClamshellState" as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue()
        return value as? Bool
    }
}
