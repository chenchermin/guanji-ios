import SwiftUI

// MARK: - 新东方美学主题
extension Color {
    static let paper     = Color(hex: "FAF7F0") // 宣纸米
    static let paper2    = Color(hex: "F3EDE1")
    static let ink       = Color(hex: "2C2825") // 墨
    static let ink2      = Color(hex: "5C534C")
    static let ink3      = Color(hex: "8B8178")
    static let cinnabar  = Color(hex: "9E322C") // 朱砂
    static let cinnabar2 = Color(hex: "B8513F")
    static let gold      = Color(hex: "C09A56") // 鎏金
    static let jade      = Color(hex: "4E7A6B") // 青玉
    static let purple    = Color(hex: "6B5B95")
    static let cardBg    = Color.white

    init(hex: String) {
        let h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// 分析中文字体
extension Font {
    static func song(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

// 全局卡片样式
struct SoftCard: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.cardBg)
            .cornerRadius(16)
            .shadow(color: Color.ink.opacity(0.07), radius: 8, x: 0, y: 3)
    }
}

extension View {
    func softCard(padding: CGFloat = 16) -> some View {
        modifier(SoftCard(padding: padding))
    }
}
