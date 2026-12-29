import XCTest
import TelegramCore

final class BYActivationWindowTests: XCTestCase {
    func testDeadline() {
        let a = AccountRecordId(rawValue: 1)
        let start: UInt64 = 123
        let window = BYActivationWindow(authorized: a, at: start)
        XCTAssertEqual(window.secondsLeft(for: a, at: start - 1), 0)
        XCTAssertEqual(window.secondsLeft(for: a, at: start), 60)
        XCTAssertEqual(window.secondsLeft(for: a, at: start + 1_000_000_000), 59)
        XCTAssertEqual(window.secondsLeft(for: a, at: start + 59_999_999_999), 1)
        XCTAssertEqual(window.secondsLeft(for: a, at: start + 60_000_000_000), 0)
        XCTAssertEqual(window.secondsLeft(for: a, at: .max), 0)
        XCTAssertEqual(window.secondsLeft(for: AccountRecordId(rawValue: 2), at: start), 0)
    }

    func testSetup() {
        let a = AccountRecordId(rawValue: 1), b = AccountRecordId(rawValue: 2)
        let window = BYActivationWindow(authorized: a, at: 0)
        func step(_ hidden: Set<AccountRecordId>?, _ code: Bool) -> BYActivationWindow.Step {
            window.step(current: a, active: [a,b], hidden: hidden, hasMainPasscode: code, at: 0)
        }
        XCTAssertEqual(step(nil, true), .unavailable)
        XCTAssertEqual(step([a], true), .unavailable)
        XCTAssertEqual(step([b], true), .addOrdinaryAccount)
        XCTAssertEqual(step([], false), .setMainPasscode)
        XCTAssertEqual(step([], true), .setHiddenPasscode)
    }

    func testRevalidationAfterSetup() {
        let a = AccountRecordId(rawValue: 1), b = AccountRecordId(rawValue: 2)
        let window = BYActivationWindow(authorized: a, at: 0)
        func check(_ active: Set<AccountRecordId>, _ nanos: UInt64) -> BYActivationWindow.Step {
            window.step(current: a, active: active, hidden: [], hasMainPasscode: true, at: nanos)
        }
        XCTAssertEqual(check([a, b], 59_999_999_999), .setHiddenPasscode)
        XCTAssertEqual(check([b], 59_999_999_999), .unavailable)
        XCTAssertEqual(check([a, b], 60_000_000_000), .unavailable)
    }
}
