import SwiftUI

// MARK: - Markdown 渲染（完整语法：标题 / 列表 / 加粗 / 引用）
struct MarkdownView: View {
    let text: String
    var body: some View {
        Group {
            if let attributed = try? AttributedString(
                markdown: text,
                options: .init(interpretedSyntax: .fullPreservingWhitespace)
            ) {
                Text(attributed)
            } else {
                Text(text)
            }
        }
        .font(.songBody(16))
        .foregroundColor(.ink)
        .lineSpacing(6)
        .textSelection(.enabled)
    }
}

// MARK: - 分区标题
struct SectionTitle: View {
    var icon: String
    var title: String
    var tint: Color = .cinnabar
    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(tint).frame(width: 4, height: 20).cornerRadius(2)
            Text(title).font(.song(19, weight: .semibold)).foregroundColor(.ink)
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 朱砂方印
// 由圆章改为方印：朱砂实底 + 描金内框 + 反白字，更具「印章」仪式感与辨识度。
struct SealIcon: View {
    let text: String
    var tint: Color = .cinnabar
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(tint.opacity(0.14))
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .stroke(tint, lineWidth: 1.4)
            RoundedRectangle(cornerRadius: size * 0.13, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 0.6)
                .padding(size * 0.13)
            Text(text)
                .font(.song(size * 0.44, weight: .bold))
                .foregroundColor(tint)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(text))
    }
}

// MARK: - 加载/错误状态
struct LoadingView: View {
    let message: String
    var body: some View {
        VStack(spacing: 14) {
            ProgressView().progressViewStyle(.circular).tint(.cinnabar).scaleEffect(1.2)
            Text(message).font(.subheadline).foregroundColor(.ink2)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
    }
}

struct ErrorBanner: View {
    let message: String
    var retry: (() -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.cinnabar)
                Text(message).font(.subheadline).foregroundColor(.ink2)
            }
            if let retry = retry {
                Button(action: retry) {
                    Text("重试").font(.subheadline.weight(.semibold)).foregroundColor(.cinnabar)
                }
            }
        }
        .padding()
        .background(Color.cinnabar.opacity(0.07))
        .cornerRadius(12)
    }
}

// MARK: - 四柱卡片
struct PillarCard: View {
    let chart: BaziChart
    var body: some View {
        HStack(spacing: 10) {
            ForEach([chart.year, chart.month, chart.day, chart.hour].indices, id: \.self) { i in
                let p = [chart.year, chart.month, chart.day, chart.hour][i]
                VStack(spacing: 6) {
                    Text(["年","月","日","时"][i]).font(.caption).foregroundColor(.ink3)
                    VStack(spacing: 2) {
                        Text(p.gan).font(.song(25, weight: .bold)).foregroundColor(.cinnabar)
                        Text(p.zhi).font(.song(25, weight: .bold)).foregroundColor(.ink)
                    }
                    Text("\(p.ganWuXing)·\(p.zhiWuXing)").font(.caption2).foregroundColor(.ink3)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(i == 2 ? Color.cinnabar.opacity(0.09) : Color.paper2)
                .cornerRadius(12)
            }
        }
    }
}

// MARK: - 五行分布条
struct WuXingBars: View {
    let counts: [String: Int]
    private let colors: [String: Color] = ["木":.jade,"火":.cinnabar,"土":.gold,"金":.purple,"水":.blue]
    var body: some View {
        VStack(spacing: 8) {
            ForEach(["木","火","土","金","水"], id: \.self) { w in
                HStack(spacing: 8) {
                    Text(w).frame(width: 16).foregroundColor(colors[w]).font(.subheadline)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.ink.opacity(0.08))
                            Capsule().fill(colors[w] ?? .gold)
                                .frame(width: geo.size.width * CGFloat(counts[w] ?? 0) / 8)
                        }
                    }
                    .frame(height: 9)
                    Text("\(counts[w] ?? 0)").frame(width: 16).font(.caption).foregroundColor(.ink3)
                }
            }
        }
    }
}
