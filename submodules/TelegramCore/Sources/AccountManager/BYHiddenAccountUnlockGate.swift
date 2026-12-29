import Foundation

/// Hold this on the account coordinator's serial executor. Not a credential verifier.
public struct BYHiddenAccountUnlockGate {
    public struct Attempt: Equatable {
        fileprivate let token: UUID
        public let target: AccountRecordId
    }

    private var session = BYHiddenAccountSession()
    private var pending: Attempt?
    private var unlocked = false

    public init() {}

    public mutating func configure(hidden: Set<AccountRecordId>?) {
        self.lock()
        self.session.configure(hidden: hidden)
    }

    public mutating func lock() {
        self.pending = nil
        self.unlocked = false
        self.session.lock()
    }

    /// Call only after credential verification. Keep the existing cover in place.
    public mutating func beginAfterVerification(_ access: BYHiddenAccountSession.VerifiedAccess, accounts: [AccountRecordId], current: AccountRecordId?) -> Attempt? {
        self.lock()
        guard let target = self.session.activate(access, accounts: accounts, current: current) else { return nil }
        let attempt = Attempt(token: UUID(), target: target)
        self.pending = attempt
        return attempt
    }

    /// Pass the actual account of the ready foreground UI, not the requested account ID.
    /// A callback from a cancelled or superseded attempt cannot release the cover.
    public mutating func confirm(_ attempt: Attempt, foreground: AccountRecordId?, accounts: [AccountRecordId]) -> Bool {
        guard self.pending == attempt else { return false }
        guard foreground == attempt.target, self.session.visibleAccounts(accounts).contains(attempt.target) else {
            self.lock()
            return false
        }
        self.pending = nil
        self.unlocked = true
        return true
    }

    /// Pass the complete live list on every account update, including while locked.
    public mutating func visibleAccounts(_ accounts: [AccountRecordId]) -> [AccountRecordId] {
        if let pending = self.pending {
            if !accounts.contains(pending.target) {
                self.lock()
            }
            return []
        }
        guard self.unlocked else { return [] }
        let visible = self.session.visibleAccounts(accounts)
        if visible.isEmpty {
            self.lock()
        }
        return visible
    }
}
