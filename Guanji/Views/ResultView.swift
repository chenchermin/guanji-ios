import SwiftUI

// MARK: - AI 解读结果页（流式 Markdown + 多轮追问 + 收藏 + 分享）
struct ResultView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let title: String
    @Binding var content: String
    let question: String
    let type: AnalysisType
    var analysisDate: Date? = nil
    /// 与 AnalysisView 共享的记录 ID：追问写回同一条，重开历史可见
    @Binding var recordID: UUID?
    /// 初版流式生成中，允许在结果页直接停止
    var isGenerating: Bool = false
    var stopAction: (() -> Void)? = nil

    @State private var saved = false

    // 追问
    @State private var followUp = ""
    @State private var followUpAnswer = ""
    @State private var followUpLoading = false
    @State private var followUpError: String? = nil
    @State private var history: [Conversation] = []
    @State private var task: Task<Void, Never>? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // 头部装饰
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles").font(.title).foregroundColor(.gold)
                        Text(title).font(.song(22, weight: .bold)).foregroundColor(.ink)
                        Text(sourceLine).font(.caption).foregroundColor(.ink3)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(LinearGradient(colors: [.paper2, .cardBg], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(16)

                    if !question.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Text("问").font(.caption2.weight(.bold)).foregroundColor(.white)
                                .frame(width: 20, height: 20).background(Color.cinnabar).cornerRadius(6)
                            Text(question).font(.subheadline).foregroundColor(.ink2)
                        }
                        .padding(12).glassCard(cornerRadius: 12)
                    }

                    if content.isEmpty {
                        LoadingView(message: "观己正在推演，请稍候…")
                    } else {
                        MarkdownView(text: content)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .glassCard(cornerRadius: 16)
                    }

                    // 历史追问
                    ForEach(history) { conv in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 8) {
                                Text("追问").font(.caption2.weight(.bold)).foregroundColor(.white)
                                    .frame(width: 36, height: 20).background(Color.jade).cornerRadius(6)
                                Text(conv.question).font(.subheadline).foregroundColor(.ink2)
                            }
                            MarkdownView(text: conv.answer)
                                .padding(14).glassCard(cornerRadius: 14)
                        }
                    }

                    // 当前追问流式结果
                    if followUpLoading || !followUpAnswer.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 8) {
                                Text("追问").font(.caption2.weight(.bold)).foregroundColor(.white)
                                    .frame(width: 36, height: 20).background(Color.jade).cornerRadius(6)
                                Text(followUp).font(.subheadline).foregroundColor(.ink2)
                            }
                            if followUpAnswer.isEmpty {
                                LoadingView(message: "观己正在深入推演…")
                            } else {
                                MarkdownView(text: followUpAnswer)
                                    .padding(14).glassCard(cornerRadius: 14)
                            }
                        }
                    }

                    if let err = followUpError { ErrorBanner(message: err) { sendFollowUp() } }

                    // 追问输入区
                    if !content.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(icon: "", title: "继续追问", tint: .jade)
                            HStack(alignment: .bottom) {
                                TextField("针对上面解读继续提问…", text: $followUp, axis: .vertical)
                                    .lineLimit(1...4)
                                    .textFieldStyle(.roundedBorder)
                                if followUpLoading {
                                    Button {
                                        task?.cancel()
                                        followUpLoading = false
                                    } label: {
                                        Image(systemName: "stop.circle.fill").font(.title2).foregroundColor(.ink3)
                                    }
                                    .accessibilityLabel("停止生成")
                                } else {
                                    Button { sendFollowUp() } label: {
                                        Image(systemName: "arrow.up.circle.fill").font(.title2).foregroundColor(.cinnabar)
                                    }
                                    .disabled(followUp.trimmingCharacters(in: .whitespaces).isEmpty || !store.hasKey)
                                }
                            }
                            Text("例如：能再说说事业吗？/ 我该选哪个方向？/ 结合明年流年呢？")
                                .font(.caption2).foregroundColor(.ink3)
                        }
                        .padding(.top, 6)
                    }
                }
                .padding()
            }
            .background(AmbientBackground())
            .navigationTitle("解读")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") { dismiss() }.foregroundColor(.cinnabar)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        if isGenerating {
                            Button { stopAction?() } label: {
                                Image(systemName: "stop.circle.fill").foregroundColor(.ink3)
                            }
                            .accessibilityLabel("停止生成")
                        }
                        Button {
                            let av = UIActivityViewController(activityItems: [fullText], applicationActivities: nil)
                            if let window = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                               let root = window.windows.first?.rootViewController {
                                root.present(av, animated: true)
                            }
                        } label: { Image(systemName: "square.and.arrow.up").foregroundColor(.cinnabar) }
                        Button {
                            toggleFavorite()
                        } label: {
                            Image(systemName: isFavorite ? "bookmark.fill" : "bookmark").foregroundColor(.cinnabar)
                        }
                    }
                }
            }
        }
        .onAppear { restoreState() }
        .onDisappear { task?.cancel() }
    }

    private var sourceLine: String {
        var s = "由 DeepSeek · \(type.rawValue) 生成"
        if let d = analysisDate {
            let f = DateFormatter(); f.dateFormat = "yyyy年M月d日"; f.locale = Locale(identifier: "zh_CN")
            s += " · \(f.string(from: d))"
        }
        return s
    }

    private var isFavorite: Bool {
        guard let id = recordID, let r = store.records.first(where: { $0.id == id }) else { return false }
        return r.isFavorite
    }

    private var fullText: String {
        var t = content
        for c in history { t += "\n\n追问：\(c.question)\n\n\(c.answer)" }
        return t
    }

    private func restoreState() {
        guard let id = recordID, let r = store.records.first(where: { $0.id == id }) else { return }
        history = r.conversations
        saved = true
    }

    private func toggleFavorite() {
        guard let id = recordID, let r = store.records.first(where: { $0.id == id }) else {
            saved = false
            return
        }
        var updated = r
        updated.isFavorite.toggle()
        store.updateRecord(updated)
        saved = updated.isFavorite
    }

    /// 把当前追问历史写回共享记录，保证重开历史仍可见
    private func persistConversations() {
        guard let id = recordID, let r = store.records.first(where: { $0.id == id }) else { return }
        var updated = r
        updated.conversations = history
        updated.result = content
        store.updateRecord(updated)
    }

    private func sendFollowUp() {
        let q = followUp.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, store.hasKey else { return }
        followUpError = nil
        followUpAnswer = ""
        followUpLoading = true
        let asked = q
        followUp = ""

        let system = PromptTemplates.followUpSystemPrompt(previous: content)
        var messages: [[String: String]] = [["role": "system", "content": system]]
        for conv in history {
            messages.append(["role": "user", "content": conv.question])
            messages.append(["role": "assistant", "content": conv.answer])
        }
        messages.append(["role": "user", "content": asked])
        let model = store.model
        let key = store.apiKey

        task = Task { @MainActor in
            do {
                let stream = DeepSeekService.shared.stream(messages: messages, model: model, key: key)
                for try await chunk in stream {
                    if Task.isCancelled { break }
                    followUpAnswer += chunk
                }
                followUpLoading = false
                if Task.isCancelled { return }
                if !followUpAnswer.isEmpty {
                    history.append(Conversation(question: asked, answer: followUpAnswer))
                    followUpAnswer = ""
                    persistConversations()
                }
            } catch {
                followUpLoading = false
                if !Task.isCancelled { followUpError = error.localizedDescription }
            }
        }
    }
}
