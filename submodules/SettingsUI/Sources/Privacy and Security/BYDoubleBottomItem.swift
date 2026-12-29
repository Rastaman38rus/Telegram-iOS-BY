import UIKit
import Display
import ItemListUI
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

    static func make(presentationData: ItemListPresentationData, sectionId: ItemListSectionId, title: String = "Двойное дно", value: String, open: @escaping () -> Void) -> ItemListDisclosureItem {
        return ItemListDisclosureItem(presentationData: presentationData, icon: icon, title: title, label: value, sectionId: sectionId, style: .blocks, action: open)
    }
}
