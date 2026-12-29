import XCTest
import TelegramCore

final class BYActivationWindowTests: XCTestCase {
    func testDeadline() {
        let a = AccountRecordId(rawValue: 1)
        let start = ContinuousClock.now
        let window = BYActivationWindow(authorized: a, at: start)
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
}
