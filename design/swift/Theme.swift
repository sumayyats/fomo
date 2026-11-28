import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Color {
    private static func adaptive(_ light: UInt, _ dark: UInt) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
    static let fomoBackground = adaptive(0xF6F6FA, 0x111113)
    static let fomoCard = adaptive(0xFFFFFF, 0x1B1B1F)
    static let fomoText = adaptive(0x26233F, 0xF1F0F7)
    static let fomoMuted = adaptive(0x55526B, 0xA5A3B5)
    static let fomoBrand = adaptive(0x3B3764, 0x6C63B5)
    static let fomoAccent = adaptive(0x6C63B5, 0xA59DE8)
    static let fomoBorder = adaptive(0xE4E3EC, 0x2C2C33)
    static let fomoSage = Color(UIColor(hex: 0xDFE3B0))
    static let fomoBlue = Color(UIColor(hex: 0xCAD8EF))
    static let fomoBlush = Color(UIColor(hex: 0xF3D5CD))
    static let fomoLilac = Color(UIColor(hex: 0xD9D6F5))
    static let fomoClay = Color(UIColor(hex: 0xDE9C89))
    static let fomoOlive = Color(UIColor(hex: 0xA9B866))
}
