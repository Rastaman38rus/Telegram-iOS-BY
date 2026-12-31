import Foundation
import SwiftSignalKit

public final class BYActivationWindowStore: @unchecked Sendable {
    public static let shared = BYActivationWindowStore()
    private let lock = NSLock()
    private var window: BYActivationWindow?
    private let changes = ValuePromise<Int>(0)
    private var revision = 0

    init() {}

    func didAuthorize(_ account: AccountRecordId?) {
        lock.lock()
        window = account.map { BYActivationWindow(authorized: $0) }
        revision &+= 1
        let value = revision
        lock.unlock()
        changes.set(value)
    }

    /// Switching away and back must not revive an outstanding setup ticket.
    func didLeave(_ account: AccountRecordId) {
        lock.lock()
        guard window?.account == account else {
            lock.unlock()
            return
        }
        window = nil
        revision &+= 1
        let value = revision
        lock.unlock()
        changes.set(value)
    }

    func snapshot() -> BYActivationWindow? {
        lock.lock()
        defer { lock.unlock() }
        return window
    }

    public func secondsLeft(for id: AccountRecordId) -> Int {
        return snapshot()?.secondsLeft(for: id) ?? 0
    }

    public func step(current: AccountRecordId, active: Set<AccountRecordId>, hidden: Set<AccountRecordId>?, hasMainPasscode: Bool) -> BYActivationWindow.Step {
        return snapshot()?.step(current: current, active: active, hidden: hidden, hasMainPasscode: hasMainPasscode) ?? .unavailable
    }

    public func countdown(for id: AccountRecordId) -> Signal<Int, NoError> {
        return changes.get()
        |> deliverOnMainQueue
        |> mapToSignal { [self] _ -> Signal<Int, NoError> in
            return Signal { subscriber in
                let tick = { () -> Bool in
                    let left = self.secondsLeft(for: id)
                    subscriber.putNext(left)
                    if left == 0 { subscriber.putCompletion() }
                    return left > 0
                }
                guard tick() else { return EmptyDisposable }
                let timer = Foundation.Timer(timeInterval: 1, repeats: true) { timer in
                    if !tick() { timer.invalidate() }
                }
                RunLoop.main.add(timer, forMode: .common)
                return ActionDisposable {
                    DispatchQueue.main.async { timer.invalidate() }
                }
            }
        }
        |> distinctUntilChanged
    }
}
