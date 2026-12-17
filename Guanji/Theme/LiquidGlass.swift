import SwiftUI

// MARK: - 液态玻璃材质适配层（iOS 26+ / Liquid Glass）
// 在 iOS 26/27 上使用 Apple 官方 Liquid Glass（.glassEffect）——真正的折射、高光与随滚动变形。
// 低版本系统自动回退到 ultraThinMaterial + 高光描边，视觉语言保持一致。
// 注意：需使用 Xcode 26+（iOS 26 SDK）编译，才能启用原生液态玻璃分支。

// MARK: 原生玻璃卡片（iOS 26+）
@available(iOS 26, *)
private struct NativeGlassCard: ViewModifier {
    let corner: CGFloat
    let tint: Color?
    let interactive: Bool
    func body(content: Content) -> some View {
        content.glassEffect(
            Glass.regular.tint(tint).interactive(interactive),
            in: RoundedRectangle(cornerRadius: corner, style: .continuous)
        )
    }
}

// MARK: 回退玻璃卡片（iOS 17-25）
private struct FallbackGlassCard: ViewModifier {
    let corner: CGFloat
    let tint: Color?
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.55), (tint ?? .white).opacity(0.12)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: .ink.opacity(0.06), radius: 8, x: 0, y: 3)
    }
}

extension View {
    /// 统一的玻璃卡片修饰器：iOS 26+ 原生液态玻璃，低版本优雅回退
    @ViewBuilder
    func glassCard(cornerRadius: CGFloat = 16, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26, *) {
            modifier(NativeGlassCard(corner: cornerRadius, tint: tint, interactive: interactive))
        } else {
            modifier(FallbackGlassCard(corner: cornerRadius, tint: tint))
        }
    }

    /// 玻璃按钮样式：iOS 26+ 用系统 .glass / .glassProminent
    @ViewBuilder
    func glassButtonStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            self
        }
    }
}

// MARK: - 环境光晕背景
// 玻璃材质需要「背后有内容」才会显现折射，故铺设朱砂 / 青玉两层柔和光晕。
// 浅色为「宣纸」暖调，深色为「夜读」墨调：光晕更收敛，避免夜间刺眼。
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var scheme

    private var glowOpacity: Double { scheme == .dark ? 0.22 : 1.0 }

    var body: some View {
        ZStack {
            Color.paper.ignoresSafeArea()
            RadialGradient(
                colors: [Color.cinnabar.opacity(0.16 * glowOpacity), Color.cinnabar.opacity(0)],
                center: .topLeading, startRadius: 20, endRadius: 460
            ).ignoresSafeArea()
            RadialGradient(
                colors: [Color.jade.opacity(0.13 * glowOpacity), Color.jade.opacity(0)],
                center: .bottomTrailing, startRadius: 20, endRadius: 440
            ).ignoresSafeArea()
            RadialGradient(
                colors: [Color.gold.opacity(0.10 * glowOpacity), Color.gold.opacity(0)],
                center: .center, startRadius: 120, endRadius: 500
            ).ignoresSafeArea()
            // 夜读模式叠加一层极淡的暖褐，让纯墨底更有「纸烛」温度
            if scheme == .dark {
                LinearGradient(
                    colors: [Color.clear, Color.cinnabar.opacity(0.04)],
                    startPoint: .top, endPoint: .bottom
                ).ignoresSafeArea()
            }
        }
    }
}

// MARK: - 玻璃分隔线（用于卡片内部层次）
struct GlassDivider: View {
    var body: some View {
        Rectangle()
            .fill(LinearGradient(colors: [.clear, .ink.opacity(0.12), .clear], startPoint: .leading, endPoint: .trailing))
            .frame(height: 0.5)
    }
}
