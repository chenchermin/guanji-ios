import SwiftUI

// MARK: - 首页
struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var activeAnalysis: AnalysisType? = nil
    @State private var showingProfileSetup = false

    private let groups: [(String, [AnalysisType])] = [
        ("看自己", [.bazi, .ziwei]),
        ("看他人", [.loveMatch, .socialMatch]),
        ("问结果", [.liuyao, .qimen, .custom])
    ]
    private let tools: [AnalysisType] = [.dayFortune, .yearFortune, .naming, .dream, .fengshui]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // 顶部品牌
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("观己").font(.song(30, weight: .bold)).foregroundColor(.cinnabar)
                            Text("读懂自己，看清前路").font(.caption).foregroundColor(.ink3)
                        }
                        Spacer()
                        NavigationLink { ProfileView() } label: {
                            Image(systemName: "person.circle").font(.title2).foregroundColor(.ink2)
                        }
                    }
                    .padding(.top, 4)

                    // 今日提示卡
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("今日 · \(todayString)").font(.caption).foregroundColor(.white.opacity(0.85))
                            Spacer()
                            Image(systemName: "sun.max.fill").foregroundColor(.gold)
                        }
                        Text(greeting).font(.song(20, weight: .semibold)).foregroundColor(.white)
                        Text("静下心，问自己真正想问的事。观己在此，陪你一起看清。")
                            .font(.subheadline).foregroundColor(.white.opacity(0.9))
                        Button {
                            activeAnalysis = .dayFortune
                        } label: {
                            Text("看看今日运势 →").font(.subheadline.weight(.semibold)).foregroundColor(.white)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(Color.white.opacity(0.18)).cornerRadius(16)
                        }
                    }
                    .padding(18)
                    .background(LinearGradient(colors: [.cinnabar, .cinnabar2], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(18)

                    // 意图分层入口
                    ForEach(groups, id: \.0) { group in
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(icon: "", title: group.0)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                ForEach(group.1) { type in
                                    Button { activeAnalysis = type } label: {
                                        HStack(spacing: 12) {
                                            SealIcon(text: type.icon, tint: type.tint, size: 44)
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(type.rawValue).font(.subheadline.weight(.semibold)).foregroundColor(.ink)
                                                Text(hint(for: type)).font(.caption2).foregroundColor(.ink3)
                                                    .lineLimit(1)
                                            }
                                            Spacer(minLength: 0)
                                        }
                                        .padding(12).background(Color.cardBg).cornerRadius(14)
                                        .shadow(color: .ink.opacity(0.05), radius: 4, x: 0, y: 2)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // 工具宫格
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "", title: "更多工具", tint: .jade)
                        HStack(spacing: 0) {
                            ForEach(tools) { t in
                                Button { activeAnalysis = t } label: {
                                    VStack(spacing: 6) {
                                        SealIcon(text: t.icon, tint: typeTint(t), size: 40)
                                        Text(t.rawValue).font(.caption2).foregroundColor(.ink2)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12).background(Color.cardBg).cornerRadius(14)
                    }

                    // 未建档案提示
                    if store.profiles.isEmpty {
                        Button { showingProfileSetup = true } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill").foregroundColor(.cinnabar)
                                Text("还没有命主档案，点此添加出生信息").font(.subheadline).foregroundColor(.ink2)
                                Spacer()
                            }
                            .padding().background(Color.paper2).cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(Color.paper.ignoresSafeArea())
            .navigationDestination(item: $activeAnalysis) { type in
                AnalysisView(type: type)
            }
            .sheet(isPresented: $showingProfileSetup) {
                ProfileEditView(profile: Profile()) { store.addProfile($0) }
            }
        }
    }

    private func hint(for t: AnalysisType) -> String {
        switch t {
        case .bazi: return "看清自己 找准方向"
        case .ziwei: return "看清阶段 看懂变化"
        case .loveMatch: return "看清缘分 判断走向"
        case .socialMatch: return "看懂关系 把握距离"
        case .liuyao: return "问一件事 看清结果"
        case .qimen: return "趋势分析 辅助决策"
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
