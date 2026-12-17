import SwiftUI

// MARK: - 新东方美学主题 · 浅色「宣纸」/ 深色「夜读」双模自适应
// 色彩通过 UIColor 动态提供者随系统外观实时切换，无需手动监听 colorScheme。
extension Color {

    /// 按浅/深两套十六进制生成自适应颜色
    static func adaptive(light: String, dark: String) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    // 纸墨底色
    static let paper     = Color.adaptive(light: "FAF7F0", dark: "191714") // 宣纸米 / 夜墨
    static let paper2    = Color.adaptive(light: "F1EADC", dark: "24201C")
    // 墨色文字（越深越亮，反转）
    static let ink       = Color.adaptive(light: "2C2825", dark: "EDE4D4")
    static let ink2      = Color.adaptive(light: "5C534C", dark: "BDB2A2")
    static let ink3      = Color.adaptive(light: "8B8178", dark: "8A8074")
    // 朱砂（夜读模式提亮以维持对比度）
    static let cinnabar  = Color.adaptive(light: "9E322C", dark: "D9584B")
    static let cinnabar2 = Color.adaptive(light: "B8513F", dark: "E27159")
    // 鎏金 / 青玉 / 黛紫
    static let gold      = Color.adaptive(light: "B08A45", dark: "D8B470")
    static let jade      = Color.adaptive(light: "4E7A6B", dark: "79B09A")
    static let purple    = Color.adaptive(light: "6B5B95", dark: "A596CE")
    // 卡片底（浅色纯白 / 深色暖褐）
    static let cardBg    = Color.adaptive(light: "FFFFFF", dark: "2B2622")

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

extension UIColor {
    convenience init(hex: String) {
        let h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - 宋体字体系统
// 中文标题用宋体（Songti SC / STSong），匹配东方气质；按字重挑选最接近的字形并回退。
extension Font {
    static func song(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let candidates: [String]
        switch weight {
        case .black, .heavy:      candidates = ["SongtiSC-Black", "STSong"]
        case .bold:               candidates = ["SongtiSC-Bold", "STSong"]
        case .semibold, .medium:  candidates = ["SongtiSC-Medium", "SongtiSC-Bold", "STSong"]
        case .light, .thin:       candidates = ["SongtiSC-Light", "STSong"]
        default:                  candidates = ["SongtiSC-Regular", "STSong"]
        }
        for name in candidates where UIFont(name: name, size: size) != nil {
            return Font.custom(name, size: size)
        }
        return .system(size: size, weight: weight, design: .serif)
    }

    /// 正文宋体（可选字重），供 Markdown / 长文使用
    static func songBody(_ size: CGFloat = 16, weight: Font.Weight = .regular) -> Font {
        song(size, weight: weight)
    }
}

// MARK: - 全局卡片样式
struct SoftCard: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .glassCard(cornerRadius: 16)
    }
}

extension View {
    func softCard(padding: CGFloat = 16) -> some View {
        modifier(SoftCard(padding: padding))
    }
}
