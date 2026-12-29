import XCTest
import TelegramCore

@available(iOS 16.0, macOS 13.0, *)
final class BYActivationWindowTests: XCTestCase {
    func testDeadline() {
        let a = AccountRecordId(rawValue: 1)
        let start = ContinuousClock.now
        let window = BYActivationWindow(authorized: a, at: start)
        XCTAssertEqual(window.secondsLeft(for: a, at: start - .milliseconds(1)), 0)
        XCTAssertEqual(window.secondsLeft(for: a, at: start), 60)
        XCTAssertEqual(window.secondsLeft(for: a, at: start + .milliseconds(59999)), 1)
        XCTAssertEqual(window.secondsLeft(for: a, at: start + .seconds(60)), 0)
        XCTAssertEqual(window.secondsLeft(for: AccountRecordId(rawValue: 2), at: start), 0)
    }

    func testSetup() {
        let a = AccountRecordId(rawValue: 1), b = AccountRecordId(rawValue: 2)
        let now = ContinuousClock.now
        let window = BYActivationWindow(authorized: a, at: now)
        func step(_ hidden: Set<AccountRecordId>?, _ code: Bool) -> BYActivationWindow.Step {
            window.step(current: a, active: [a,b], hidden: hidden, hasMainPasscode: code, at: now)
        }
        XCTAssertEqual(step(nil, true), .unavailable)
        XCTAssertEqual(step([a], true), .unavailable)
        XCTAssertEqual(step([b], true), .addOrdinaryAccount)
        XCTAssertEqual(step([], false), .setMainPasscode)
        XCTAssertEqual(step([], true), .setHiddenPasscode)
    }

    func testRevalidationAfterSetup() {
        let a = AccountRecordId(rawValue: 1), b = AccountRecordId(rawValue: 2)
        let start = ContinuousClock.now
        let window = BYActivationWindow(authorized: a, at: start)
        func check(_ active: Set<AccountRecordId>, _ seconds: Int) -> BYActivationWindow.Step {
            window.step(current: a, active: active, hidden: [], hasMainPasscode: true, at: start + .seconds(seconds))
        }
        XCTAssertEqual(check([a, b], 59), .setHiddenPasscode)
        XCTAssertEqual(check([b], 59), .unavailable)
        XCTAssertEqual(check([a, b], 60), .unavailable)
    }
}
