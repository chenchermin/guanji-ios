import SwiftUI

// MARK: - 我的：档案管理 + 历史记录 + 设置
struct ProfileView: View {
    @EnvironmentObject var store: Store
    /// 外部（首启引导）可指定初始分段
    @Binding var initialTab: Int
    @State private var tab = 0
    @State private var editingProfile: Profile? = nil
    @State private var showNewProfile = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $tab) {
                    Text("档案").tag(0); Text("历史").tag(1); Text("设置").tag(2)
                }
                .pickerStyle(.segmented).padding(.horizontal).padding(.top, 8)

                // P1 修复：去掉嵌套分页 TabView，直接按分段切换，消除手势冲突与导航迷宫
                switch tab {
                case 0: archivesView
                case 1: historyView
                default: settingsView
                }
            }
            .background(AmbientBackground())
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $editingProfile) { p in
                ProfileEditView(profile: p) { store.updateProfile($0) }
            }
            .sheet(isPresented: $showNewProfile) {
                ProfileEditView(profile: Profile()) { store.addProfile($0) }
            }
            .onChange(of: initialTab) { newTab in
                tab = newTab
                initialTab = 0   // 消费一次，避免重复跳转
            }
            .onAppear { if initialTab != 0 { tab = initialTab } }
        }
    }

    /// 供未使用绑定的调用点使用（默认档案分段）
    init(initialTab: Binding<Int> = .constant(0)) {
        _initialTab = initialTab
    }

    // 纯数组 computed property，切断 @Published projected value 的 iOS 26 ForEach 歧义
    private var archiveItems: [Profile] { store.profiles.map { $0 } }
    private var recordItems: [AnalysisRecord] { store.records.map { $0 } }

    // MARK: 档案
    private var archivesView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    SectionTitle(icon: "", title: "命主档案")
                    Spacer()
                    Button { showNewProfile = true } label: {
                        Label("添加", systemImage: "plus").font(.subheadline).foregroundColor(.cinnabar)
                    }
                }
                if archiveItems.isEmpty {
                    emptyCard(
                        systemImage: "person.badge.plus",
                        title: "还没有档案",
                        hint: "添加出生信息后，AI 解读会更贴合你。"
                    )
                } else {
                    ForEach(archiveItems, id: \Profile.id) { (p: Profile) in
                        HStack(spacing: 12) {
                            SealIcon(text: p.gender == "男" ? "乾" : "坤", tint: .cinnabar, size: 46)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(p.name.isEmpty ? "未命名" : p.name).font(.headline).foregroundColor(.ink)
                                Text("\(p.relation) · \(fullDate(p.birthDate)) \(p.birthHour):\(String(format:"%02d",p.birthMinute))")
                                    .font(.caption).foregroundColor(.ink3)
                            }
                            Spacer()
                            Button { editingProfile = p } label: {
                                Image(systemName: "square.and.pencil").foregroundColor(.ink3)
                            }
                            .accessibilityLabel("编辑 \(p.name)")
                            Button { pendingDeleteProfile = p } label: {
                                Image(systemName: "trash").foregroundColor(.cinnabar.opacity(0.7))
                            }
                            .accessibilityLabel("删除 \(p.name)")
                        }
                        .padding(12).glassCard(cornerRadius: 14)
                    }
                }
            }
            .padding()
        }
        .confirmationDialog(
            "删除档案？",
            isPresented: Binding(
                get: { pendingDeleteProfile != nil },
                set: { if !$0 { pendingDeleteProfile = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let p = pendingDeleteProfile { store.deleteProfile(p) }
                pendingDeleteProfile = nil
            }
            Button("取消", role: .cancel) { pendingDeleteProfile = nil }
        } message: {
            Text("删除后无法恢复，相关解读记录会保留但不带档案名。")
        }
    }

    @State private var pendingDeleteProfile: Profile? = nil

    // MARK: 历史
    @State private var searchText = ""
    @State private var onlyFavorites = false
    @State private var showClearConfirm = false

    private var filteredRecords: [AnalysisRecord] {
        recordItems.filter { r in
            let matchesText = searchText.isEmpty
                || r.title.localizedCaseInsensitiveContains(searchText)
                || r.question.localizedCaseInsensitiveContains(searchText)
                || r.result.localizedCaseInsensitiveContains(searchText)
                || r.profileNames.localizedCaseInsensitiveContains(searchText)
            let matchesFav = !onlyFavorites || r.isFavorite
            return matchesText && matchesFav
        }
    }

    private var historyView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    SectionTitle(icon: "", title: "解读记录", tint: .jade)
                    Spacer()
                    if !recordItems.isEmpty {
                        Button("清空") { showClearConfirm = true }
                            .font(.subheadline).foregroundColor(.ink3)
                    }
                }

                // 搜索 + 收藏筛选
                if !recordItems.isEmpty {
                    HStack(spacing: 8) {
                        TextField("搜索记录…", text: $searchText)
                            .textFieldStyle(.roundedBorder)
                        Button {
                            onlyFavorites.toggle()
                        } label: {
                            Image(systemName: onlyFavorites ? "bookmark.fill" : "bookmark")
                                .foregroundColor(onlyFavorites ? .gold : .ink3)
                                .frame(width: 34, height: 30)
                                .glassCard(cornerRadius: 8)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("仅看收藏")
                    }
                }

                if filteredRecords.isEmpty {
                    emptyCard(
                        systemImage: searchText.isEmpty && !onlyFavorites ? "clock.arrow.circlepath" : "magnifyingglass",
                        title: searchText.isEmpty && !onlyFavorites ? "还没有解读记录" : "没有匹配的记录",
                        hint: searchText.isEmpty && !onlyFavorites ? "完成一次解读后会出现在这里。" : "换个关键词，或关掉收藏筛选。"
                    )
                } else {
                    ForEach(filteredRecords, id: \AnalysisRecord.id) { (r: AnalysisRecord) in
                        NavigationLink {
                            HistoryDetailView(record: r)
                        } label: {
                            HStack(spacing: 12) {
                                SealIcon(text: r.type.icon, tint: r.type.tint, size: 42)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(r.title).font(.subheadline.weight(.semibold)).foregroundColor(.ink)
                                        if r.isFavorite {
                                            Image(systemName: "bookmark.fill").font(.caption2).foregroundColor(.gold)
                                        }
                                        if r.analysisDate != nil {
                                            Image(systemName: "calendar").font(.caption2).foregroundColor(.ink3)
                                        }
                                    }
                                    Text(r.question.isEmpty
                                         ? (r.profileNames.isEmpty ? r.type.rawValue : r.profileNames)
                                         : r.question)
                                        .font(.caption).foregroundColor(.ink3).lineLimit(1)
                                }
                                Spacer()
                                Text(shortDate(r.createdAt)).font(.caption2).foregroundColor(.ink3)
                            }
                            .padding(12).glassCard(cornerRadius: 14)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            Button { store.deleteRecord(r) } label: {
                                Label("删除", systemImage: "trash")
                            }.tint(.cinnabar)
                            Button { store.toggleFavorite(r) } label: {
                                Label("收藏", systemImage: "bookmark")
                            }.tint(.gold)
                        }
                    }
                }
            }
            .padding()
        }
        .confirmationDialog("清空全部记录？", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("清空全部", role: .destructive) { store.clearAllRecords() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将删除所有解读记录与追问历史，无法恢复。收藏状态也会一并清除。")
        }
    }

    // MARK: 设置
    private var settingsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "", title: "外观")
                    Picker("外观", selection: $store.appearance) {
                        Text("跟随系统").tag(0)
                        Text("宣纸 · 浅色").tag(1)
                        Text("夜读 · 深色").tag(2)
                    }
                    .pickerStyle(.segmented)
                    Text("夜读模式采用暖墨底色，夜间阅读更柔和。")
                        .font(.caption2).foregroundColor(.ink3)
                }
                .padding(14).glassCard(cornerRadius: 14)

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "", title: "AI 引擎")
                    HStack {
                        Image(systemName: "key.fill").foregroundColor(.gold)
                        Text("DeepSeek API Key").foregroundColor(.ink)
                        Spacer()
                        if store.hasKey {
                            Label("已配置", systemImage: "checkmark.circle.fill").font(.caption).foregroundColor(.jade)
                        }
                    }
                    SecureField("粘贴 API Key (sk-...)", text: $store.apiKey)
                        .textFieldStyle(.roundedBorder)
                    Picker("模型", selection: $store.model) {
                        Text("deepseek-chat（快）").tag("deepseek-chat")
                        Text("deepseek-reasoner（深）").tag("deepseek-reasoner")
                    }
                    .pickerStyle(.segmented)
                    Text("deepseek-chat 响应快；deepseek-reasoner 思考更深但更慢。")
                        .font(.caption2).foregroundColor(.ink3)
                    Link("没有 Key？前往 DeepSeek 开放平台申请 →", destination: URL(string: "https://platform.deepseek.com/api_keys")!)
                        .font(.caption).foregroundColor(.cinnabar)
                }
                .padding(14).glassCard(cornerRadius: 14)

                VStack(alignment: .leading, spacing: 6) {
                    Text("观己 · 个人自用版").font(.headline).foregroundColor(.ink)
                    Text("所有数据与 Key 仅保存在本机（Key 存于系统钥匙串），不会上传。命理解读仅供自我探索参考，请理性看待，命由己造。")
                        .font(.caption).foregroundColor(.ink3)
                }
                .padding().glassCard(cornerRadius: 12)
            }
            .padding()
        }
    }

    // MARK: 通用空状态
    private func emptyCard(systemImage: String, title: String, hint: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage).font(.largeTitle).foregroundColor(.ink3)
            Text(title).font(.headline).foregroundColor(.ink2)
            Text(hint).font(.subheadline).foregroundColor(.ink3).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .softCard()
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "M/d"; return f.string(from: d)
    }

    private func fullDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy/MM/dd"; return f.string(from: d)
    }
}

// MARK: - 档案编辑
struct ProfileEditView: View {
    @Environment(\.dismiss) var dismiss
    @State var profile: Profile
    let onSave: (Profile) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("姓名 / 称呼", text: $profile.name)
                    Picker("关系", selection: $profile.relation) {
                        ForEach(["自己","伴侣","朋友","家人","其他"], id: \.self) { Text($0) }
                    }
                    Picker("性别", selection: $profile.gender) {
                        Text("女").tag("女"); Text("男").tag("男")
                    }
                }
                Section("出生信息") {
                    DatePicker("出生日期（公历）", selection: $profile.birthDate, displayedComponents: .date)
                    Picker("出生小时", selection: $profile.birthHour) {
                        ForEach(0..<24, id: \.self) { Text("\($0)时") }
                    }
                    Picker("出生分钟", selection: $profile.birthMinute) {
                        ForEach(0..<60, id: \.self) { Text(String(format:"%02d",$0)) }
                    }
                    TextField("出生地（城市）", text: $profile.birthPlace)
                }
                Section {
                    Text("出生时间越准确，排盘与解读越贴合。若不确定时辰，可留默认中午。")
                        .font(.caption).foregroundColor(.ink3)
                }
            }
            .navigationTitle(profile.name.isEmpty ? "新增档案" : "编辑档案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() }.foregroundColor(.ink3) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(profile); dismiss() }.foregroundColor(.cinnabar)
                }
            }
        }
    }
}

// MARK: - 设置详情（Key + 模型）
struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    private let models = ["deepseek-chat", "deepseek-reasoner"]

    var body: some View {
        NavigationStack {
            Form {
                Section("DeepSeek 配置") {
                    SecureField("粘贴 API Key (sk-...)", text: $store.apiKey)
                    Picker("模型", selection: $store.model) {
                        ForEach(models, id: \.self) { Text($0) }
                    }
                    Text("deepseek-chat 响应快；deepseek-reasoner 思考更深但更慢。")
                        .font(.caption).foregroundColor(.ink3)
                }
                Section {
                    Link("没有 Key？前往 DeepSeek 开放平台申请", destination: URL(string: "https://platform.deepseek.com/api_keys")!)
                }
                Section {
                    Text("Key 仅保存在系统钥匙串，不会上传到任何服务器，仅用于直接请求 DeepSeek 官方接口。")
                        .font(.caption).foregroundColor(.ink3)
                }
            }
            .navigationTitle("设置").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() }.foregroundColor(.cinnabar) } }
        }
    }
}

// MARK: - 历史详情（展示完整多轮对话）
struct HistoryDetailView: View {
    let record: AnalysisRecord
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let d = record.analysisDate {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar").foregroundColor(.gold)
                        Text("分析日期：\(analysisDateString(d))").font(.caption).foregroundColor(.ink3)
                    }
                }
                if !record.question.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Text("问").font(.caption2.weight(.bold)).foregroundColor(.white)
                            .frame(width: 20, height: 20).background(Color.purple).cornerRadius(6)
                        Text(record.question).font(.subheadline).foregroundColor(.ink2)
                    }
                    .padding(12).glassCard(cornerRadius: 12)
                }
                MarkdownView(text: record.result)
                    .padding(16).glassCard(cornerRadius: 16)

                ForEach(record.conversations) { conv in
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
            }
            .padding()
        }
        .background(AmbientBackground())
        .navigationTitle(record.title).navigationBarTitleDisplayMode(.inline)
    }

    private func analysisDateString(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: d)
    }
}
