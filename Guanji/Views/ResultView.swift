import SwiftUI

// MARK: - AI 解读结果页（流式 Markdown + 多轮追问 + 收藏 + 分享）
struct ResultView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let title: String
    @Binding var content: String
    let question: String
    let type: AnalysisType
    let onSave: () -> Void
    @State private var saved = false

    // 追问
    @State private var followUp = ""
    @State private var followUpAnswer = ""
    @State private var followUpLoading = false
    @State private var followUpError: String? = nil
    @State private var history: [(q: String, a: String)] = []
    @State private var task: Task<Void, Never>? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // 头部装饰
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles").font(.title).foregroundColor(.gold)
                        Text(title).font(.song(22, weight: .bold)).foregroundColor(.ink)
                        Text("由 DeepSeek · \(type.rawValue) 生成").font(.caption).foregroundColor(.ink3)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(LinearGradient(colors: [.paper2, .cardBg], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(16)

                    if !question.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Text("问").font(.caption2.weight(.bold)).foregroundColor(.white)
                                .frame(width: 20, height: 20).background(Color.purple).cornerRadius(6)
                            Text(question).font(.subheadline).foregroundColor(.ink2)
                        }
                        .padding(12).background(Color.paper).cornerRadius(12)
                    }

                    if content.isEmpty {
                        LoadingView(message: "观己正在推演，请稍候…")
                    } else {
                        MarkdownView(text: content)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Color.cardBg)
                            .cornerRadius(16)
                            .shadow(color: .ink.opacity(0.06), radius: 6, x: 0, y: 2)
                    }

                    // 历史追问
                    ForEach(history.indices, id: \.self) { i in
                        let h = history[i]
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 8) {
                                Text("追问").font(.caption2.weight(.bold)).foregroundColor(.white)
                                    .frame(width: 36, height: 20).background(Color.jade).cornerRadius(6)
                                Text(h.q).font(.subheadline).foregroundColor(.ink2)
                            }
                            MarkdownView(text: h.a)
                                .padding(14).background(Color.cardBg).cornerRadius(14)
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
                                    .padding(14).background(Color.cardBg).cornerRadius(14)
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
                                Button {
                                    sendFollowUp()
                                } label: {
                                    Image(systemName: "arrow.up.circle.fill").font(.title2).foregroundColor(.cinnabar)
                                }
                                .disabled(followUp.trimmingCharacters(in: .whitespaces).isEmpty || followUpLoading || !store.hasKey)
                            }
                            Text("例如：能再说说事业吗？/ 我该选哪个方向？/ 结合明年流年呢？")
                                .font(.caption2).foregroundColor(.ink3)
                        }
                        .padding(.top, 6)
                    }
                }
                .padding()
            }
            .background(Color.paper.ignoresSafeArea())
            .navigationTitle("解读")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") { dismiss() }.foregroundColor(.cinnabar)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Button {
                            let av = UIActivityViewController(activityItems: [fullText], applicationActivities: nil)
                            if let window = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                               let root = window.windows.first?.rootViewController {
                                root.present(av, animated: true)
                            }
                        } label: { Image(systemName: "square.and.arrow.up").foregroundColor(.cinnabar) }
                        Button {
                            if !saved { onSave(); saved = true }
                        } label: {
                            Image(systemName: saved ? "bookmark.fill" : "bookmark").foregroundColor(.cinnabar)
                        }
                    }
                }
            }
        }
        .onDisappear { task?.cancel() }
    }

    private var fullText: String {
        var t = content
        for h in history { t += "\n\n追问：\(h.q)\n\n\(h.a)" }
        return t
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
        let user = asked
        let model = store.model
        let key = store.apiKey

        task = Task {
            do {
                let stream = DeepSeekService.shared.stream(system: system, user: user, model: model, key: key)
                for try await chunk in stream {
                    if Task.isCancelled { break }
                    followUpAnswer += chunk
                }
                followUpLoading = false
                if !followUpAnswer.isEmpty {
                    history.append((q: asked, a: followUpAnswer))
                    followUpAnswer = ""
                }
            } catch {
                followUpLoading = false
                followUpError = error.localizedDescription
            }
        }
    }
}
