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
        XCTAssertEqual(session.visibleAccounts(ids), [a, b])
        XCTAssertEqual(session.visibleAccounts([a, c]), [])
        XCTAssertEqual(session.activate(.ordinary, accounts: ids, current: b), a)
        XCTAssertEqual(session.visibleAccounts(ids), [a])
        session.lock()
        XCTAssertEqual(session.visibleAccounts(ids), [])
        XCTAssertNil(session.activate(.hidden(a), accounts: ids, current: a))
        XCTAssertNil(session.activate(.hidden(b), accounts: [a], current: a))
        XCTAssertNil(session.activate(.ordinary, accounts: [b, c], current: b))
        XCTAssertEqual(session.activate(.hidden(c), accounts: ids, current: a), c)
        session.configure(hidden: nil)
        XCTAssertEqual(session.visibleAccounts(ids), [])
    }
}
