/// Session state owned by the account coordinator. Never persist an unlock.
public struct BYHiddenAccountSession {
    public enum VerifiedAccess {
        case ordinary
        case hidden(AccountRecordId)
    }

    private var hidden: Set<AccountRecordId>?
    private var access: VerifiedAccess?

    public init() {}

    /// nil means unavailable, not an empty set. Invalidate previous grants on changes.
    public mutating func configure(hidden: Set<AccountRecordId>?) {
        if self.hidden != hidden {
            self.lock()
            self.hidden = hidden
        }
    }

    public mutating func lock() {
        self.access = nil
    }

    /// Called only after the lock controller has verified the credential.
    public mutating func activate(_ verified: VerifiedAccess, accounts: [AccountRecordId], current: AccountRecordId?) -> AccountRecordId? {
        self.lock()
        guard let hidden = self.hidden else { return nil }
        switch verified {
        case .ordinary:
            let ordinary = accounts.filter { !hidden.contains($0) }
            guard let first = ordinary.first else { return nil }
            self.access = verified
            if let current = current, ordinary.contains(current) { return current }
            return first
        case let .hidden(id):
            guard hidden.contains(id), accounts.contains(id) else { return nil }
            self.access = verified
            return id
        }
    }

    /// Pass the full live account list, not a list already filtered for display.
    public mutating func visibleAccounts(_ accounts: [AccountRecordId]) -> [AccountRecordId] {
        guard let hidden = self.hidden, let access = self.access else { return [] }
        switch access {
        case .ordinary:
            return accounts.filter { !hidden.contains($0) }
        case let .hidden(id):
            guard accounts.contains(id) else {
                self.lock()
                return []
            }
            return accounts.filter { $0 == id || !hidden.contains($0) }
        }
    }
}
