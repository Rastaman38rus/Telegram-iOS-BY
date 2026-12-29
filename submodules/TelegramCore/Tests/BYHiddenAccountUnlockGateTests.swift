import XCTest
import TelegramCore

final class BYHiddenAccountUnlockGateTests: XCTestCase {
    private let ordinary = AccountRecordId(rawValue: 1)
    private let hidden = AccountRecordId(rawValue: 2)

    func testHiddenAttributeRoundTrip() throws {
        let record = AccountRecord<TelegramAccountManagerTypes.Attribute>(id: hidden, attributes: [.byHidden], temporarySessionId: nil)
        let data = try JSONEncoder().encode(record)
        let decoded = try JSONDecoder().decode(AccountRecord<TelegramAccountManagerTypes.Attribute>.self, from: data)
        XCTAssertEqual(decoded, record)
    }

    func testSnapshotDoesNotExposeStalePrimary() throws {
        let rows: [(AccountRecordId, String, Int32)] = [(ordinary, "public", 0), (hidden, "private", 1)]
        let ids = rows.map { $0.0 }
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [hidden])
        let attempt = try XCTUnwrap(gate.beginAfterVerification(.hidden(hidden), accounts: ids, current: ordinary))
        XCTAssertTrue(gate.visibleSnapshot(primaryId: ordinary, accounts: rows).accounts.isEmpty)
        XCTAssertTrue(gate.confirm(attempt, foreground: hidden, accounts: ids))
        let snapshot = gate.visibleSnapshot(primaryId: ordinary, accounts: rows)
        XCTAssertNil(snapshot.primary)
        XCTAssertEqual(snapshot.accounts.map { $0.1 }, ["private"])
        gate.lock()
        let locked = gate.visibleSnapshot(primaryId: hidden, accounts: rows)
        XCTAssertNil(locked.primary)
        XCTAssertTrue(locked.accounts.isEmpty)
    }

    func testWaitsForReadyAccount() throws {
        let ids = [self.ordinary, self.hidden]
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [self.hidden])
        let wrong = try XCTUnwrap(gate.beginAfterVerification(.hidden(self.hidden), accounts: ids, current: self.ordinary))
        XCTAssertEqual(gate.visibleAccounts(ids), [])
        XCTAssertFalse(gate.confirm(wrong, foreground: self.ordinary, accounts: ids))
        XCTAssertFalse(gate.confirm(wrong, foreground: self.hidden, accounts: ids))
        let right = try XCTUnwrap(gate.beginAfterVerification(.hidden(self.hidden), accounts: ids, current: self.ordinary))
        XCTAssertEqual(right.target, self.hidden)
        XCTAssertTrue(gate.confirm(right, foreground: self.hidden, accounts: ids))
        XCTAssertEqual(gate.visibleAccounts(ids), [self.hidden])
    }

    func testSupersededAttemptCannotReleaseCover() throws {
        let ids = [self.ordinary, self.hidden]
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [self.hidden])
        let old = try XCTUnwrap(gate.beginAfterVerification(.hidden(self.hidden), accounts: ids, current: self.ordinary))
        gate.lock()
        let new = try XCTUnwrap(gate.beginAfterVerification(.hidden(self.hidden), accounts: ids, current: self.ordinary))
        XCTAssertFalse(gate.confirm(old, foreground: self.hidden, accounts: ids))
        XCTAssertEqual(gate.visibleAccounts(ids), [])
        XCTAssertTrue(gate.confirm(new, foreground: self.hidden, accounts: ids))
    }

    func testRemovingTargetCancelsPendingAttempt() throws {
        let ids = [self.ordinary, self.hidden]
        var gate = BYHiddenAccountUnlockGate()
        gate.configure(hidden: [self.hidden])
        let attempt = try XCTUnwrap(gate.beginAfterVerification(.hidden(self.hidden), accounts: ids, current: self.ordinary))
        XCTAssertEqual(gate.visibleAccounts([self.ordinary]), [])
        XCTAssertFalse(gate.confirm(attempt, foreground: self.hidden, accounts: ids))
        XCTAssertEqual(gate.visibleAccounts(ids), [])
    }
}
