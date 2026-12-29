import Foundation
#if canImport(Darwin)
import Darwin
#endif

/// Create only on successful new login, never when restoring a saved session.
public struct BYActivationWindow {
    public static func now() -> UInt64 {
        #if canImport(Darwin)
        return clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)
        #else
        return DispatchTime.now().uptimeNanoseconds
        #endif
    }

    public enum Step: Equatable {
        case unavailable
        case addOrdinaryAccount
        case setMainPasscode
        case setHiddenPasscode
    }

    let loginId = UUID()
    public let account: AccountRecordId
    private let start: UInt64

    public init(authorized account: AccountRecordId, at start: UInt64 = BYActivationWindow.now()) {
        self.account = account
        self.start = start
    }

    public func secondsLeft(for current: AccountRecordId, at now: UInt64 = BYActivationWindow.now()) -> Int {
        guard current == account, now >= start else { return 0 }
        let elapsed = now - start
        guard elapsed < 60_000_000_000 else { return 0 }
        return 60 - Int(elapsed / 1_000_000_000)
    }

    /// Recheck before committing, including after any asynchronous setup.
    public func step(current: AccountRecordId, active: Set<AccountRecordId>, hidden: Set<AccountRecordId>?, hasMainPasscode: Bool, at now: UInt64 = BYActivationWindow.now()) -> Step {
        guard secondsLeft(for: current, at: now) > 0, let hidden,
              active.contains(current), !hidden.contains(current) else { return .unavailable }
        guard active.contains(where: { $0 != current && !hidden.contains($0) }) else {
            return .addOrdinaryAccount
        }
        return hasMainPasscode ? .setHiddenPasscode : .setMainPasscode
    }
}
