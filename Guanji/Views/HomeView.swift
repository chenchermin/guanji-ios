import SwiftUI

// MARK: - 首页
struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var activeDestination: Destination? = nil
    @State private var showingProfileSetup = false
    @State private var showAllTools = false

    private enum Destination: Hashable, Identifiable {
        case analysis(AnalysisType)
        case liuyao
        var id: String {
            switch self {
            case .analysis(let t): return "analysis.\(t.rawValue)"
            case .liuyao: return "liuyao"
            }
        }
    }

    // 首屏呈现高频主行动（含真实起卦的六爻）
    private let primary: [AnalysisType] = [.bazi, .dayFortune, .liuyao, .custom]
    // 折叠区：其余解读与工具
    private let moreGroups: [(String, [AnalysisType])] = [
        ("看自己", [.ziwei, .yearFortune]),
        ("看他人", [.loveMatch, .socialMatch]),
        ("问结果", [.qimen]),
        ("生活工具", [.naming, .dream, .fengshui])
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // 顶部品牌
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("观己").font(.song(32, weight: .bold)).foregroundColor(.cinnabar)
                            Text("读懂自己，看清前路").font(.caption).foregroundColor(.ink3)
                        }
                        Spacer()
                        Text(todayString)
                            .font(.caption).foregroundColor(.ink3)
                    }
                    .padding(.top, 4)

                    // 首启引导（无 Key / 无档案时置顶，渐进式披露）
                    if !store.hasKey || store.profiles.isEmpty {
                        onboardingCard
                    }

                    // 今日焦点卡
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("今日 · \(todayString)").font(.caption).foregroundColor(.white.opacity(0.85))
                            Spacer()
                            Image(systemName: "sun.max.fill").foregroundColor(.gold)
                        }
                        Text(greeting).font(.song(21, weight: .semibold)).foregroundColor(.white)
                        Text("静下心，问自己真正想问的事。观己在此，陪你一起看清。")
                            .font(.subheadline).foregroundColor(.white.opacity(0.9))
                        Button {
                            activeDestination = .analysis(.dayFortune)
                        } label: {
                            Text("看看今日运势 →").font(.subheadline.weight(.semibold)).foregroundColor(.white)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(Color.white.opacity(0.18)).cornerRadius(16)
                        }
                    }
                    .padding(18)
                    .background(LinearGradient(colors: [.cinnabar, .cinnabar2], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(18)

                    // 高频主行动：2×2 大字卡，视觉焦点明确
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "", title: "从这里开始")
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(primary) { type in
                                Button {
                                    activeDestination = (type == .liuyao) ? .liuyao : .analysis(type)
                                } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        SealIcon(text: type.icon, tint: type.tint, size: 46)
                                        Text(type.rawValue).font(.song(18, weight: .semibold)).foregroundColor(.ink)
                                        Text(hint(for: type)).font(.caption2).foregroundColor(.ink3)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(14)
                                    .glassCard(cornerRadius: 16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 渐进式披露：折叠的其余功能
                    VStack(alignment: .leading, spacing: 12) {
                        Button {
                            withAnimation(.easeOut(duration: 0.25)) { showAllTools.toggle() }
                        } label: {
                            HStack {
                                SectionTitle(icon: "", title: "更多解读与工具", tint: .jade)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .rotationEffect(.degrees(showAllTools ? 180 : 0))
                                    .foregroundColor(.ink3)
                            }
                        }
                        .buttonStyle(.plain)

                        if showAllTools {
                            VStack(alignment: .leading, spacing: 16) {
                                ForEach(moreGroups, id: \.0) { group in
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text(group.0).font(.caption.weight(.semibold)).foregroundColor(.ink3)
                                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                            ForEach(group.1) { type in
                                                Button {
                                                    activeDestination = (type == .liuyao) ? .liuyao : .analysis(type)
                                                } label: {
                                                    HStack(spacing: 10) {
                                                        SealIcon(text: type.icon, tint: typeTint(type), size: 36)
                                                        Text(type.rawValue).font(.subheadline).foregroundColor(.ink)
                                                        Spacer(minLength: 0)
                                                    }
                                                    .padding(10).glassCard(cornerRadius: 12)
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                }
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                }
                .padding()
            }
            .background(AmbientBackground())
            .navigationDestination(item: $activeDestination) { dest in
                switch dest {
                case .analysis(let type): AnalysisView(type: type)
                case .liuyao: LiuyaoView()
                }
            }
            .sheet(isPresented: $showingProfileSetup) {
                ProfileEditView(profile: Profile()) { store.addProfile($0) }
            }
        }
    }

    // MARK: 首启引导卡
    private var onboardingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                SealIcon(text: "始", tint: .gold, size: 40)
                Text("初次使用？两步即可开始").font(.song(17, weight: .semibold)).foregroundColor(.ink)
            }
            if !store.hasKey {
                Button {
                    // 跳到「我的」需切换 Tab，这里用 AppState 通知
                    NotificationCenter.default.post(name: .openSettings, object: nil)
                } label: {
                    HStack {
                        Image(systemName: "1.circle.fill").foregroundColor(.cinnabar)
                        Text("配置 DeepSeek API Key（仅存本机）").font(.subheadline).foregroundColor(.ink2)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(.ink3)
                    }
                }
                .buttonStyle(.plain)
            }
            if store.profiles.isEmpty {
                Button { showingProfileSetup = true } label: {
                    HStack {
                        Image(systemName: "2.circle.fill").foregroundColor(.cinnabar)
                        Text("添加命主档案，解读更贴合你").font(.subheadline).foregroundColor(.ink2)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(.ink3)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .glassCard(cornerRadius: 14, tint: .gold)
    }

    private func hint(for t: AnalysisType) -> String {
        switch t {
        case .bazi: return "看清自己 找准方向"
        case .dayFortune: return "今天该如何自处"
        case .liuyao: return "三钱起卦 依卦而论"
        case .custom: return "有任何想问的"
        default: return t.rawValue
        }
    }
    private func typeTint(_ t: AnalysisType) -> Color {
        t.group == "工具" ? .jade : t.tint
    }
    private var todayString: String {
        let f = DateFormatter(); f.dateFormat = "M月d日"; return f.string(from: Date())
    }
    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 11 { return "早上好，愿你今日清醒坚定" }
        if h < 18 { return "午后好，慢一点也没关系" }
        return "晚上好，和自己好好相处"
    }
}

extension Notification.Name {
    static let openSettings = Notification.Name("guanji.openSettings")
}
