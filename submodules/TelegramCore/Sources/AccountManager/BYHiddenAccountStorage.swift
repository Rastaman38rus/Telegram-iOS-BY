import Foundation
import Postbox
import SwiftSignalKit

private struct BYAccountSnapshot {
    let current: AccountRecordId
    let active: Set<AccountRecordId>
    let main: UUID
    let settings: BYHiddenAccountSettings

    init?(_ transaction: AccountManagerModifier<TelegramAccountManagerTypes>) {
        guard let current = transaction.getCurrent()?.0,
              case let .secured(id, _) = transaction.getAccessChallengeData(),
              let main = UUID(uuidString: id),
              let settings = BYHiddenAccountSettings(data: transaction.getSharedData(SharedDataKeys.byHiddenAccounts)?.data) else { return nil }
        self.current = current
        self.main = main
        self.settings = settings
        self.active = Set(transaction.getRecords().compactMap { record in
            guard record.temporarySessionId == nil else { return nil }
            for attribute in record.attributes {
                if case .loggedOut = attribute { return nil }
            }
            return record.id
        })
    }
}

public extension AccountManager where Types == TelegramAccountManagerTypes {
    /// A nil result indicates unavailable or corrupt data, not an empty list.
    func byHiddenAccountSettings() -> Signal<BYHiddenAccountSettings?, NoError> {
        return self.transaction { transaction in
            BYHiddenAccountSettings(data: transaction.getSharedData(SharedDataKeys.byHiddenAccounts)?.data)
        }
    }

    func byBeginHiddenAccountSetup() -> Signal<BYHiddenAccountSettings.Setup?, NoError> {
        return self.transaction { transaction in
            guard let state = BYAccountSnapshot(transaction),
                  let window = BYActivationWindowStore.shared.snapshot() else { return nil }
            return state.settings.beginSetup(window: window, current: state.current, active: state.active, mainCredential: state.main)
        }
    }

    /// Call only after verifying a new, distinct passcode in secure storage.
    /// On rejection, the caller must discard its newly created, unreferenced credential.
    func bySaveHiddenAccount(_ setup: BYHiddenAccountSettings.Setup, credential: UUID) -> Signal<Bool, NoError> {
        return self.transaction { transaction in
            guard let state = BYAccountSnapshot(transaction),
                  let window = BYActivationWindowStore.shared.snapshot(),
                  let data = state.settings.adding(setup, credential: credential, window: window, current: state.current, active: state.active, mainCredential: state.main) else { return false }
            transaction.updateSharedData(SharedDataKeys.byHiddenAccounts, { _ in PreferencesEntry(data: data) })
            return true
        }
    }
}
