import XCTest
import TelegramCore

final class BYHiddenAccountPINCheckTests: XCTestCase {
    private let a = AccountRecordId(rawValue: 1)
    private let b = AccountRecordId(rawValue: 2)
    private let h = AccountRecordId(rawValue: 3)

    func testLateResultAfterReturnToOrdinary() throws {
        let ids = [a, b, h]
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [h])
        let check = try XCTUnwrap(gate.beginCheck())
        let back = try XCTUnwrap(gate.beginAfterVerification(.ordinary, accounts: ids, current: b))
        XCTAssertNil(gate.finishCheck(check, access: .hidden(h), accounts: ids, current: b))
        XCTAssertTrue(gate.confirm(back, foreground: b, accounts: ids))
        XCTAssertEqual(gate.visibleAccounts(ids), [a, b])
    }

    func testFailedPINAndStaleResultDoNotChangeView() throws {
        let ids = [a, h]
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [h])
        let initial = try XCTUnwrap(gate.beginAfterVerification(.ordinary, accounts: ids, current: a))
        XCTAssertTrue(gate.confirm(initial, foreground: a, accounts: ids))
        let stale = try XCTUnwrap(gate.beginCheck())
        let fresh = try XCTUnwrap(gate.beginCheck())
        XCTAssertNil(gate.finishCheck(stale, access: .hidden(h), accounts: ids, current: a))
        XCTAssertNil(gate.finishCheck(fresh, access: nil, accounts: ids, current: a))
        XCTAssertNil(gate.finishCheck(fresh, access: .hidden(h), accounts: ids, current: a))
        XCTAssertEqual(gate.visibleAccounts(ids), [a])
    }

    func testReturnFromHiddenUsesLastOrdinary() throws {
        let ids = [a, b, h]
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [h])
        let check = try XCTUnwrap(gate.beginCheck())
        let enter = try XCTUnwrap(gate.finishCheck(check, access: .hidden(h), accounts: ids, current: b))
        XCTAssertTrue(gate.confirm(enter, foreground: h, accounts: ids))
        XCTAssertEqual(gate.visibleAccounts(ids), [h])
        let back = try XCTUnwrap(gate.beginAfterVerification(.ordinary, accounts: ids, current: h))
        XCTAssertEqual(back.target, b)
        XCTAssertEqual(gate.visibleAccounts(ids), [])
        XCTAssertTrue(gate.confirm(back, foreground: b, accounts: ids))
        XCTAssertEqual(gate.visibleAccounts(ids), [a, b])
    }
}
