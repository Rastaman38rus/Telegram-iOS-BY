import XCTest
import TelegramCore

final class BYHiddenAccountSessionTests: XCTestCase {
    func testSwitchAndLock() {
        let a = AccountRecordId(rawValue: 1), b = AccountRecordId(rawValue: 2), c = AccountRecordId(rawValue: 3)
        let ids = [a, b, c]
        var session = BYHiddenAccountSession()
        XCTAssertNil(session.activate(.ordinary, accounts: ids, current: a))
        session.configure(hidden: [b, c])
        XCTAssertEqual(session.activate(.hidden(b), accounts: ids, current: a), b)
        XCTAssertEqual(session.visibleAccounts(ids), [b])
        XCTAssertEqual(session.activate(.ordinary, accounts: ids, current: b), a)
        XCTAssertEqual(session.visibleAccounts(ids), [a])
        session.lock()
        XCTAssertEqual(session.visibleAccounts(ids), [])
        XCTAssertNil(session.activate(.hidden(a), accounts: ids, current: a))
        XCTAssertNil(session.activate(.hidden(b), accounts: [a], current: a))
        XCTAssertNil(session.activate(.ordinary, accounts: [b, c], current: b))
        XCTAssertEqual(session.activate(.hidden(c), accounts: ids, current: a), c)
        XCTAssertEqual(session.visibleAccounts(ids), [c])
        session.configure(hidden: nil)
        XCTAssertEqual(session.visibleAccounts(ids), [])
    }

    func testReappearingAccountRequiresFreshVerification() {
        let ordinary = AccountRecordId(rawValue: 1)
        let hidden = AccountRecordId(rawValue: 2)
        let ids = [ordinary, hidden]
        var session = BYHiddenAccountSession()
        session.configure(hidden: [hidden])
        XCTAssertEqual(session.activate(.hidden(hidden), accounts: ids, current: ordinary), hidden)
        XCTAssertEqual(session.visibleAccounts(ids), [hidden])
        XCTAssertEqual(session.visibleAccounts([ordinary]), [])
        XCTAssertEqual(session.visibleAccounts(ids), [])
        XCTAssertEqual(session.activate(.hidden(hidden), accounts: ids, current: ordinary), hidden)
        XCTAssertEqual(session.visibleAccounts(ids), [hidden])
    }

    func testRemovedLastOrdinaryFallsBackToAvailableAccount() {
        let a = AccountRecordId(rawValue: 1), b = AccountRecordId(rawValue: 2), h = AccountRecordId(rawValue: 3)
        var session = BYHiddenAccountSession()
        session.configure(hidden: [h])
        XCTAssertEqual(session.activate(.hidden(h), accounts: [a, b, h], current: b), h)
        XCTAssertEqual(session.activate(.ordinary, accounts: [h, a], current: h), a)
        XCTAssertEqual(session.visibleAccounts([h, a]), [a])
    }
}
