import SwiftUI

// MARK: - 通用分析页（根据类型切换表单，调用 DeepSeek）
struct AnalysisView: View {
    @EnvironmentObject var store: Store
    let type: AnalysisType
    /// 来自万年历的指定日期（日/年运势按此日解读）
    var analysisDate: Date? = nil

    @State private var question = ""
    /// 按用户点选顺序保存，合盘时决定「第一位 / 第二位」
    @State private var selectedProfileIDs: [UUID] = []
    @State private var charts: [BaziChart] = []
    @State private var answer = ""
    @State private var loading = false
    @State private var errorMessage: String? = nil
    @State private var showResult = false
    @State private var streamTask: Task<Void, Never>? = nil
    @State private var currentRecordID: UUID? = nil

    private var candidateItems: [Profile] { store.profiles.map { $0 } }

    private var selectedProfiles: [Profile] {
        selectedProfileIDs.compactMap { id in store.profiles.first { $0.id == id } }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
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

                if type == .qimen {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle").foregroundColor(.gold)
                        Text("奇门模块为基于所问之事的象征性趋势分析，非传统排局，结果供参考。")
                            .font(.caption).foregroundColor(.ink3)
                    }
                }

                if !candidateItems.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "", title: type.needsPair ? "选择两人（按点选顺序）" : "选择命主档案")
                        ForEach(candidateItems, id: \Profile.id) { (p: Profile) in
                            let order = selectedProfileIDs.firstIndex(of: p.id)
                            Button {
                                toggleProfile(p.id)
                                recomputeCharts()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: order != nil ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(order != nil ? .cinnabar : .ink3)
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(p.name.isEmpty ? "未命名" : p.name).foregroundColor(.ink)
                                            if let o = order, type.needsPair {
                                                Text(o == 0 ? "第一位" : "第二位")
                                                    .font(.caption2.weight(.semibold)).foregroundColor(.white)
                                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                                    .background(Color.cinnabar).cornerRadius(6)
                                            }
                                        }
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

                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(icon: "", title: questionTitle, tint: .jade)
                    TextEditor(text: $question)
                        .frame(minHeight: 90)
                        .padding(8)
                        .glassCard(cornerRadius: 12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.ink.opacity(0.1), lineWidth: 1))
                }

                if !charts.isEmpty && (type == .bazi || type == .ziwei || type == .dayFortune || type == .yearFortune || type.needsPair) {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "", title: "本地排盘（参考）", tint: .gold)
                        ForEach(Array(charts.enumerated()), id: \.offset) { idx, chart in
                            VStack(alignment: .leading, spacing: 8) {
                                if charts.count > 1 {
                                    let who = selectedProfiles.indices.contains(idx) ? selectedProfiles[idx].name : "命主"
                                    Text("\(idx == 0 ? "第一位" : "第二位") · \(who.isEmpty ? "未命名" : who)")
                                        .font(.caption.weight(.semibold)).foregroundColor(.ink2)
                                }
                                PillarCard(chart: chart).softCard(padding: 12)
                                WuXingBars(counts: chart.wuXingCount).softCard(padding: 14)
                            }
                        }
                        Text("排盘由内置算法按公历节气近似计算，仅供 AI 解读参考。")
                            .font(.caption2).foregroundColor(.ink3)
                    }
                }

                Button {
                    if loading {
                        stopAnalysis()
                    } else {
                        startAnalysis()
                    }
                } label: {
                    HStack {
                        if loading {
                            Image(systemName: "stop.fill")
                        } else {
                            Image(systemName: "sparkles")
                        }
                        Text(loading ? "停止生成" : "开始分析 · 交给 DeepSeek")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(!store.hasKey ? Color.ink3.opacity(0.4) : (loading ? Color.ink2 : Color.cinnabar))
                    .foregroundColor(.white)
                    .cornerRadius(14)
                }
                .disabled(!store.hasKey)

                if let err = errorMessage {
                    ErrorBanner(message: err) { startAnalysis() }
                }
            }
            .padding()
        }
        .background(AmbientBackground())
        .navigationTitle(type.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard selectedProfileIDs.isEmpty, !type.needsPair else { return }
            if let selfProfile = store.profiles.first(where: { $0.relation == "自己" }) ?? store.profiles.first {
                selectedProfileIDs = [selfProfile.id]
                recomputeCharts()
            }
        }
        .sheet(isPresented: $showResult) {
            ResultView(
                title: type.rawValue,
                content: $answer,
                question: question,
                type: type,
                analysisDate: analysisDate,
                recordID: $currentRecordID,
                isGenerating: loading,
                stopAction: { stopAnalysis() }
            )
        }
        .onDisappear { streamTask?.cancel() }
    }

    private func toggleProfile(_ id: UUID) {
        if type.needsPair {
            if let idx = selectedProfileIDs.firstIndex(of: id) {
                selectedProfileIDs.remove(at: idx)
            } else if selectedProfileIDs.count < 2 {
                selectedProfileIDs.append(id)
            }
        } else {
            selectedProfileIDs = selectedProfileIDs.contains(id) ? [] : [id]
        }
    }

    private func recomputeCharts() {
        charts = selectedProfileIDs.compactMap { id in
            guard let p = store.profiles.first(where: { $0.id == id }) else { return nil }
            return BaziCalculator.calculate(date: p.birthDate, hour: p.birthHour, minute: p.birthMinute)
        }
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
        case .qimen, .custom: return "你想问什么？"
        case .dream: return "描述你的梦"
        case .naming: return "姓氏 / 偏好（可选）"
        case .fengshui: return "空间情况与困扰"
        default: return "想侧重了解什么？（可选）"
        }
    }

    private func stopAnalysis() {
        streamTask?.cancel()
        loading = false
        showResult = false
        answer = ""
        errorMessage = nil
    }

    private func startAnalysis() {
        guard store.hasKey else { errorMessage = "请先填写 API Key"; return }
        errorMessage = nil
        loading = true
        answer = ""
        showResult = true
        recomputeCharts()

        let system = PromptTemplates.systemPrompt
        let profiles = selectedProfiles
        let useCharts = (type == .bazi || type == .ziwei || type == .dayFortune || type == .yearFortune || type.needsPair)
        let user = PromptTemplates.userPrompt(
            type: type,
            charts: useCharts ? charts : [],
            profiles: profiles,
            question: question,
            analysisDate: (type == .dayFortune || type == .yearFortune) ? analysisDate : nil
        )
        let model = store.model
        let key = store.apiKey
        let names = profiles.map { $0.name }.joined(separator: "、")

        currentRecordID = nil
        streamTask = Task { @MainActor in
            do {
                let stream = DeepSeekService.shared.stream(system: system, user: user, model: model, key: key)
                for try await chunk in stream {
                    if Task.isCancelled { break }
                    answer += chunk
                }
                if Task.isCancelled { return }
                loading = false
                if !answer.isEmpty {
                    let rec = AnalysisRecord(
                        type: type, title: type.rawValue, question: question,
                        result: answer, profileNames: names, analysisDate: analysisDate
                    )
                    store.addRecord(rec)
                    currentRecordID = rec.id
                }
            } catch {
                loading = false
                if !Task.isCancelled {
                    errorMessage = error.localizedDescription
                    if answer.isEmpty { showResult = false }
                }
            }
        }
    }
}
