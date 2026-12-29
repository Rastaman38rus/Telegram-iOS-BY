import Foundation

/// Use on the account coordinator's serial executor. Not a credential verifier.
public struct BYHiddenAccountUnlockGate {
    public struct Check: Equatable {
        fileprivate let token: UUID
    }
    public struct Attempt: Equatable {
        fileprivate let token: UUID
        public let target: AccountRecordId
    }

    private var session = BYHiddenAccountSession()
    private var check: Check?
    private var pending: Attempt?
    private var unlocked = false

    public init() {}

    public mutating func configure(hidden: Set<AccountRecordId>?) {
        self.lock()
        self.session.configure(hidden: hidden)
    }

    public mutating func lock() {
        self.check = nil
        self.pending = nil
        self.unlocked = false
        self.session.lock()
    }

    /// Start before async PIN verification. A failed PIN leaves the current view intact.
    public mutating func beginCheck() -> Check? {
        guard self.pending == nil else { return nil }
        let check = Check(token: UUID())
        self.check = check
        return check
    }

    public mutating func cancelCheck(_ check: Check) {
        if self.check == check { self.check = nil }
    }

    /// Keep the cover in place until the target UI is confirmed.
    public mutating func finishCheck(_ check: Check, access: BYHiddenAccountSession.VerifiedAccess?, accounts: [AccountRecordId], current: AccountRecordId?) -> Attempt? {
        guard self.check == check else { return nil }
        self.check = nil
        guard let access = access else { return nil }
        return self.beginAfterVerification(access, accounts: accounts, current: current)
    }

    /// Synchronous transitions only, e.g. automatic return to ordinary accounts.
    public mutating func beginAfterVerification(_ access: BYHiddenAccountSession.VerifiedAccess, accounts: [AccountRecordId], current: AccountRecordId?) -> Attempt? {
        self.lock()
        guard let target = self.session.activate(access, accounts: accounts, current: current) else { return nil }
        let attempt = Attempt(token: UUID(), target: target)
        self.pending = attempt
        return attempt
    }

    /// Pass the actual account of the ready foreground UI, not the requested ID.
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

    /// Filter a full coordinator snapshot before loading peers or unread counts.
    public mutating func visibleSnapshot<Context>(primaryId: AccountRecordId?, accounts: [(AccountRecordId, Context, Int32)]) -> (primary: Context?, accounts: [(AccountRecordId, Context, Int32)]) {
        let allowed = Set(self.visibleAccounts(accounts.map { $0.0 }))
        let filtered = accounts.filter { allowed.contains($0.0) }
        return (filtered.first(where: { $0.0 == primaryId })?.1, filtered)
    }

    /// Pass the complete live list on every account update, including while locked.
    public mutating func visibleAccounts(_ accounts: [AccountRecordId]) -> [AccountRecordId] {
        if let pending = self.pending {
            if !accounts.contains(pending.target) { self.lock() }
            return []
        }
        guard self.unlocked else { return [] }
        let visible = self.session.visibleAccounts(accounts)
        if visible.isEmpty { self.lock() }
        return visible
    }
}
