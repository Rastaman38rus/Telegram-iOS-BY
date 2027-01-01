import Foundation
import UIKit
import Display
import ItemListUI
import SwiftSignalKit
import TelegramCore
import AccountContext
import TelegramPresentationData
import PresentationDataUtils

enum BYDoubleBottomItem {
    static let icon: UIImage = {
        let size = CGSize(width: 29, height: 29)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(white: 0.29, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 6).fill()
            let center = CGPoint(x: 14.5, y: 14.5)
            let circle = UIBezierPath(arcCenter: center, radius: 7.5, startAngle: 0, endAngle: 2 * .pi, clockwise: true)
            UIColor.white.setStroke()
            circle.lineWidth = 1.4
            circle.stroke()
            let half = UIBezierPath(arcCenter: center, radius: 7.5, startAngle: .pi * 0.75, endAngle: .pi * 1.75, clockwise: true)
            half.close()
            UIColor.white.setFill()
            half.fill()
        }
    }()

    /// Combine with the controller's list state. Rebuild the list on zero to remove the row.
    static func countdown(for accountId: AccountRecordId) -> Signal<Int, NoError> {
        return BYActivationWindowStore.shared.countdown(for: accountId)
    }

    static func startSetup(context: AccountContext, host: ViewController) {
        context.sharedContext.authorizeWalletAccess(context: context) { [weak host] authorized in
            guard authorized, let host = host else { return }
            DispatchQueue.main.async {
                BYDoubleBottomItem.continueSetup(context: context, host: host)
            }
        }
    }

    private static func continueSetup(context: AccountContext, host: ViewController) {
        let manager = context.sharedContext.accountManager
        let _ = (manager.byBeginHiddenAccountSetup() |> take(1) |> deliverOnMainQueue).start(next: { [weak host] setup in
            guard let host = host else { return }
            let remaining = BYActivationWindowStore.shared.secondsLeft(for: context.account.id)
            guard remaining > 0 else {
                let alert = UIAlertController(title: "Двойное дно", message: "Время активации истекло.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "ОК", style: .default))
                host.present(alert, animated: true, completion: nil)
                return
            }
            guard setup != nil else {
                let alert = UIAlertController(title: "Двойное дно", message: "В разделе «Конфиденциальность» откройте «Код-пароль и Face ID» и установите основной код. Для активации также нужен ещё один обычный аккаунт.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "ОК", style: .default))
                host.present(alert, animated: true, completion: nil)
                return
            }
            let alert = UIAlertController(title: "Активация двойного дна", message: "Для скрытого аккаунта потребуется отдельный код-пароль, отличный от основного. При открытии осталось \(remaining) сек.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Закрыть", style: .cancel))
            host.present(alert, animated: true, completion: nil)
        })
    }

    struct SetupState {
        let currentAccountId: AccountRecordId
        let activeAccounts: Set<AccountRecordId>
        let hiddenAccounts: Set<AccountRecordId>?
        let hasMainPasscode: Bool
    }

    /// Read live account and passcode state at tap time. Any later write must revalidate separately.
    static func make(
        presentationData: ItemListPresentationData,
        sectionId: ItemListSectionId,
        title: String = "Двойное дно",
        accountId: AccountRecordId,
        secondsLeft: Int,
        readSetupState: @escaping () -> SetupState?,
        open: @escaping (BYActivationWindow.Step) -> Void
    ) -> ItemListDisclosureItem? {
        guard secondsLeft > 0 else { return nil }
        let value = String(format: "%02d:%02d", secondsLeft / 60, secondsLeft % 60)
        return ItemListDisclosureItem(presentationData: presentationData, icon: self.icon, title: title, label: value, sectionId: sectionId, style: .blocks, action: {
            guard let state = readSetupState(), state.currentAccountId == accountId else { return }
            let step = BYActivationWindowStore.shared.step(
                current: accountId,
                active: state.activeAccounts,
                hidden: state.hiddenAccounts,
                hasMainPasscode: state.hasMainPasscode
            )
            guard step != .unavailable else { return }
            open(step)
        })
    }
}
