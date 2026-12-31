import Foundation

/// Only opaque credential references are stored here. Never store a passcode or an unlock grant.
public struct BYHiddenAccountSettings: Equatable {
    private struct Entry: Codable {
        let account: Int64
        let credential: UUID
    }

    private struct Payload: Codable {
        let version: Int
        let entries: [Entry]
    }

    private var references: [AccountRecordId: UUID] = [:]
    public var hiddenAccounts: Set<AccountRecordId> { Set(references.keys) }

    public func credentialId(for account: AccountRecordId) -> UUID? {
        return references[account]
    }

    /// Missing data means unconfigured. Invalid data must never become an empty allow-list.
    public init?(data: Data?) {
        guard let data else { return }
        guard let payload = try? JSONDecoder().decode(Payload.self, from: data),
              payload.version == 1, !payload.entries.isEmpty else { return nil }
        var used = Set<UUID>()
        for entry in payload.entries {
            let id = AccountRecordId(rawValue: entry.account)
            guard references[id] == nil, used.insert(entry.credential).inserted else { return nil }
            references[id] = entry.credential
        }
    }

    private func encode() -> Data? {
        let entries = references.sorted { $0.key < $1.key }.map { Entry(account: $0.key.int64, credential: $0.value) }
        return try? JSONEncoder().encode(Payload(version: 1, entries: entries))
    }

    /// Keep a ticket only for the lifetime of the setup screen.
    public struct Setup: Equatable {
        fileprivate let login: UUID
        fileprivate let account: AccountRecordId
        fileprivate let mainCredential: UUID
    }

    public func beginSetup(window: BYActivationWindow, current: AccountRecordId, active: Set<AccountRecordId>, mainCredential: UUID?, at now: UInt64 = BYActivationWindow.now()) -> Setup? {
        guard let mainCredential, !references.values.contains(mainCredential),
              window.step(current: current, active: active, hidden: hiddenAccounts, hasMainPasscode: true, at: now) == .setHiddenPasscode else { return nil }
        return Setup(login: window.loginId, account: current, mainCredential: mainCredential)
    }

    /// The caller must first create and verify a distinct credential in secure storage.
    func adding(_ setup: Setup, credential: UUID, window: BYActivationWindow, current: AccountRecordId, active: Set<AccountRecordId>, mainCredential: UUID?, at now: UInt64 = BYActivationWindow.now()) -> Data? {
        guard beginSetup(window: window, current: current, active: active, mainCredential: mainCredential, at: now) == setup,
              credential != mainCredential, !references.values.contains(credential) else { return nil }
        var updated = self
        updated.references[current] = credential
        return updated.encode()
    }
}
