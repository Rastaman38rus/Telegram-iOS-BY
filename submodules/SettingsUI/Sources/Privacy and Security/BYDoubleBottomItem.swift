import Foundation
import UIKit
import Display
import ItemListUI
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import PresentationDataUtils

enum BYDoubleBottomItem {
    private static let icon: UIImage = {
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
        guard #available(iOS 16.0, *) else {
            return .single(0)
        }
        return BYActivationWindowStore.shared.countdown(for: accountId)
    }

    @available(iOS 16.0, *)
    struct SetupState {
        let currentAccountId: AccountRecordId
        let activeAccounts: Set<AccountRecordId>
        let hiddenAccounts: Set<AccountRecordId>?
        let hasMainPasscode: Bool
    }

    /// Read live account and passcode state at tap time. Any later write must revalidate separately.
    @available(iOS 16.0, *)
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
