import Foundation
import XCTest
@testable import TelegramCore

final class BYHiddenAccountSettingsTests: XCTestCase {
    private let a = AccountRecordId(rawValue: 1)
    private let b = AccountRecordId(rawValue: 2)
    private let main = UUID()
    private let hidden = UUID()

    func testSaveRechecksLiveState() throws {
        let settings = try XCTUnwrap(BYHiddenAccountSettings(data: nil))
        let window = BYActivationWindow(authorized: a, at: 0)
        let setup = try XCTUnwrap(settings.beginSetup(window: window, current: a, active: [a, b], mainCredential: main, at: 0))
        func save(_ time: UInt64, current: AccountRecordId? = nil, active: Set<AccountRecordId>? = nil, login: BYActivationWindow? = nil, primary: UUID? = nil, credential: UUID? = nil) -> Data? {
            settings.adding(setup, credential: credential ?? hidden, window: login ?? window, current: current ?? a, active: active ?? [a, b], mainCredential: primary ?? main, at: time)
        }
        let data = try XCTUnwrap(save(59_999_999_999))
        let restored = try XCTUnwrap(BYHiddenAccountSettings(data: data))
        XCTAssertEqual(restored.hiddenAccounts, [a])
        XCTAssertEqual(restored.credentialId(for: a), hidden)
        XCTAssertNil(save(60_000_000_000))
        XCTAssertNil(save(1, current: b))
        XCTAssertNil(save(1, active: [a]))
        XCTAssertNil(save(1, active: [b]))
        XCTAssertNil(save(1, primary: UUID()))
        XCTAssertNil(save(1, credential: main))
        XCTAssertNil(save(1, login: BYActivationWindow(authorized: a, at: 0)))
        XCTAssertNil(restored.adding(setup, credential: UUID(), window: window, current: a, active: [a, b], mainCredential: main, at: 1))
    }

    func testInvalidDataDoesNotGrantAccess() {
        XCTAssertEqual(BYHiddenAccountSettings(data: nil)?.hiddenAccounts, [])
        XCTAssertNil(BYHiddenAccountSettings(data: Data()))
        let entry = """
        {"account":1,"credential":"\(hidden.uuidString)"}
        """
        let duplicate = entry.replacingOccurrences(of: "account\":1", with: "account\":2")
        let other = entry.replacingOccurrences(of: hidden.uuidString, with: UUID().uuidString)
        for (version, entries) in [(2, entry), (1, ""), (1, entry + "," + duplicate), (1, entry + "," + other)] {
            let json = """
            {"version":\(version),"entries":[\(entries)]}
            """
            XCTAssertNil(BYHiddenAccountSettings(data: Data(json.utf8)))
        }
    }

    func testMissingMainCredential() throws {
        let settings = try XCTUnwrap(BYHiddenAccountSettings(data: nil))
        let window = BYActivationWindow(authorized: a, at: 0)
        XCTAssertNil(settings.beginSetup(window: window, current: a, active: [a, b], mainCredential: nil, at: 0))
        let setup = try XCTUnwrap(settings.beginSetup(window: window, current: a, active: [a, b], mainCredential: main, at: 0))
        XCTAssertNil(settings.adding(setup, credential: hidden, window: window, current: a, active: [a, b], mainCredential: nil, at: 1))
    }
}
