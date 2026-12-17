import SwiftUI

// MARK: - Markdown 渲染（iOS 15+ AttributedString）
struct MarkdownView: View {
    let text: String
    var body: some View {
        Group {
            if let attributed = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
                Text(attributed)
            } else {
                Text(text)
            }
        }
        .font(.system(size: 15))
        .foregroundColor(.ink)
        .lineSpacing(5)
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
            Rectangle().fill(tint).frame(width: 4, height: 18).cornerRadius(2)
            Text(title).font(.song(18, weight: .semibold)).foregroundColor(.ink)
            Spacer()
        }
    }
}

// MARK: - 印章式图标
struct SealIcon: View {
    let text: String
    var tint: Color = .cinnabar
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            Circle().fill(tint.opacity(0.12))
            Circle().stroke(tint.opacity(0.5), lineWidth: 1)
            Text(text).font(.song(size * 0.42, weight: .bold)).foregroundColor(tint)
        }
        .frame(width: size, height: size)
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
        .background(Color.cinnabar.opacity(0.06))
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
                        Text(p.gan).font(.song(24, weight: .bold)).foregroundColor(.cinnabar)
                        Text(p.zhi).font(.song(24, weight: .bold)).foregroundColor(.ink)
                    }
                    Text("\(p.ganWuXing)·\(p.zhiWuXing)").font(.caption2).foregroundColor(.ink3)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(i == 2 ? Color.cinnabar.opacity(0.07) : Color.paper)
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
                HStack {
                    Text(w).frame(width: 16).foregroundColor(colors[w]).font(.subheadline)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.ink.opacity(0.06))
                            Capsule().fill(colors[w] ?? .gold)
                                .frame(width: geo.size.width * CGFloat(counts[w] ?? 0) / 8)
                        }
                    }
                    .frame(height: 8)
                    Text("\(counts[w] ?? 0)").frame(width: 16).font(.caption).foregroundColor(.ink3)
                }
            }
        }
    }
}
