import Foundation

/// Create only on successful new login, never when restoring a saved session.
@available(iOS 16.0, macOS 13.0, *)
public struct BYActivationWindow {
    public enum Step: Equatable {
        case unavailable
        case addOrdinaryAccount
        case setMainPasscode
        case setHiddenPasscode
    }

    public let account: AccountRecordId
    private let start: ContinuousClock.Instant

    public init(authorized account: AccountRecordId, at start: ContinuousClock.Instant = .now) {
        self.account = account
        self.start = start
    }

    public func secondsLeft(for current: AccountRecordId, at now: ContinuousClock.Instant = .now) -> Int {
        let elapsed = start.duration(to: now)
        guard current == account, elapsed >= .zero, elapsed < .seconds(60) else { return 0 }
        return 60 - Int(elapsed.components.seconds)
    }

    /// Recheck before committing, including after any asynchronous setup.
    public func step(current: AccountRecordId, active: Set<AccountRecordId>, hidden: Set<AccountRecordId>?, hasMainPasscode: Bool, at now: ContinuousClock.Instant = .now) -> Step {
        guard secondsLeft(for: current, at: now) > 0, let hidden,
              active.contains(current), !hidden.contains(current) else { return .unavailable }
        guard active.contains(where: { $0 != current && !hidden.contains($0) }) else {
            return .addOrdinaryAccount
        }
        return hasMainPasscode ? .setHiddenPasscode : .setMainPasscode
    }
}
