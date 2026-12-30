import SwiftUI

// MARK: - 六爻模块：本地起卦排盘 + DeepSeek 依卦解读
struct LiuyaoView: View {
    @EnvironmentObject var store: Store

    @State private var question = ""
    @State private var mode = 0                    // 0 = 铜钱摇卦，1 = 手动定爻
    @State private var castedYao: [LiuyaoYao] = []
    @State private var lastCoins: [Bool]? = nil
    @State private var lastHint = ""
    @State private var manualTypes: [YaoType] = Array(repeating: .youngYang, count: 6)
    @State private var chart: LiuyaoChart? = nil

    @State private var answer = ""
    @State private var loading = false
    @State private var errorMessage: String? = nil
    @State private var showResult = false
    @State private var currentRecordID: UUID? = nil
    @State private var streamTask: Task<Void, Never>? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    SealIcon(text: "爻", tint: .gold, size: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("六爻解读").font(.song(24, weight: .bold)).foregroundColor(.ink)
                        Text("三钱起卦，依真实卦象论世应动静").font(.subheadline).foregroundColor(.ink3)
                    }
                }

                if !store.hasKey {
                    VStack(alignment: .leading, spacing: 10) {
                        ErrorBanner(message: "起卦排盘可离线使用；若要 AI 依卦解读，需先配置 DeepSeek API Key。")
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

                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(icon: "", title: "所问之事", tint: .jade)
                    TextEditor(text: $question)
                        .frame(minHeight: 76)
                        .padding(8)
                        .glassCard(cornerRadius: 12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.ink.opacity(0.1), lineWidth: 1))
                        .onChange(of: question) { _ in rebuildChart() }
                    Text("尽量具体、限定一件事，起卦时心中默念此问。")
                        .font(.caption2).foregroundColor(.ink3)
                }

                Picker("起卦方式", selection: $mode) {
                    Text("铜钱摇卦").tag(0)
                    Text("手动定爻").tag(1)
                }
                .pickerStyle(.segmented)
                .onChange(of: mode) { _ in rebuildChart() }

                if mode == 0 {
                    coinCastSection
                } else {
                    manualSection
                }

                if let chart = chart {
                    chartSection(chart)

                    Button {
                        if loading { stopAnalysis() } else { startAnalysis(chart) }
                    } label: {
                        HStack {
                            Image(systemName: loading ? "stop.fill" : "sparkles")
                            Text(loading ? "停止生成" : "交给观己依卦解读")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(!store.hasKey ? Color.ink3.opacity(0.4) : (loading ? Color.ink2 : Color.cinnabar))
                        .foregroundColor(.white)
                        .cornerRadius(14)
                    }
                    .disabled(!store.hasKey)
                }

                if let err = errorMessage {
                    ErrorBanner(message: err) {
                        if let chart = chart { startAnalysis(chart) }
                    }
                }

                Text("六爻为传统象征推演体系，解读仅供自我觉察与决策参考，不构成确定结论。")
                    .font(.caption2).foregroundColor(.ink3)
            }
            .padding()
        }
        .background(AmbientBackground())
        .navigationTitle("六爻解读")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showResult) {
            ResultView(
                title: "六爻解读",
                content: $answer,
                question: question,
                type: .liuyao,
                recordID: $currentRecordID,
                isGenerating: loading,
                stopAction: { stopAnalysis() }
            )
        }
        .onDisappear { streamTask?.cancel() }
    }

    // MARK: 铜钱摇卦
    private var coinCastSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(icon: "", title: "三钱摇卦", tint: .gold)
            Text("背为阳、字为阴：三背老阳动，两背少阴静，一背少阳静，三字老阴动。自初爻摇至上爻。")
                .font(.caption2).foregroundColor(.ink3)

            if let coins = lastCoins {
                HStack(spacing: 10) {
                    ForEach(coins.indices, id: \.self) { i in
                        Text(coins[i] ? "背" : "字")
                            .font(.song(15, weight: .bold))
                            .foregroundColor(coins[i] ? .white : .ink2)
                            .frame(width: 32, height: 32)
                            .background(coins[i] ? Color.cinnabar : Color.paper2)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.cinnabar.opacity(0.45), lineWidth: 1))
                    }
                    Text(lastHint).font(.caption).foregroundColor(.ink2)
                }
            }

            HStack(spacing: 12) {
                if castedYao.count < 6 {
                    Button { tossOne() } label: {
                        Label("摇第 \(castedYao.count + 1) 爻", systemImage: "circle.grid.2x2")
                            .font(.subheadline.weight(.semibold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(12)
                            .background(Color.cinnabar).cornerRadius(12)
                    }
                    if !castedYao.isEmpty {
                        Button("一气摇完") { tossAll() }
                            .font(.caption).foregroundColor(.jade)
                    }
                } else {
                    Button { resetCast() } label: {
                        Label("重新摇卦", systemImage: "arrow.counterclockwise")
                            .font(.subheadline).foregroundColor(.ink2)
                    }
                    Spacer()
                    Text("六爻已成").font(.caption).foregroundColor(.jade)
                }
            }

            if !castedYao.isEmpty {
                HStack(spacing: 4) {
                    ForEach(castedYao) { yao in
                        VStack(spacing: 4) {
                            YaoGlyph(type: yao.type).frame(width: 34, height: 14)
                            Text("\(yao.position + 1)爻").font(.caption2).foregroundColor(.ink3)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(10).glassCard(cornerRadius: 12)
            }
        }
        .padding(14).glassCard(cornerRadius: 16)
    }

    // MARK: 手动定爻
    private var manualSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(icon: "", title: "手动定爻", tint: .jade)
            Text("适合复盘已摇出的卦或按指定卦象起盘，自初爻至上爻逐爻选定。")
                .font(.caption2).foregroundColor(.ink3)
            ForEach(Array(manualTypes.enumerated()), id: \.offset) { idx, current in
                HStack(spacing: 6) {
                    Text("\(idx + 1)爻").font(.caption).foregroundColor(.ink3).frame(width: 30)
                    ForEach(YaoType.allCases) { t in
                        Button {
                            manualTypes[idx] = t
                            rebuildChart()
                        } label: {
                            VStack(spacing: 3) {
                                YaoGlyph(type: t).frame(width: 34, height: 12)
                                Text(shortTypeName(t)).font(.caption2)
                                    .foregroundColor(current == t ? .white : .ink3)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(current == t ? Color.cinnabar : Color.paper2)
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14).glassCard(cornerRadius: 16)
    }

    // MARK: 排盘结果
    private func chartSection(_ chart: LiuyaoChart) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(icon: "", title: "六爻排盘", tint: .gold)
            HStack(spacing: 12) {
                SealIcon(text: String(chart.benGua.prefix(1)), tint: .cinnabar, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(chart.benGua).font(.song(20, weight: .bold)).foregroundColor(.ink)
                    Text("\(chart.palace)宫 · 世第\(chart.shi)爻 · 应第\(chart.ying)爻")
                        .font(.caption).foregroundColor(.ink3)
                }
            }
            HStack(spacing: 8) {
                chartStat("变卦", chart.bianGua)
                chartStat("互卦", chart.huGua)
                chartStat("日辰", chart.dayGanZhi)
                chartStat("月建", chart.monthBranch)
            }
            Text("动爻：\(chart.movingPositions.isEmpty ? "静卦无动爻" : chart.movingPositions.map { "第\($0)爻" }.joined(separator: "、"))")
                .font(.caption).foregroundColor(.cinnabar)

            VStack(spacing: 2) {
                ForEach(Array(chart.details.reversed())) { detail in
                    LiuyaoRow(detail: detail, chart: chart)
                }
            }
            .padding(8)
            .glassCard(cornerRadius: 14)
        }
        .padding(14)
        .glassCard(cornerRadius: 16)
    }

    private func chartStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2).foregroundColor(.ink3)
            Text(value).font(.caption.weight(.semibold)).foregroundColor(.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(Color.paper2)
        .cornerRadius(8)
    }

    // MARK: 起卦与解读
    private func tossOne() {
        let result = LiuyaoEngine.castOneYao()
        castedYao.append(LiuyaoYao(position: castedYao.count, type: result.yao.type))
        lastCoins = result.coins
        lastHint = result.hint
        rebuildChart()
    }

    private func tossAll() {
        while castedYao.count < 6 { tossOne() }
    }

    private func resetCast() {
        castedYao = []
        lastCoins = nil
        lastHint = ""
        chart = nil
    }

    private func rebuildChart() {
        let yao = mode == 0
            ? castedYao
            : LiuyaoEngine.manualYao(manualTypes)
        chart = yao.count == 6 ? LiuyaoEngine.buildChart(yao: yao, question: question) : nil
    }

    private func shortTypeName(_ t: YaoType) -> String {
        switch t {
        case .oldYin: return "老阴动"
        case .youngYang: return "少阳静"
        case .youngYin: return "少阴静"
        case .oldYang: return "老阳动"
        }
    }

    private func stopAnalysis() {
        streamTask?.cancel()
        loading = false
        showResult = false
        answer = ""
        errorMessage = nil
    }

    private func startAnalysis(_ chart: LiuyaoChart) {
        guard store.hasKey else { errorMessage = "请先填写 API Key。"; return }
        errorMessage = nil
        loading = true
        answer = ""
        showResult = true
        currentRecordID = nil

        let system = PromptTemplates.liuyaoSystemPrompt
        let user = PromptTemplates.liuyaoUserPrompt(chart: chart)
        let model = store.model
        let key = store.apiKey
        let promptForRecord = "所问：\(question)\n\(chart.aiDescription())"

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
                        type: .liuyao, title: "六爻解读",
                        question: promptForRecord, result: answer,
                        profileNames: "本地起卦 · \(chart.benGua)"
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

// MARK: - 爻象符号
private struct YaoGlyph: View {
    let type: YaoType
    @ViewBuilder
    var body: some View {
        HStack(spacing: 4) {
            if type.isYang {
                Rectangle()
                    .fill(type.isMoving ? Color.cinnabar : Color.ink2)
                    .frame(height: 7).cornerRadius(3)
            } else {
                HStack(spacing: 5) {
                    Rectangle()
                        .fill(type.isMoving ? Color.jade : Color.ink2)
                        .frame(height: 7).cornerRadius(3)
                    Rectangle()
                        .fill(type.isMoving ? Color.jade : Color.ink2)
                        .frame(height: 7).cornerRadius(3)
                }
            }
            if type.isMoving {
                Text(type.isYang ? "○" : "×")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(type.isYang ? .cinnabar : .jade)
            }
        }
    }
}

// MARK: - 六爻行
private struct LiuyaoRow: View {
    let detail: LiuyaoLineDetail
    let chart: LiuyaoChart

    var body: some View {
        HStack(spacing: 8) {
            Text("\(detail.position)爻")
                .font(.caption2).foregroundColor(.ink3).frame(width: 30)
            YaoGlyph(type: detail.yao.type)
                .frame(width: 46)
            if detail.position == chart.shi {
                TagBadge(text: "世", color: .cinnabar)
            } else if detail.position == chart.ying {
                TagBadge(text: "应", color: .jade)
            } else {
                Spacer().frame(width: 20)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(detail.shen) \(detail.stem)\(detail.branch) · \(detail.liuQin)")
                    .font(.caption).foregroundColor(.ink)
                Text(detail.wangShuai).font(.caption2).foregroundColor(.ink3)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(detail.yao.isMoving ? Color.cinnabar.opacity(0.07) : Color.clear)
        .cornerRadius(8)
    }
}

private struct TagBadge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold)).foregroundColor(.white)
            .frame(width: 20, height: 20)
            .background(color).cornerRadius(5)
    }
}
