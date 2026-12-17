import SwiftUI

// MARK: - 通用分析页（根据类型切换表单，调用 DeepSeek）
struct AnalysisView: View {
    @EnvironmentObject var store: Store
    let type: AnalysisType
    /// 来自万年历的指定日期（日/年运势按此日解读）
    var analysisDate: Date? = nil

    @State private var question = ""
    @State private var selectedProfileIDs: Set<UUID> = []
    @State private var chart: BaziChart? = nil
    @State private var answer = ""
    @State private var loading = false
    @State private var errorMessage: String? = nil
    @State private var showResult = false
    @State private var streamTask: Task<Void, Never>? = nil
    /// 当前解读对应的记录 ID（用于把追问写回同一条记录）
    @State private var currentRecordID: UUID? = nil

    private var candidates: [Profile] {
        if type.needsPair { return Array(store.profiles.prefix(6)) }
        return Array(store.profiles.prefix(1))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 头部
                HStack(spacing: 14) {
                    SealIcon(text: type.icon, tint: type.tint, size: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(type.rawValue).font(.song(24, weight: .bold)).foregroundColor(.ink)
                        Text(typeTaskHint).font(.subheadline).foregroundColor(.ink3)
                    }
                }

                if !store.hasKey {
                    VStack(alignment: .leading, spacing: 10) {
                        ErrorBanner(message: "需要先配置 DeepSeek API Key 才能开始解读。Key 仅存本机钥匙串，不会上传。")
                        NavigationLink { ProfileView() } label: {
                            HStack {
                                Text("前往「我的 → 设置」填写 Key").font(.subheadline.weight(.semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .padding(12).glassCard(cornerRadius: 12)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 六爻 / 奇门：诚实说明为象征性推演，非传统起卦排盘
                if type == .liuyao || type == .qimen {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle").foregroundColor(.gold)
                        Text("本次为基于你所问之事的象征性推演，非传统摇卦／排盘，结果供参考。")
                            .font(.caption).foregroundColor(.ink3)
                    }
                }

                // 选择档案
                if !store.profiles.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "", title: type.needsPair ? "选择两人（按顺序）" : "选择命主档案")
                        ForEach(candidates) { p in
                            Button {
                                if type.needsPair {
                                    if selectedProfileIDs.contains(p.id) {
                                        selectedProfileIDs.remove(p.id)
                                    } else if selectedProfileIDs.count < 2 {
                                        selectedProfileIDs.insert(p.id)
                                    }
                                } else {
                                    if selectedProfileIDs.contains(p.id) { selectedProfileIDs.remove(p.id)
                                    } else { selectedProfileIDs = [p.id] }
                                }
                                recomputeChart()
                            } label: {
                                HStack {
                                    Image(systemName: selectedProfileIDs.contains(p.id) ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(selectedProfileIDs.contains(p.id) ? .cinnabar : .ink3)
                                    VStack(alignment: .leading) {
                                        Text(p.name.isEmpty ? "未命名" : p.name).foregroundColor(.ink)
                                        Text("\(p.relation) · \(p.gender)").font(.caption).foregroundColor(.ink3)
                                    }
                                    Spacer()
                                }
                                .padding(12).glassCard(cornerRadius: 12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("还没有档案").font(.headline).foregroundColor(.ink)
                        Text("请到「我的 → 档案管理」添加出生信息，分析会更精准。").font(.subheadline).foregroundColor(.ink3)
                    }
                    .padding().glassCard(cornerRadius: 12)
                }

                // 问题输入
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(icon: "", title: questionTitle, tint: .jade)
                    TextEditor(text: $question)
                        .frame(minHeight: 90)
                        .padding(8)
                        .glassCard(cornerRadius: 12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.ink.opacity(0.1), lineWidth: 1))
                }

                // 排盘预览
                if let chart = chart, type == .bazi || type == .ziwei {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "", title: "本地排盘（参考）", tint: .gold)
                        PillarCard(chart: chart).softCard(padding: 12)
                        WuXingBars(counts: chart.wuXingCount).softCard(padding: 14)
                        Text("排盘由内置算法按公历节气近似计算，仅供 AI 解读参考。")
                            .font(.caption2).foregroundColor(.ink3)
                    }
                }

                // 开始按钮
                Button {
                    startAnalysis()
                } label: {
                    HStack {
                        if loading { ProgressView().tint(.white) }
                        Text(loading ? "观己正在推演…" : "开始分析 · 交给 DeepSeek")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(store.hasKey ? Color.cinnabar : Color.ink3.opacity(0.4))
                    .foregroundColor(.white)
                    .cornerRadius(14)
                }
                .disabled(loading || !store.hasKey)

                if let err = errorMessage {
                    ErrorBanner(message: err) { startAnalysis() }
                }
            }
            .padding()
        }
        .background(AmbientBackground())
        .navigationTitle(type.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showResult) {
            ResultView(
                title: type.rawValue,
                content: $answer,
                question: question,
                type: type,
                analysisDate: analysisDate,
                recordID: $currentRecordID
            )
        }
        .onDisappear { streamTask?.cancel() }
    }

    private var typeTaskHint: String {
        switch type {
        case .bazi: return "看清自己，找准方向"
        case .ziwei: return "看清阶段，看懂变化"
        case .loveMatch: return "看清缘分，判断走向"
        case .socialMatch: return "看懂关系，把握距离"
        case .liuyao: return "问一件事，看清结果"
        case .qimen: return "趋势分析，辅助决策"
        default: return "东方智慧，为你解惑"
        }
    }

    private var questionTitle: String {
        switch type {
        case .liuyao, .qimen, .custom: return "你想问什么？"
        case .dream: return "描述你的梦"
        case .naming: return "姓氏 / 偏好（可选）"
        case .fengshui: return "空间情况与困扰"
        default: return "想侧重了解什么？（可选）"
        }
    }

    private func recomputeChart() {
        guard let p = store.profiles.first(where: { selectedProfileIDs.contains($0.id) }) else { chart = nil; return }
        chart = BaziCalculator.calculate(date: p.birthDate, hour: p.birthHour, minute: p.birthMinute)
    }

    private func selectedProfilesNames() -> String {
        store.profiles.filter { selectedProfileIDs.contains($0.id) }.map { $0.name }.joined(separator: "、")
    }

    private func startAnalysis() {
        guard store.hasKey else { errorMessage = "请先填写 API Key"; return }
        errorMessage = nil
        loading = true
        answer = ""
        showResult = true
        recomputeChart()

        let system = PromptTemplates.systemPrompt
        let user = PromptTemplates.userPrompt(
            type: type,
            chart: (type == .bazi || type == .ziwei) ? chart : nil,
            profiles: store.profiles.filter { selectedProfileIDs.contains($0.id) },
            question: question,
            analysisDate: (type == .dayFortune || type == .yearFortune) ? analysisDate : nil
        )
        let model = store.model
        let key = store.apiKey
        let names = selectedProfilesNames()

        currentRecordID = nil
        streamTask = Task { @MainActor in
            do {
                let stream = DeepSeekService.shared.stream(system: system, user: user, model: model, key: key)
                for try await chunk in stream {
                    if Task.isCancelled { break }
                    answer += chunk
                }
                loading = false
                // 分析完成即建立会话记录，追问可写回同一条
                if !Task.isCancelled && !answer.isEmpty {
                    let rec = AnalysisRecord(
                        type: type, title: type.rawValue, question: question,
                        result: answer, profileNames: names, analysisDate: analysisDate
                    )
                    store.addRecord(rec)
                    currentRecordID = rec.id
                }
            } catch {
                loading = false
                errorMessage = error.localizedDescription
                if answer.isEmpty { showResult = false }
            }
        }
    }
}
